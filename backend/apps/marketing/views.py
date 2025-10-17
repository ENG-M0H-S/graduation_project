import json
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect
from django.views.decorators.csrf import csrf_exempt
from django.views.generic import TemplateView, ListView
from apps.generals.models import Areas
from apps.usermanage.views import Add_Transaction
from .models import *
from apps.plantations.models import Categories
from apps.usermanage.models import Account
from web_project import TemplateLayout
from django.utils import timezone
from django.db.models import F
from django.db import transaction
from decimal import Decimal
from django.utils.timezone import now
from django.http import JsonResponse
from django.db.models import Q, Prefetch
from django.views import View
from django.contrib.auth.decorators import login_required, user_passes_test
from django.core.paginator import Paginator
import logging
#عرض المنتجات للتاجر
class MarketProductsView(TemplateView):
    template_name = 'market_products.html'

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        categorized_products = []
        user = self.request.user

        # الحصول على اسم المنطقة من GET
        selected_area = self.request.GET.get("area")

        categories = Categories.objects.all()
        for category in categories:
            product_filter = {
                'crop__plant__category': category,
                'quantity__gt': 0,
                'crop__user__profile__isnull': False,  # تأكد من وجود البروفايل
            }

            if selected_area and selected_area != "all":
                product_filter['crop__user__profile__area__id'] = selected_area

            products = Product.objects.filter(**product_filter).order_by('-id')

            if products.exists():
                categorized_products.append({
                    'category': category,
                    'products': products
                })

        # جلب كل المناطق للفلترة في الواجهة
        areas = Areas.objects.all()
      
        context['areas'] = areas
        context['selected_area'] = int(selected_area) if selected_area and selected_area != "all" else "all"
        context['categorized_products'] = categorized_products
        context["layout_path"]
        return context

#عرض المنتجات التابعه لصنف للتاجر
class CategoryProductsView(TemplateView):
    template_name = 'category_products.html'

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        category_id = self.kwargs.get('category_id')
        selected_area = self.request.GET.get("area")

        category = get_object_or_404(Categories, id=category_id)

        product_filter = {
            'crop__plant__category': category,
            'quantity__gt': 0,
            'crop__user__profile__isnull': False,
        }

        if selected_area and selected_area != "all":
            product_filter['crop__user__profile__area__id'] = selected_area

        products = Product.objects.filter(**product_filter).order_by('-id')

        areas = Areas.objects.all()
        context['areas'] = areas
        context['selected_area'] = int(selected_area) if selected_area and selected_area != "all" else "all"
        context['category'] = category
        context['products'] = products
        context["layout_path"]
        return context

#عرض المنتجات للمزارع
class ProductView(TemplateView):
    template_name = "products.html"

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))

        categories = Categories.objects.all()
        categorized_products = []

        for category in categories:
            # جلب المنتجات المرتبطة بالصنف عبر crop → plant → category
            products = Product.objects.filter(
                crop__plant__category=category,
                crop__user=self.request.user,
                is_available=True
            )

            categorized_products.append({
                'category': category,
                'products': products,
            })

        context['categorized_products'] = categorized_products
        context["layout_path"]
        context["page_title"] = "المنتجات الزراعية"
        return context

#عرض المنتجات التابعة لصنف للمزارع 
class ProductByCategoryListView(ListView):
    model = Product
    template_name = 'products_list.html'
    context_object_name = 'products'
    paginate_by = 12

    def get_queryset(self):
        category_id = self.kwargs.get('category_id')
        return Product.objects.filter(
            crop__plant__category__id=category_id,
            is_available=True
        ).distinct()

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))

        category_id = self.kwargs.get('category_id')
        current_category = Categories.objects.get(id=category_id)

        context['page_title'] = f"منتجات {current_category.category_name_ar}"
        context['current_category'] = current_category
        context['categories'] = Categories.objects.all()
        context["layout_path"]
        return context

