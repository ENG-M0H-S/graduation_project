from rest_framework import serializers
from .models import Crops, Plants
from django.contrib.auth.models import User
from django.utils import timezone
from datetime import datetime
class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['id', 'username', 'email']

class PlantsSerializer(serializers.ModelSerializer):
    class Meta:
        model = Plants
        fields = '__all__'



class CropsSerializer(serializers.ModelSerializer):
    plant = PlantsSerializer(read_only=True)
    plant_id = serializers.PrimaryKeyRelatedField(
        queryset=Plants.objects.all(),
        source='plant',
        write_only=True
    )
    user = UserSerializer(read_only=True)
    water_days_left = serializers.SerializerMethodField(read_only=True)
    fertilizer_days_left = serializers.SerializerMethodField(read_only=True)
    harvest_days_left = serializers.SerializerMethodField(read_only=True)

    class Meta:
        model = Crops
        fields = '__all__'
        read_only_fields = ['user', 'next_watering_date', 'next_fertilization_date', 
                          'harvest_date', 'status']

    def get_water_days_left(self, obj):
        if obj.next_watering_date:
            try:
                today = timezone.now().date() if isinstance(timezone.now(), datetime) else timezone.now()
                next_date = obj.next_watering_date.date() if isinstance(obj.next_watering_date, datetime) else obj.next_watering_date
                delta = (next_date - today).days
                return max(delta, 0)
            except:
                return None
        return None

    # تطبيق نفس المنطق على الحقول الأخرى
    def get_fertilizer_days_left(self, obj):
        if obj.next_fertilization_date:
            try:
                today = timezone.now().date() if isinstance(timezone.now(), datetime) else timezone.now()
                next_date = obj.next_fertilization_date.date() if isinstance(obj.next_fertilization_date, datetime) else obj.next_fertilization_date
                delta = (next_date - today).days
                return max(delta, 0)
            except:
                return None
        return None

    def get_harvest_days_left(self, obj):
        if obj.harvest_date:
            try:
                today = timezone.now().date() if isinstance(timezone.now(), datetime) else timezone.now()
                harvest_date = obj.harvest_date.date() if isinstance(obj.harvest_date, datetime) else obj.harvest_date
                delta = (harvest_date - today).days
                return max(delta, 0)
            except:
                return None
        return None

            
class CropCreateSerializer(serializers.ModelSerializer):
    plant_id = serializers.PrimaryKeyRelatedField(
        queryset=Plants.objects.all(),
        source='plant',
        write_only=True
    )

    class Meta:
        model = Crops
        fields = ['plant_id', 'crop_name']  # فقط الحقول المطلوبة للإضافة
        extra_kwargs = {
            'crop_name': {'required': True}
        }

    def create(self, validated_data):
        request = self.context.get('request')
        if not request or not request.user.is_authenticated:
            raise serializers.ValidationError("يجب تسجيل الدخول أولاً")
        
        try:
            # إنشاء المحصول الجديد
            crop = Crops.objects.create(
                user=request.user,
                **validated_data
            )
            # حساب التواريخ التلقائية
            crop.calculate_next_dates()
            crop.save()
            return crop
        except Exception as e:
            raise serializers.ValidationError(f"خطأ في إنشاء المحصول: {str(e)}")