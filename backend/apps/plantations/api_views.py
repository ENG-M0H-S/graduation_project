from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from apps.generals.models import AreaSeason
from .models import Crops, Plants
from apps.marketing.models import Product
from .serializers import  CropCreateSerializer, CropsSerializer, PlantsSerializer
from datetime import date, datetime, timedelta
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework.exceptions import ValidationError
from rest_framework.views import APIView
from decimal import Decimal

class PlantsViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = PlantsSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        try:
            user_area = user.profile.area
        except AttributeError:
            raise ValidationError("المستخدم ليس لديه منطقة محددة في الملف الشخصي")
        
        current_date_str = timezone.now().strftime("%m-%d")
        current_date = datetime.strptime(current_date_str, "%m-%d")
        
        queryset = Plants.objects.all()
        
        # إذا طلب المستخدم الفلترة حسب الموسم
        filter_by_season = self.request.query_params.get('filter_by_season', 'true').lower() == 'true'
        
        if filter_by_season:
            available_plants = []
            
            for plant in queryset:
                seasons = AreaSeason.objects.filter(area=user_area, season__plant=plant)
                
                # إذا لم يكن للنبات مواسم محددة في المنطقة، نعتبره متاحاً
                if not seasons.exists():
                    available_plants.append(plant)
                    continue
                    
                # التحقق من توافق التاريخ مع مواسم الزراعة
                for season in seasons:
                    try:
                        start_date = datetime.strptime(season.start_date, "%m-%d")
                        end_date = datetime.strptime(season.end_date, "%m-%d")
                        
                        if start_date <= current_date <= end_date:
                            available_plants.append(plant)
                            break
                    except ValueError:
                        continue
            
            queryset = Plants.objects.filter(id__in=[p.id for p in available_plants])
        
        return queryset

class CropsViewSet(viewsets.ModelViewSet):
    serializer_class = CropsSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        status = self.request.query_params.get('status', None)
        
        queryset = Crops.objects.filter(user=user)
        
        if status:
            queryset = queryset.filter(status=status)
            
        return queryset

    @action(detail=True, methods=['post'])
    def water(self, request, pk=None):
        crop = self.get_object()
        today = date.today()
        
        if crop.next_watering_date > today:
            days_left = (crop.next_watering_date - today).days
            return Response({
                'status': 'warning',
                'message': f'لم يحن موعد الري بعد! متبقي {days_left} يوم',
                'days_left': days_left
            }, status=status.HTTP_200_OK)
        
        crop.next_watering_date = today + timedelta(days=crop.plant.water_requirement)
        crop.save()
        
        return Response({
            'status': 'success',
            'message': f'تم ري المحصول "{crop.crop_name}" بنجاح',
            'new_date': crop.next_watering_date.strftime("%Y-%m-%d"),
            'water_days_left': crop.plant.water_requirement
        })

    @action(detail=True, methods=['post'])
    def fertilize(self, request, pk=None):
        crop = self.get_object()
        today = date.today()
        
        if crop.next_fertilization_date > today:
            days_left = (crop.next_fertilization_date - today).days
            return Response({
                'status': 'warning',
                'message': f'لم يحن موعد التسميد بعد! متبقي {days_left} يوم',
                'days_left': days_left
            }, status=status.HTTP_200_OK)
        
        crop.next_fertilization_date = today + timedelta(days=crop.plant.fertilizer_requirement)
        crop.save()
        
        return Response({
            'status': 'success',
            'message': f'تم تسميد المحصول "{crop.crop_name}" بنجاح',
            'new_date': crop.next_fertilization_date.strftime("%Y-%m-%d"),
            'fertilizer_days_left': crop.plant.fertilizer_requirement
        })

    @action(detail=True, methods=['post'])
    def harvest(self, request, pk=None):
        crop = self.get_object()
        plant = crop.plant
        today = date.today()
        
        if crop.status == 'harvested':
            return Response({
                'status': 'warning',
                'message': 'المحصول تم حصاده بالفعل!'
            }, status=status.HTTP_200_OK)
        
        if crop.harvest_date > today:
            days_left = (crop.harvest_date - today).days
            return Response({
                'status': 'warning',
                'message': f'لم يحن موعد الحصاد بعد! متبقي {days_left} يوم',
                'days_left': days_left
            }, status=status.HTTP_200_OK)
        
        # الحصول على البيانات من الطلب
        quantity = Decimal(request.data.get('quantity', 0))
        unit = request.data.get('unit', 'kg')
        unit_price = Decimal(request.data.get('unit_price', 0))
        expiration_date = timezone.now().date() + timedelta(days=plant.validity)
        
        product = Product.objects.create(
            crop=crop,
            name=plant.plant_name,
            image=plant.image,
            quantity=quantity,
            unit=unit,
            unit_price=unit_price,
            expiration_date=expiration_date,
            is_available=True
        )
        
        crop.status = 'harvested'
        if not crop.harvest_date:
            crop.harvest_date = today
        crop.save()
        
        return Response({
            'status': 'success',
            'message': f'تم حصاد المحصول "{crop.crop_name}" بنجاح',
            'product_id': product.id
        })

    @action(detail=True, methods=['post'])
    def fail(self, request, pk=None):
        crop = self.get_object()
        crop.status = 'failed'
        crop.save()
        
        return Response({
            'status': 'success',
            'message': f'تم وضع المحصول "{crop.crop_name}" في حالة تالف'
        })
        
class CropCreateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = CropCreateSerializer(
            data=request.data,
            context={'request': request}  # تمرير الطلب للوصول إلى المستخدم
        )
        
        if serializer.is_valid():
            try:
                crop = serializer.save()
                return Response({
                    'success': True,
                    'id': crop.id,
                    'message': 'تم إضافة المحصول بنجاح'
                }, status=status.HTTP_201_CREATED)
            except Exception as e:
                return Response({
                    'success': False,
                    'message': str(e)
                }, status=status.HTTP_400_BAD_REQUEST)
        
        return Response({
            'success': False,
            'errors': serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)