#البيع المباشر وتسجيل عملية المبيعات 
@csrf_exempt
def direct_sell(request):
    if request.method == 'POST':
        try:
            product_id = int(request.POST.get('product_id'))
            quantity = int(request.POST.get('quantity'))
            
            if quantity <= 0:
                return JsonResponse({'status': 'error', 'message': 'الكمية غير صالحة.'}, status=400)
            
            with transaction.atomic():
                product = Product.objects.select_for_update().get(id=product_id)
                
                if product.quantity >= quantity:
                    total_price = product.unit_price * quantity
                    unit = product.unit
                    
                    # إنقاص الكمية من المنتج
                    product.quantity -= quantity
                    product.save()
                    
                    # إنشاء عملية البيع
                    sale = Sale.objects.create(
                        product=product,
                        quantity=quantity,
                        total_price=total_price,
                        customer_name=request.user,
                        unit=unit
                    )
                    
                    return JsonResponse({
                        'status': 'success',
                        'message': f"تم بيع {quantity} {unit} بسعر إجمالي {total_price} بنجاح!",
                        'new_quantity': product.quantity  # الكمية الجديدة بعد البيع
                    })
                else:
                    return JsonResponse({'status': 'error', 'message': 'الكمية المطلوبة أكبر من المتوفرة.'}, status=400)
        except (Product.DoesNotExist, ValueError) as e:
            return JsonResponse({'status': 'error', 'message': 'بيانات غير صحيحة.'}, status=400)
        except Exception as e:
            return JsonResponse({'status': 'error', 'message': str(e)}, status=500)

    return JsonResponse({'status': 'error', 'message': 'طلب غير صالح.'}, status=400)

#عرض المبيعات الخاصة بالمزارع
def user_sales(request):
    user = request.user
    sales = Sale.objects.filter(product__crop__user=user).select_related('product').distinct().order_by('-id')

    sales_data = []
    total = 0

    for sale in sales:
        sales_data.append({
            'product_name': sale.product.name,
            'quantity': sale.quantity,
            'unit': sale.unit,
            'total_price': sale.total_price,
            'sold_at': sale.sold_at.strftime('%Y-%m-%d %H:%M'),
            'customer': str(sale.customer_name),
        })
        total += sale.total_price

    return JsonResponse({
        'status': 'success',
        'sales': sales_data,
        'total_sales': total
    })

#الاضافة الى السلة 
def add_to_cart(request, product_id):
    if request.method == 'POST':
        try:
            product = Product.objects.get(id=product_id)
            quantity = int(request.POST.get('quantity', 1))
            # تحقق من الكمية المتاحة
            if quantity > product.quantity:
                return JsonResponse({
                    'status': 'error',
                    'message': f'الكمية المطلوبة غير متوفرة. المتاح: {product.quantity}'
                }, status=400)
            # إعداد بيانات المنتج للإضافة إلى السلة
            product_data = {
                'product_id': product.id,
                'name': product.name,
                'image': product.image.url if product.image else '',
                'quantity': quantity,
                'unit_price': float(product.unit_price),
                'unit': product.get_unit_display(),
                'available_quantity': float(product.quantity)
            }
            return JsonResponse({'status': 'success','product': product_data})
        except Product.DoesNotExist:
            return JsonResponse({'status': 'error','message': 'المنتج غير موجود'}, status=404)
        except Exception as e:
            return JsonResponse({'status': 'error','message': str(e)}, status=500)
    return JsonResponse({'status': 'error','message': 'طريقة غير مسموحة'}, status=405)

