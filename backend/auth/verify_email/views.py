from django.conf import settings
from auth.authentication import User
from auth.services import send_otp, verify_otp
from auth.views import AuthView
from auth.models import Profile
from auth.helpers import send_verification_email
from django.contrib.auth import login
from django.shortcuts import render, redirect
from django.contrib import messages
from django.core.cache import cache
import uuid
from django.contrib.auth import get_user_model
from django.contrib.auth.backends import ModelBackend

class VerifyOTPView(AuthView):
    template_name = "auth/verify_email.html"  # قم بإنشاء هذا القالب
    
    def get(self, request):
        if request.user.is_authenticated:
            return redirect("index")
            
        email = request.session.get('email_for_verification')
        if not email:
            messages.error(request, "لم يتم العثور على عملية تسجيل. يرجى التسجيل أولاً.")
            return redirect('register')
        
        context = self.get_context_data()  # إذا كانت `AuthView` توفر هذا
        context.update({'email': email})
        
        return render(request, self.template_name, context)

    def post(self, request):
        otp_code = request.POST.get('otp', '').strip()
        email = request.session.get('email_for_verification')
        
        if not email:
            messages.error(request, "انتهت جلسة العمل. يرجى التسجيل مرة أخرى.")
            return redirect('register')
            
        
        if not verify_otp(email, otp_code):
            messages.error(request, "رمز التحقق غير صحيح أو منتهي الصلاحية.")
            return render(request, self.template_name, {
                'email': email,
                **self.get_context_data()
            })

     
        
        # البحث عن المستخدم المرتبط بهذا البريد
        try:
            user = User.objects.get(email=email)
            user.backend = 'django.contrib.auth.backends.ModelBackend'
            profile = user.profile
            user.is_active = True
            user.save()
            
            # تحديث حالة المستخدم
            profile.is_verified = True
            profile.save()
            
            # تسجيل الدخول تلقائياً
            login(request, user)
            
            # تنظيف الجلسة والكاش
            del request.session['email_for_verification']
            cache.delete(f'otp_{email}')
            
            messages.success(request, "تم تفعيل الحساب بنجاح!")
            return redirect('index')
            
        except User.DoesNotExist:
            messages.error(request, "لم يتم العثور على المستخدم. يرجى التسجيل مرة أخرى.")
            return redirect('register')



class ResendOTPView(AuthView):
    def get(self, request):
        email = request.session.get('email_for_verification')
        if not email:
            messages.error(request, "لم يتم العثور على عملية تسجيل. يرجى التسجيل أولاً.")
            return redirect('register')
            
        if send_otp(email):
            messages.success(request, "تم إعادة إرسال رمز التحقق بنجاح.")
        else:
            messages.error(request, "فشل في إعادة إرسال رمز التحقق. يرجى المحاولة مرة أخرى.")
            
        return redirect('verify-otp')


class VerifyEmailTokenView(AuthView):
    def get(self, request, token):
        try:
            profile = Profile.objects.filter(email_token=token).first()
            profile.is_verified = True
            profile.email_token = ""
            profile.save()
            if not request.user.is_authenticated:
                # User is not already authenticated
                # Perform the email verification and any other necessary actions
                messages.success(request, "Email verified successfully")
            return redirect("login")
            # Now, redirect to the login page

        except Profile.DoesNotExist:
            messages.error(request, "Invalid token, please try again")
            return redirect("verify-email-page")

class VerifyEmailView(AuthView):
    def get(self, request):
        # Render the login page for users who are not logged in.
        return super().get(request)


class SendVerificationView(AuthView):
    def get(self, request):
        email, message = self.get_email_and_message(request)

        if email:
            token = str(uuid.uuid4())
            user_profile = Profile.objects.filter(email=email).first()
            user_profile.email_token = token
            user_profile.save()
            send_verification_email(email, token)
            messages.success(request, message)
        else:
            messages.error(request, "Email not found in session")

        return redirect("verify-email-page")

    def get_email_and_message(self, request):
        if request.user.is_authenticated:
            email = request.user.profile.email

            if settings.EMAIL_HOST_USER and settings.EMAIL_HOST_PASSWORD:
                message = messages.success(request, "Verification email sent successfully")
            else:
                message = messages.error(request, "Email settings are not configured. Unable to send verification email.")
        else:
            email = request.session.get('email')
            if settings.EMAIL_HOST_USER and settings.EMAIL_HOST_PASSWORD:
                message = "Resend verification email successfully" if email else None
            else:
                 message = messages.error(request, "Email settings are not configured. Unable to send verification email.")

        return email, message
