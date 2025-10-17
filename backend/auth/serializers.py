from rest_framework import serializers
from django.contrib.auth.models import User
from .models import Profile, Areas, Account
from .validators import PasswordValidator, EmailValidator
import random
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer
from drf_spectacular.utils import extend_schema_serializer
from django.core.validators import validate_email
from django.core.exceptions import ValidationError

class CustomTokenObtainPairSerializer(TokenObtainPairSerializer):
    def validate(self, attrs):
        data = super().validate(attrs)
        user = self.user
        data['user_type'] = user.profile.user_type  
        data['user_id'] = user.id
        data['is_verified'] = user.profile.is_verified
        data['email'] = user.profile.email
        return data

class UserOutputSerializer(serializers.ModelSerializer):
    image = serializers.ImageField(source='profile.image')
    area = serializers.CharField(source='profile.area.area_name')
    user_type = serializers.CharField(source='profile.user_type')
    phone_number = serializers.IntegerField(source='profile.phone_number')
    account_number = serializers.CharField(source='profile.account.account_number')

    class Meta:
        model = User
        fields = ['username', 'email', 'phone_number', 'user_type', 'image', 'area', 'account_number']

class UserCreateSerializer(serializers.ModelSerializer):
    phone_number = serializers.IntegerField(write_only=True)
    area = serializers.PrimaryKeyRelatedField(
        queryset=Areas.objects.all(),
        write_only=True
    )
    user_type = serializers.ChoiceField(
        choices=Profile.USER_TYPE,
        write_only=True
    )
    password = serializers.CharField(
        write_only=True,
        style={'input_type': 'password'},
        validators=[PasswordValidator(min_length=8, max_length=64)]
    )
    confirm_password = serializers.CharField(
        write_only=True,
        style={'input_type': 'password'}
    )

    class Meta:
        model = User
        fields = [
            'username', 
            'email',
            'phone_number',
            'area',
            'user_type',
            'password',
            'confirm_password'
        ]
        extra_kwargs = {
            'email': {'required': True},
            'username': {'required': True}
        }

    def validate_email(self, value):
        if User.objects.filter(email=value).exists():
            raise serializers.ValidationError("البريد الإلكتروني مسجل مسبقاً")
        try:
            validate_email(value)
        except ValidationError:
            raise serializers.ValidationError("بريد إلكتروني غير صالح")
        return value

    def validate_phone_number(self, value):
        if Profile.objects.filter(phone_number=value).exists():
            raise serializers.ValidationError("رقم الهاتف مسجل مسبقاً")
        return value

    def validate(self, data):
        if data['password'] != data['confirm_password']:
            raise serializers.ValidationError({
                'confirm_password': 'كلمة المرور غير متطابقة'
            })
        return data

class OTPSendSerializer(serializers.Serializer):
    email = serializers.EmailField()

class OTPVerifySerializer(serializers.Serializer):
    email = serializers.EmailField()
    otp = serializers.CharField(max_length=6)
    
    
class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['username', 'first_name', 'last_name']

class ProfileSerializer(serializers.ModelSerializer):
    user = UserSerializer()
    
    class Meta:
        model = Profile
        fields = ['user', 'email', 'area', 'user_type', 'phone_number', 'image']
        read_only_fields = ['email', 'user_type']  # هذه الحقول لا يمكن تعديلها
        
    def update(self, instance, validated_data):
        # تحديث بيانات المستخدم (User)
        user_data = validated_data.pop('user', {})
        user = instance.user
        
        for attr, value in user_data.items():
            setattr(user, attr, value)
        user.save()
        
        # تحديث بيانات البروفايل
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        
        return instance