# تأكيد الطلب 
def confirm_order(request):
    if request.method == 'POST':
        try:
            data = json.loads(request.body)  
            cart_items = data.get('cart_items', [])
            if not cart_items:
                return JsonResponse({'status': 'error', 'message': 'السلة فارغة'})
            
            total_price = sum(Decimal(item['quantity']) * Decimal(item['unit_price']) for item in cart_items)
            
            with transaction.atomic():
                # الحصول على الحسابات مع قفلها للتحديث
                account = Account.objects.select_for_update().get(user=request.user)
                
                # التحقق من رصيد المشتري
                if account.balance < total_price:
                    return JsonResponse({'status': 'error', 'message': 'الرصيد غير كافٍ.'})
                
                
                
                # إنشاء الطلب
                order = Order.objects.create(user=request.user, total_price=total_price, status='pending')
                
                for item in cart_items:
                    product = Product.objects.select_for_update().get(id=item['product_id'])
                    quantity = Decimal(item['quantity'])
                    unit_price = Decimal(item['unit_price'])
                    
                    if product.quantity < quantity:
                        return JsonResponse({'status': 'error', 'message': f"الكمية غير متوفرة لمنتج: {product.name}"})
                    
                    # إنقاص الكمية من المنتج
                    product.quantity -= quantity
                    product.save()
                    
                    # إضافة المنتج إلى الطلب
                    OrderProduct.objects.create(
                        order=order,
                        product=product,
                        quantity=quantity,
                        unit=product.unit,
                        unit_price=unit_price
                    )
                    
                    
                # خصم المبلغ من رصيد الحساب
                account.balance -= total_price
                account.save()
                # إضافة معاملة السحب إلى حساب المشتري
                Add_Transaction(
                    account,
                    amount=total_price,
                    transaction_type='withdraw',
                    description=f"شراء منتجات للطلب #{order.id}"
                )
                
            return JsonResponse({
                'status': 'success', 
                'message': 'تم تأكيد الطلب بنجاح!',
                'order_id': order.id,
                'new_balance': account.balance
            })
        except Exception as e:
            return JsonResponse({'status': 'error', 'message': str(e)})
    else:
        return redirect('cart')

#تاكيد استلام الطلب   
@csrf_exempt
@login_required
def confirm_delivery(request, order_id):
    if request.method == 'POST':
        try:
            with transaction.atomic():
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    user=request.user,
                    status='pending'
                )
                order_items = order.order_products.all()
                for item in order_items:
                    seller_account = Account.objects.get(user=item.product.crop.user)
                    amount = item.quantity * item.unit_price
                    seller_account.balance += amount
                    seller_account.save()
                    Add_Transaction(
                        seller_account,
                        amount=amount,
                        transaction_type='deposit',
                        description=f"بيع منتج {item.product.name} للطلب #{order.id}"
                    )
                    Inventory.objects.create(
                        user=request.user,
                        plant=item.product.crop.plant,
                        image=item.product.image,
                        quantity=item.quantity,
                        unit=item.product.unit,
                        unit_price = item.unit_price + (item.unit_price * Decimal('0.2')),
                        expiration_date=item.product.expiration_date,
                        is_active=True
                    )
                    Sale.objects.create(
                        product=item.product,
                        quantity=item.quantity,
                        unit=item.unit,
                        total_price=amount,
                        customer_name=request.user
                    )
                order.status = 'completed'
                order.save()
                return JsonResponse({'status': 'success','message': 'تم تأكيد استلام الطلب بنجاح'})
        except Order.DoesNotExist:
            return JsonResponse({'status': 'error','message': 'الطلب غير موجود أو غير مسموح لك بهذه العملية'}, status=404)
        except Exception as e:
            return JsonResponse({'status': 'error','message': f'حدث خطأ: {str(e)}'}, status=500)
    return JsonResponse({'status': 'error','message': 'طريقة الطلب غير مسموحة'}, status=405)

