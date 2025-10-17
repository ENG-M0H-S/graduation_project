from django.urls import reverse
from apps.generals.models import Areas, Governates
from auth.services import send_otp
from auth.views import AuthView
from auth.models import Profile
from django.contrib.auth.models import User, Group
from django.shortcuts import redirect, render
from django.contrib import messages
from django.core.validators import validate_email
from django.core.exceptions import ValidationError
from django.http import JsonResponse
from django.db import IntegrityError
import logging
logger = logging.getLogger(__name__)

class RegisterView(AuthView):
    template_name = "auth/auth_register_multisteps.html"  # تأكد من أن هذا هو المسار الصحيح للقالب
    
    def get(self, request, **kwargs):
        context = self.get_context_data(**kwargs)  # استخدام get_context_data من AuthView

        if request.user.is_authenticated:
            return redirect("index")
        
        governates = Governates.objects.all()
        
        areas = []
        governorate_id = request.GET.get('governorate_id')
        if governorate_id:
            try:
                areas = Areas.objects.filter(governates_id=governorate_id)
            except Exception as e:
                areas = []
        
        user_types_filtered = [('farmer', 'مزارع'), ('merchant', 'تاجر')]
        
        context.update({
            'user_types': user_types_filtered,
            'governates': governates,
            'areas': areas,
        })
        
        return render(request, self.template_name, context)  # استخدام self.template_name

    def post(self, request, **kwargs):
        context = self.get_context_data(**kwargs)
        
        register_data = {
            'username': request.POST.get("username", "").strip(),
            'email': request.POST.get("email", "").strip(),
            'phone_number': request.POST.get("phone_number", "").strip(),
            'user_type': request.POST.get("user_type", ""),
            'governorate_id': request.POST.get("governorate"),
            'area_id': request.POST.get("area"),
        }
        
        password = request.POST.get("password")
        confirm_password = request.POST.get("confirm_password")
        
        errors = self._validate_data(register_data, password, confirm_password)
        
        if errors:
            context.update({
                'user_types': [('farmer', 'مزارع'), ('merchant', 'تاجر')],
                'governates': Governates.objects.all(),
                'areas': Areas.objects.filter(governates_id=register_data.get('governorate_id')),
                'form_data': register_data,
                'errors': errors
            })
            return render(request, self.template_name, context)
        
        try:
            # إنشاء الحساب
            user = User.objects.create_user(
                username=register_data['username'],
                email=register_data['email'],
                password=password
            )
            
            # تحويل رقم الهاتف إلى عدد صحيح
            try:
                phone_number = int(register_data['phone_number'])
            except (ValueError, TypeError):
                phone_number = None
            
            # إنشاء الملف الشخصي باستخدام get_or_create لتجنب التكرار
            profile, created = Profile.objects.get_or_create(
                user=user,
                defaults={
                    'email': register_data['email'],
                    'phone_number': phone_number,
                    'user_type': register_data['user_type'],
                    'area_id': register_data['area_id']
                }
            )
            
            if not created:
                # إذا كان الملف الشخصي موجوداً بالفعل، نقوم بتحديثه
                profile.email = register_data['email']
                profile.phone_number = phone_number
                profile.user_type = register_data['user_type']
                profile.area_id = register_data['area_id']
                profile.save()
            
            # تعيين المجموعة
            group_map = {
                'farmer': 'المزارعين',
                'merchant': 'التجار',
                'manager': 'إدارة النظام'
            }
            
            group_name = group_map.get(register_data['user_type'], 'managers')
            group, created = Group.objects.get_or_create(name=group_name)
            user.groups.add(group)
            
            # إرسال كود التفعيل
            if send_otp(register_data['email']):
                # تخزين البريد في الجلسة للتحقق لاحقاً
                request.session['email_for_verification'] = register_data['email']
                messages.success(request, "تم إنشاء الحساب بنجاح. يرجى التحقق من بريدك الإلكتروني لتفعيل الحساب.")
                return redirect("verify-otp")  # تأكد أن هذا هو اسم URL الصحيح
            else:
                user.delete()
                messages.error(request, "فشل في إرسال كود التفعيل. يرجى المحاولة مرة أخرى.")
                return redirect('register')
                
        except IntegrityError as e:
            messages.error(request, "حدث خطأ في قاعدة البيانات أثناء إنشاء الحساب.")
            logger.error(f"IntegrityError during registration: {str(e)}")
            return redirect('register')
        except Exception as e:
            messages.error(request, f"حدث خطأ غير متوقع أثناء إنشاء الحساب: {str(e)}")
            logger.error(f"Error during registration: {str(e)}", exc_info=True)
            return redirect('register')
    
    def _validate_data(self, data, password, confirm_password):
        errors = {}
        
        # التحقق من اسم المستخدم
        if not data['username']:
            errors['username'] = "يجب إدخال اسم المستخدم"
        elif User.objects.filter(username=data['username']).exists():
            errors['username'] = "اسم المستخدم موجود مسبقاً"
            
        # التحقق من البريد الإلكتروني
        if not data['email']:
            errors['email'] = "يجب إدخال البريد الإلكتروني"
        elif User.objects.filter(email=data['email']).exists():
            errors['email'] = "البريد الإلكتروني موجود مسبقاً"
        else:
            try:
                validate_email(data['email'])
            except ValidationError:
                errors['email'] = "بريد إلكتروني غير صالح"
                
        # التحقق من رقم الهاتف
        if not data['phone_number']:
            errors['phone_number'] = "يجب إدخال رقم الهاتف"
        elif not data['phone_number'].isdigit():
            errors['phone_number'] = "يجب أن يحتوي رقم الهاتف على أرقام فقط"
        elif Profile.objects.filter(phone_number=data['phone_number']).exists():
            errors['phone_number'] = "رقم الهاتف موجود مسبقاً"
            
        # التحقق من نوع المستخدم
        if not data['user_type']:
            errors['user_type'] = "يجب اختيار نوع المستخدم"
        elif data['user_type'] not in ['farmer', 'merchant']:
            errors['user_type'] = "نوع المستخدم غير صالح"
            
        # التحقق من المحافظة
        if not data.get('governorate_id'):
            errors['governorate'] = "يجب اختيار المحافظة"
        elif not Governates.objects.filter(id=data['governorate_id']).exists():
            errors['governorate'] = "المحافظة غير صالحة"
            
        # التحقق من المنطقة
        if not data.get('area_id'):
            errors['area'] = "يجب اختيار المنطقة"
        elif not Areas.objects.filter(id=data['area_id'], governates_id=data['governorate_id']).exists():
            errors['area'] = "المنطقة غير صالحة لهذه المحافظة"
            
        # التحقق من كلمة المرور
        if not password:
            errors['password'] = "يجب إدخال كلمة المرور"
        elif len(password) < 8:
            errors['password'] = "يجب أن تحتوي كلمة المرور على 8 أحرف على الأقل"
            
        # التحقق من تأكيد كلمة المرور
        if not confirm_password:
            errors['confirm_password'] = "يجب تأكيد كلمة المرور"
        elif password != confirm_password:
            errors['confirm_password'] = "كلمة المرور غير متطابقة"
            
        return errors


def get_areas(request):
    governorate_id = request.GET.get('governorate_id')
    
    if not governorate_id:
        return JsonResponse({'error': 'governorate_id parameter is required'}, status=400)
    
    try:
        areas = Areas.objects.filter(governates_id=governorate_id).values('id', 'area_name')
        return JsonResponse({'areas': list(areas)})
    except Exception as e:
        return JsonResponse({'error': str(e)}, status=500)
    