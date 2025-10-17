from decimal import Decimal
from rest_framework import generics
from rest_framework.response import Response
from apps.usermanage.models import *
from apps.generals.models import *
from apps.plantations.models import *
from apps.usermanage.views import Add_Transaction
from .serializers import *
from .models import *
from rest_framework.permissions import IsAuthenticated
from rest_framework.views import APIView
from rest_framework import status
from django.db import transaction
from django.db.models import Prefetch, Q, Sum
from django.shortcuts import get_object_or_404
from rest_framework.pagination import PageNumberPagination

class FarmerProductsView(generics.ListAPIView):
    serializer_class = FarmerProductsSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        return Product.objects.filter(
            crop__user=self.request.user
        ).select_related(
            'crop__plant__category'
        ).order_by('-created_at')
    
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        
        response_data = {
            'farmer_id': request.user.id,
            'farmer_name': request.user.get_full_name() or request.user.username,
            'products': serializer.data,
            'count': queryset.count(),
            'available_products': queryset.filter(is_available=True).count()
        }
        
        return Response(response_data)
    
class DirectSaleAPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    @transaction.atomic
    def post(self, request, *args, **kwargs):
        serializer = DirectSaleSerializer(data=request.data)
        
        if not serializer.is_valid():
            return Response({
                'status': 'error',
                'errors': serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            product_id = serializer.validated_data['product_id']
            quantity = serializer.validated_data['quantity']
            
            product = Product.objects.select_for_update().get(id=product_id)
            
            if product.quantity < quantity:
                return Response({
                    'status': 'error',
                    'message': 'الكمية المطلوبة أكبر من المتوفرة.'
                }, status=status.HTTP_400_BAD_REQUEST)
            
            # إنقاص الكمية من المنتج
            product.quantity -= quantity
            product.save()
            
            # إنشاء عملية البيع
            sale = Sale.objects.create(
                product=product,
                quantity=quantity,
                unit=product.unit,
                total_price=product.unit_price * quantity,
                customer_name=request.user
            )
            
            
            
            return Response({
                'status': 'success',
                'message': f'تم البيع بنجاح: {quantity} {product.unit} من {product.name}',
                'sale': SaleSerializer(sale).data,
                'remaining_quantity': product.quantity
            }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
            return Response({
                'status': 'error',
                'message': str(e)
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
            
            
class FarmerSalesView(generics.ListAPIView):
    serializer_class = FarmerSalesSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        return Sale.objects.filter(
            product__crop__user=self.request.user
        ).select_related(
            'product__crop__plant__category',
            'customer_name'
        ).order_by('-sold_at')
    
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        
        total_sales = queryset.aggregate(total=Sum('total_price'))['total'] or 0
        
        response_data = {
            'farmer_id': request.user.id,
            'farmer_name': request.user.get_full_name() or request.user.username,
            'sales': serializer.data,
            'count': queryset.count(),
            'total_sales': total_sales,
            'last_sale_date': queryset.first().sold_at if queryset.exists() else None
        }
        
        return Response(response_data)
 
    
class SimpleOrdersView(generics.ListAPIView):
    serializer_class = SimpleOrderSerializer
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        user = self.request.user
        
        # استعلام واحد يجلب جميع الطلبات المرتبطة بالمستخدم سواء كان تاجراً أو مزارعاً
        return Order.objects.filter(
            Q(user=user) |  # الطلبات التي أنشأها المستخدم (إذا كان تاجراً)
            Q(order_products__product__crop__user=user)  # الطلبات التي تحتوي على منتجاته (إذا كان مزارعاً)
        ).prefetch_related(
            Prefetch('order_products', queryset=OrderProduct.objects.select_related(
                'product__crop__user'
            ))
        ).distinct().order_by('-order_date')
      
      
class ConfirmDeliveryView(APIView):
    permission_classes = [IsAuthenticated]
    
    def post(self, request):
        serializer = OrderActionSerializer(data=request.data)
        if not serializer.is_valid():
            return Response({'status': 'error', 'message': 'بيانات غير صالحة'}, status=status.HTTP_400_BAD_REQUEST)
        
        order_id = serializer.validated_data['order_id']
        
        try:
            with transaction.atomic():
                # قفل الطلب للتعديل
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    user=request.user,
                    status='pending'
                )
                
                order_items = order.order_products.select_related('product__crop__user').all()
                
                for item in order_items:
                    # إيداع المبلغ للمزارع
                    seller_account = Account.objects.select_for_update().get(user=item.product.crop.user)
                    amount = item.quantity * item.unit_price
                    seller_account.balance += amount
                    seller_account.save()
                    
                    # تسجيل المعاملة المالية
                    Transactions.objects.create(
                        account=seller_account,
                        amount=amount,
                        transaction_type='deposit',
                        description=f"بيع منتج {item.product.name} للطلب #{order.id}"
                    )
                    
                    # إضافة المنتج لمخزون التاجر
                    Inventory.objects.create(
                        user=request.user,
                        plant=item.product.crop.plant,
                        image=item.product.image,
                        quantity=item.quantity,
                        unit=item.product.unit,
                        unit_price=item.unit_price + (item.unit_price * Decimal('0.2')),
                        expiration_date=item.product.expiration_date,
                        is_active=True
                    )
                    
                    # تسجيل عملية البيع
                    Sale.objects.create(
                        product=item.product,
                        quantity=item.quantity,
                        unit=item.unit,
                        total_price=amount,
                        customer_name=request.user
                    )
                
                # تحديث حالة الطلب
                order.status = 'completed'
                order.save()
                
                return Response({
                    'status': 'success',
                    'message': 'تم تأكيد استلام الطلب بنجاح'
                }, status=status.HTTP_200_OK)
                
        except Order.DoesNotExist:
            return Response({
                'status': 'error',
                'message': 'الطلب غير موجود أو غير مسموح لك بهذه العملية'
            }, status=status.HTTP_404_NOT_FOUND)
            
        except Exception as e:
            return Response({
                'status': 'error',
                'message': f'حدث خطأ: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)  
        
        
class CancelOrderView(APIView):
    permission_classes = [IsAuthenticated]
    
    def post(self, request):
        serializer = OrderActionSerializer(data=request.data)
        if not serializer.is_valid():
            return Response({'status': 'error', 'message': 'بيانات غير صالحة'}, status=status.HTTP_400_BAD_REQUEST)
        
        order_id = serializer.validated_data['order_id']
        
        try:
            with transaction.atomic():
                # قفل الطلب للتعديل
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    user=request.user,
                    status='pending'
                )
                
                # التحقق من وقت الإلغاء
                time_elapsed = timezone.now() - order.order_date
                if time_elapsed.total_seconds() > 8 * 60 * 60:  # 8 ساعات
                    return Response({
                        'status': 'error',
                        'message': 'انتهت مهلة الإلغاء (8 ساعات)'
                    }, status=status.HTTP_400_BAD_REQUEST)
                
                # استرجاع الكميات للمنتجات
                for item in order.order_products.select_related('product').all():
                    product = item.product
                    product.quantity += item.quantity
                    product.save()
                
                # استرجاع المبلغ للمستخدم
                account = Account.objects.select_for_update().get(user=request.user)
                account.balance += order.total_price
                account.save()
                
                # تسجيل المعاملة المالية
                Transactions.objects.create(
                    account=account,
                    amount=order.total_price,
                    transaction_type='deposit',
                    description=f'استرجاع طلب #{order.id}'
                )
                
                # تحديث حالة الطلب
                order.status = 'canceled'
                order.save()
                
                return Response({
                    'status': 'success',
                    'message': 'تم إلغاء الطلب واسترجاع المبلغ'
                }, status=status.HTTP_200_OK)
                
        except Order.DoesNotExist:
            return Response({
                'status': 'error',
                'message': 'الطلب غير موجود أو غير مسموح لك بهذه العملية'
            }, status=status.HTTP_404_NOT_FOUND)
            
        except Account.DoesNotExist:
            return Response({
                'status': 'error',
                'message': 'لا يمكن إلغاء الطلب بعد مرور 8 ساعات على إنشائه'
            }, status=status.HTTP_400_BAD_REQUEST)
            
        except Exception as e:
            return Response({
                'status': 'error',
                'message': f'حدث خطأ: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)        
        
        
class MarketProductsAPIView(generics.ListAPIView):
    serializer_class = MarketProductSerializer
    
    def get_queryset(self):
        queryset = Product.objects.filter(
            quantity__gt=0,
            is_available=True,
            expiration_date__gte=timezone.now().date(),
            crop__user__profile__isnull=False
        ).select_related(
            'crop__user__profile__area',
            'crop__plant__category'
        ).order_by('-created_at')
        
        # فلترة حسب المنطقة
        area_id = self.request.query_params.get('area')
        if area_id and area_id != "all":
            queryset = queryset.filter(crop__user__profile__area__id=area_id)
        
        # فلترة حسب الصنف
        category_id = self.request.query_params.get('category')
        if category_id and category_id != "all":
            queryset = queryset.filter(crop__plant__category__id=category_id)
        
        return queryset
    
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        
        # فلترة إضافية حسب البحث بالاسم إذا وجد
        search_query = request.query_params.get('search')
        if search_query:
            queryset = queryset.filter(
                Q(name__icontains=search_query) |
                Q(crop__plant__plant_name__icontains=search_query)
            )
        serializer = self.get_serializer(queryset, many=True)
        
     
        
        areas = Areas.objects.all().values('id', 'area_name')
        categories = Categories.objects.all().values('id', 'category_name')
        
        return Response({
            'products': serializer.data,
            'filter_options': {
                'areas': areas,
                'categories': categories
            }
        })
        
class OrderConfirmAPIView(APIView):
    def post(self, request):
        serializer = OrderConfirmSerializer(data=request.data, context={'request': request})
        
        if not serializer.is_valid():
            return Response(
                {'status': 'error', 'message': serializer.errors},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        validated_data = serializer.validated_data
        cart_items = validated_data['cart_items']
        total_price = validated_data['total_price']
        user = request.user
        
        try:
            with transaction.atomic():
                # إنشاء الطلب
                order = Order.objects.create(
                    user=user,
                    total_price=total_price,
                    status='pending'
                )
                
                # إضافة المنتجات للطلب
                for item in cart_items:
                    product = Product.objects.select_for_update().get(id=item['product_id'])
                    quantity = Decimal(item['quantity'])
                    
                    OrderProduct.objects.create(
                        order=order,
                        product=product,
                        quantity=quantity,
                        unit=product.unit,
                        unit_price=Decimal(item['unit_price'])
                    )
                    
                    product.quantity -= quantity
                    product.save()
                
                # خصم المبلغ من رصيد المستخدم
                account = Account.objects.select_for_update().get(user=user)
                account.balance -= total_price
                account.save()
                
                # تسجيل معاملة السحب للمشتري
                Add_Transaction(
                    account,
                    amount=total_price,
                    transaction_type='withdraw',
                    description=f"شراء منتجات للطلب #{order.id}"
                )

                
                return Response({
                    'status': 'success',
                    'message': 'تم تأكيد الطلب بنجاح!',
                    'order_id': order.id
                }, status=status.HTTP_201_CREATED)
                
        except Exception as e:
            return Response(
                {'status': 'error', 'message': str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

class SubmitOrderReportAPI(APIView):
    permission_classes = [IsAuthenticated]  # التأكد من تسجيل الدخول
    
    def post(self, request, order_id, format=None):
        try:
            order = get_object_or_404(Order, pk=order_id)
            
            # التحقق من ملكية الطلب (يجب أن يكون user_id متطابقًا)
            if order.user_id != request.user.id:
                return Response(
                    {'error': 'ليس لديك صلاحية للإبلاغ عن هذا الطلب'},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # البيانات المرسلة في الطلب
            report_type = request.data.get('report_type')
            details = request.data.get('details')
            
            if not report_type or not details:
                return Response(
                    {'error': 'يجب إدخال نوع البلاغ وتفاصيله'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # إنشاء البلاغ مع ربطه تلقائيًا بالمستخدم الحالي (من التوكن)
            report = OrderReport.objects.create(
                order=order,
                report_type=report_type,
                details=details,
                reported_by=request.user  # يتم تعيينه تلقائيًا من التوكن
            )
            
            # إرجاع النتيجة
            return Response({
                'success': True,
                'message': 'تم تقديم البلاغ بنجاح',
                'report_id': report.id
            }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
            return Response(
                {'error': 'حدث خطأ أثناء معالجة البلاغ: ' + str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class CategoryInventoryPagination(PageNumberPagination):
    page_size = 10
    page_size_query_param = 'page_size'
    max_page_size = 100

    def get_paginated_response(self, data):
        return Response({
            'count': self.page.paginator.count,
            'next': self.get_next_link(),
            'previous': self.get_previous_link(),
            'results': data
        })

class MerchantInventoryAPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        try:
            categories = Categories.objects.all().order_by('category_name')
            result = []
            
            for category in categories:
                inventory = Inventory.objects.filter(
                    plant__category=category,
                    user=request.user,
                    is_active=True
                ).order_by('-created_at')
                
                # تطبيق Pagination لكل تصنيف على حدة
                paginator = CategoryInventoryPagination()
                paginated_inventory = paginator.paginate_queryset(inventory, request)
                
                serializer = InventorySerializer(
                    paginated_inventory, 
                    many=True,
                    context={'request': request}
                )
                
                category_data = {
                    'category_id': category.id,
                    'category_name': category.category_name,
                    'inventory': serializer.data,
                    'count': inventory.count(),
                    'next': paginator.get_next_link(),
                    'previous': paginator.get_previous_link()
                }
                
                result.append(category_data)
            
            # إضافة إحصاءات عامة
            total_items = sum(cat['count'] for cat in result)
            active_categories = sum(1 for cat in result if cat['count'] > 0)
            
            return Response({
                'success': True,
                'data': {
                    'total_items': total_items,
                    'active_categories': active_categories,
                    'categories': result
                },
                'message': 'تم جلب المخزون بنجاح'
            }, status=status.HTTP_200_OK)
            
        except Exception as e:
            return Response({
                'success': False,
                'message': f'حدث خطأ: {str(e)}'
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
            
            