#دالة الغاء الطلب
@csrf_exempt
@login_required
def cancel_order(request, order_id):
    if request.method == 'POST':
        try:
            with transaction.atomic():
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    user=request.user,
                    status='pending'
                )
                # حساب الوقت المنقضي منذ إنشاء الطلب
                time_elapsed = now() - order.order_date
                if time_elapsed.total_seconds() > 6 * 60 * 60:
                    return JsonResponse({
                        'status': 'error',
                        'message': 'انتهت مهلة الإلغاء (6 ساعات)'
                    }, status=400)
                # استرجاع الكميات للمنتجات
                for item in order.order_products.all():
                    product = item.product
                    product.quantity += item.quantity
                    product.save()
                # استرجاع المبلغ للمستخدم
                account = Account.objects.get(user=request.user)
                account.balance += order.total_price
                account.save()
                Add_Transaction(
                    account,
                    amount=order.total_price,
                    transaction_type='deposit',
                    description=f'استرجاع طلب #{order.id}'
                )
                order.status = 'canceled'
                order.save()
                return JsonResponse({'status': 'success','message': 'تم إلغاء الطلب واسترجاع المبلغ'})
        except Order.DoesNotExist:
            return JsonResponse({'status': 'error','message': 'الطلب غير موجود أو غير مسموح لك بهذه العملية'}, status=404)
        except Account.DoesNotExist:
            return JsonResponse({'status': 'error','message': 'حساب المستخدم غير موجود'}, status=400)
        except Exception as e:
            return JsonResponse({'status': 'error','message': f'حدث خطأ: {str(e)}'}, status=500)
    return JsonResponse({'status': 'error','message': 'طريقة الطلب غير مسموحة'}, status=405)
    
class OrdersView(TemplateView):
    template_name = "orders.html"

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        user = self.request.user
        
        is_farmer = hasattr(user, 'profile') and user.profile.user_type == 'farmer'
        is_merchant = hasattr(user, 'profile') and user.profile.user_type == 'merchant'
        
        # تهيئة القواميس لتخزين الطلبات المصنفة
        orders_by_status = {
            'pending': [],
            'completed': [],
            'canceled': []
        }
        
        if is_farmer:
            orders_products = OrderProduct.objects.filter(
                product__crop__user=user
            ).select_related('order', 'product__crop').order_by('-order__order_date')
            
            orders_dict = {}
            for op in orders_products:
                if op.order.id not in orders_dict:
                    orders_dict[op.order.id] = {
                        'order': op.order,
                        'products': [],
                        'main_product_name': op.product.name
                    }
                orders_dict[op.order.id]['products'].append(op)
            
            # تصنيف الطلبات حسب الحالة
            for order_data in orders_dict.values():
                orders_by_status[order_data['order'].status].append(order_data)
            
        elif is_merchant:
            orders = Order.objects.filter(
                user=user
            ).prefetch_related(
                Prefetch('order_products', queryset=OrderProduct.objects.select_related('product__crop'))
            ).order_by('-order_date')
            
            for order in orders:
                order_data = {
                    'order': order,
                    'products': order.order_products.all(),
                    'main_product_name': order.order_products.first().product.name if order.order_products.exists() else 'غير معروف'
                }
                orders_by_status[order.status].append(order_data)
        
        # إضافة البيانات إلى السياق
        context['orders'] = orders_by_status
        context['pending_orders_count'] = len(orders_by_status['pending'])
        context['completed_orders_count'] = len(orders_by_status['completed'])
        context['canceled_orders_count'] = len(orders_by_status['canceled'])
        context['is_farmer'] = is_farmer
        context['is_merchant'] = is_merchant
        context["layout_path"] = context.get("layout_path", "")
        
        return context
    
