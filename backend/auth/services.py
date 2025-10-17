from django.shortcuts import get_object_or_404
from django.core.mail import send_mail
from django.conf import settings
from .models import User, Profile, Areas, Account
from .utils import OTP_manager
import random
from django.db import transaction
from django.contrib.auth.models import Group

def generate_account_number():
    while True:
        account_number = ''.join(random.choices('0123456789', k=8))
        if not Account.objects.filter(account_number=account_number).exists():
            return account_number

@transaction.atomic
def create_user_with_profile(user_data):
    # إنشاء المستخدم الأساسي
    user = User.objects.create_user(
        username=user_data['username'],
        email=user_data['email'],
        password=user_data['password']
    )
    
    # التحقق من عدم وجود حساب للمستخدم مسبقاً
    if not hasattr(user, 'account'):
        account = Account.objects.create(
            user=user,
            account_number=generate_account_number(),
            balance=0.0
        )
    else:
        account = user.account
    
    # إنشاء/تحديث البروفايل
    profile = Profile.objects.update_or_create(
        user=user,
        defaults={
            'email': user_data['email'],
            'phone_number': user_data['phone_number'],
            'area': user_data['area'],
            'user_type': user_data['user_type'],
            'account': account
        }
    )
    
    # تعيين المجموعة بناءً على نوع المستخدم
    group_map = {
        'farmer': 'المزارعين',
        'merchant': 'التجار',
        'manager': 'إدارة النظام'
    }
    
    group_name = group_map.get(user_data['user_type'], 'managers')
    group, created = Group.objects.get_or_create(name=group_name)
    user.groups.add(group)
    
    return user


def send_otp(email):
    otp = OTP_manager()
    otp_code = otp.generate_otp(email)
    send_mail(
        subject='كود التفعيل - المشروع الزراعي',
        message=f'كود التفعيل الخاص بك هو: {otp_code}',
        from_email=settings.EMAIL_HOST_USER,
        recipient_list=[email],
    )
    return True

def verify_otp(email, otp_code):
    otp_manager = OTP_manager()
    if otp_manager.verify_otp(email, otp_code):
        user = User.objects.get(email=email)
        user.is_active = True
        user.save()
        return True
    return False