class OrderDetailsView(View):
    def get(self, request, order_id):
        try:
            order = Order.objects.get(pk=order_id)
            order_products = order.order_products.select_related('product__crop__user')
            
            response_data = {
                'order': {
                    'id': order.id,
                    'order_date': order.order_date.strftime("%Y-%m-%d %H:%M"),
                    'status': order.status,
                    'status_display': order.get_status_display(),
                    'total_price': order.total_price,
                    'can_cancel': self.can_cancel_order(order),
                },
                'is_merchant': hasattr(request.user, 'profile') and request.user.profile.user_type == 'merchant',
                'is_order_owner': order.user == request.user,
                
                'products': [{
                    'product_name': op.product.name,
                    'quantity': op.quantity,
                    'unit': op.get_unit_display(),
                    'unit_price': op.unit_price,
                } for op in order_products]
            }
            
            if request.user.profile.user_type == 'merchant':
                farmer = order_products.first().product.crop.user
                # إضافة رقم هاتف المزارع بدلاً من الاسم
                response_data['farmer_phone'] = farmer.profile.phone_number if hasattr(farmer, 'profile') else 'غير متوفر'
            else:
                # إضافة رقم هاتف التاجر بدلاً من الاسم
                response_data['merchant_phone'] = order.user.profile.phone_number if hasattr(order.user, 'profile') else 'غير متوفر'
                
            return JsonResponse(response_data)
            
        except Order.DoesNotExist:
            return JsonResponse({'error': 'الطلب غير موجود'}, status=404)
    
    def can_cancel_order(self, order):
        """تحقق إذا كان يمكن إلغاء الطلب (ضمن 8 ساعات)"""
        time_diff = now() - order.order_date
        return time_diff.total_seconds() <= 28800  # 8 ساعات
             
#عرض المخزون الخاص بالتاجر
class InventoryView(TemplateView):
    template_name = "inventory.html"

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))

        categories = Categories.objects.all()
        categorized_inventory = []

        for category in categories:
            # جلب المنتجات المرتبطة بالصنف عبر crop → plant → category
            inventory = Inventory.objects.filter(
                plant__category=category,
                user=self.request.user,
                is_active=True
            )

            categorized_inventory.append({
                'category': category,
                'inventory': inventory,
            })

        context['categorized_inventory'] = categorized_inventory
        context["layout_path"]
        context["page_title"] = "مخزون المنتجات الزراعية "
        return context

class AdminOrdersView(TemplateView):
    template_name = "orders_management.html"
    
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        
        # الحصول على جميع الطلبات مع معلومات المنتجات والمزارع والتجار
        base_queryset = Order.objects.all().select_related(
            'user'
        ).prefetch_related(
            Prefetch('order_products', queryset=OrderProduct.objects.select_related('product__crop__user'))
        ).order_by('-order_date')
        
        # التصفية حسب الحالة إذا كانت موجودة في الطلب
        status_filter = self.request.GET.get('status')
        if status_filter and status_filter in ['pending', 'completed', 'canceled']:
            orders = base_queryset.filter(status=status_filter)
        else:
            orders = base_queryset
        
        # البحث حسب رقم الطلب أو اسم المستخدم
        search_query = self.request.GET.get('search')
        if search_query:
            orders = orders.filter(
                Q(id__icontains=search_query) |
                Q(user__username__icontains=search_query) |
                Q(user__first_name__icontains=search_query) |
                Q(user__last_name__icontains=search_query)
            )
        
        # إعداد بيانات الطلبات حسب الحالة
        orders_by_status = {
            'all': orders,
            'pending': base_queryset.filter(status='pending'),
            'completed': base_queryset.filter(status='completed'),
            'canceled': base_queryset.filter(status='canceled'),
        }
        
        # دالة مساعدة لتحضير بيانات الطلب
        def prepare_order_data(order):
            try:
                first_product = order.order_products.first()
                farmer = first_product.product.crop.user if first_product else None
                farmer_name = farmer.get_full_name() or farmer.username if farmer else 'غير معروف'
                
                return {
                    'id': order.id,
                    'order_date': order.order_date,
                    'status': order.status,
                    'status_display': order.get_status_display(),
                    'total_price': order.total_price,
                    'merchant_name': order.user.get_full_name() or order.user.username,
                    'farmer_name': farmer_name,
                    'products_count': order.order_products.count(),
                    'main_product_name': first_product.product.name if first_product else '',
                }
            except Exception as e:
                print(f"Error preparing order data for order {order.id}: {str(e)}")
                return {
                    'id': order.id,
                    'order_date': order.order_date,
                    'status': order.status,
                    'status_display': order.get_status_display(),
                    'total_price': order.total_price,
                    'merchant_name': order.user.get_full_name() or order.user.username,
                    'farmer_name': 'غير معروف',
                    'products_count': order.order_products.count(),
                    'main_product_name': '',
                }
        
        
        # تحضير البيانات لكل تبويب
        context['orders_data'] = {
            'all': [prepare_order_data(order) for order in orders_by_status['all']],
            'pending': [prepare_order_data(order) for order in orders_by_status['pending']],
            'completed': [prepare_order_data(order) for order in orders_by_status['completed']],
            'canceled': [prepare_order_data(order) for order in orders_by_status['canceled']],
        }
        
        # التقسيم إلى صفحات
        paginator = Paginator(orders, 25)
        page_number = self.request.GET.get('page')
        page_obj = paginator.get_page(page_number)
        
        # إضافة البلاغات النشطة إلى السياق
        active_reports = OrderReport.objects.filter(
            status__in=['new', 'in_progress']
        ).select_related('order', 'reported_by').order_by('-report_date')
        
        context.update({
            'page_obj': page_obj,
            'total_orders': paginator.count,
            'pending_count': orders_by_status['pending'].count(),
            'completed_count': orders_by_status['completed'].count(),
            'canceled_count': orders_by_status['canceled'].count(),
            'current_status_filter': status_filter,
            'search_query': search_query or '',
            'reports': active_reports,
        })
        
        return context   


class ActiveReportsListView(ListView):
    model = OrderReport
    template_name = "orders_management.html"
    context_object_name = 'reports'
    paginate_by = 10
    
    def get_queryset(self):
        # جلب البلاغات الجديدة أو قيد المعالجة فقط مع معلومات الطلب والمستخدم
        return OrderReport.objects.filter(
            status__in=['new', 'in_progress']
        ).select_related('order', 'reported_by').order_by('-report_date')
        
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        # يمكن إضافة أي بيانات إضافية تحتاجها للقالب
        return context   

class ResolveReportView(View):
    def post(self, request, report_id):
        try:
            report = OrderReport.objects.get(id=report_id)
            report.status = 'resolved'
            report.save()
            
            return JsonResponse({
                'status': 'success',
                'message': 'تم تغيير حالة البلاغ إلى "تم المعالجة" بنجاح'
            })
        except OrderReport.DoesNotExist:
            return JsonResponse({
                'status': 'error',
                'message': 'البلاغ غير موجود'
            }, status=404)
        except Exception as e:
            return JsonResponse({
                'status': 'error',
                'message': str(e)
            }, status=500)   
            
logger = logging.getLogger('orders')
            
# دالة تأكيد الطلب للإدمن
@csrf_exempt
@login_required
def admin_confirm_order(request, order_id):
    if request.method == 'POST':
        try:
            with transaction.atomic():
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    status='pending'
                )
                order_items = order.order_products.all()
                
                # معالجة كل عنصر في الطلب
                for item in order_items:
                    # تحويل المال لبائع المنتج
                    seller_account = Account.objects.get(user=item.product.crop.user)
                    amount = item.quantity * item.unit_price
                    seller_account.balance += amount
                    seller_account.save()
                    
                    # تسجيل العملية المالية
                    Add_Transaction(
                        seller_account,
                        amount=amount,
                        transaction_type='deposit',
                        description=f"بيع منتج {item.product.name} للطلب #{order.id} (بتأكيد الإدمن)"
                    )
                    
                    # إضافة المنتج لمخزون المشتري
                    Inventory.objects.create(
                        user=order.user,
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
                        customer_name=order.user
                    )
                
                # تحديث حالة الطلب
                order.status = 'completed'
                order.save()
                
                return JsonResponse({
                    'status': 'success',
                    'message': 'تم تأكيد الطلب بنجاح من قبل الإدمن'
                })
                
        except Order.DoesNotExist:
            return JsonResponse({
                'status': 'error',
                'message': 'الطلب غير موجود أو تم تأكيده مسبقاً'
            }, status=404)
        except Exception as e:
            return JsonResponse({
                'status': 'error',
                'message': f'حدث خطأ: {str(e)}'
            }, status=500)
    return JsonResponse({
        'status': 'error',
        'message': 'طريقة الطلب غير مسموحة'
    }, status=405)

# دالة إلغاء الطلب للإدمن
@csrf_exempt
@login_required
def admin_cancel_order(request, order_id):
    
    
    if request.method == 'POST':
        try:
            with transaction.atomic():
                order = Order.objects.select_for_update().get(
                    id=order_id,
                    status__in=['pending', 'processing']
                )
                
                # استرجاع الكميات للمنتجات
                for item in order.order_products.all():
                    product = item.product
                    product.quantity += item.quantity
                    product.save()
                
                # استرجاع المبلغ للمشتري
                buyer = order.user
                
                try:
                    buyer_account = Account.objects.get(user=buyer)
                    buyer_account.balance += order.total_price
                    buyer_account.save()
                except Account.DoesNotExist:
                    raise
                
                # تسجيل المعاملة المالية
                Add_Transaction(
                    buyer_account,
                    amount=order.total_price,
                    transaction_type='deposit',
                    description=f'استرجاع مبلغ طلب #{order.id} (بإلغاء الإدمن)'
                )
                
                # تحديث حالة الطلب
                order.status = 'canceled'
                order.save()
                
                return JsonResponse({
                    'status': 'success',
                    'message': 'تم إلغاء الطلب وتم استرجاع المبلغ للمشتري'
                })
                
        except Order.DoesNotExist as e:
            print(f"خطأ: الطلب غير موجود - {str(e)}")
            return JsonResponse({
                'status': 'error',
                'message': 'الطلب غير موجود أو غير قابل للإلغاء'
            }, status=404)
            
        except Account.DoesNotExist as e:
            print(f"خطأ: حساب المشتري غير موجود - {str(e)}")
            return JsonResponse({
                'status': 'error',
                'message': 'حساب المستخدم غير موجود'
            }, status=400)
            
        except Exception as e:
            print(f"حدث خطأ غير متوقع: {str(e)}")
            import traceback
            traceback.print_exc()
            return JsonResponse({
                'status': 'error',
                'message': f'حدث خطأ: {str(e)}'
            }, status=500)
            
    print("تحذير: طريقة الطلب غير مسموحة!")
    return JsonResponse({
        'status': 'error',
        'message': 'طريقة الطلب غير مسموحة'
    }, status=405)


@csrf_exempt
def submit_order_report(request, order_id):
    try:
        order = Order.objects.get(pk=order_id)
        
        # التأكد من أن المستخدم هو صاحب الطلب
        if order.user != request.user:
            return JsonResponse({'error': 'ليس لديك صلاحية للإبلاغ عن هذا الطلب'}, status=403)
        
        data = json.loads(request.body)
        report_type = data.get('report_type')
        details = data.get('details')
        
        if not report_type or not details:
            return JsonResponse({'error': 'يرجى إدخال نوع المشكلة وتفاصيلها'}, status=400)
        
        # إنشاء البلاغ
        report = OrderReport.objects.create(
            order=order,
            report_type=report_type,
            details=details,
            reported_by=request.user
        )
        
        return JsonResponse({
            'success': True,
            'message': 'تم إرسال البلاغ بنجاح',
            'report_id': report.id
        })
        
    except Order.DoesNotExist:
        return JsonResponse({'error': 'الطلب غير موجود'}, status=404)
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)
    
