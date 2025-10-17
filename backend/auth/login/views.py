from django.shortcuts import redirect
from django.contrib.auth import authenticate, login
from django.contrib.auth.models import User
from django.contrib import messages
from auth.services import send_otp
from auth.utils import LimitLoginAttempt
from auth.views import AuthView


class LoginView(AuthView):
    def get(self, request):
        if request.user.is_authenticated:
            return redirect("index")
        return super().get(request)

    def post(self, request):
        if request.method == "POST":
            username = request.POST.get("email-username")
            password = request.POST.get("password")
            
            # التحقق من إدخال البيانات
            if not (username and password):
                messages.error(request, "الرجاء إدخال اسم المستخدم وكلمة المرور.")
                return redirect("login")
            
            limit_login = LimitLoginAttempt()
            block_message = limit_login(username)
            
            if block_message:
                messages.error(request, block_message)
                return redirect("login")
            
            # البحث عن المستخدم بواسطة البريد الإلكتروني أو اسم المستخدم
            if "@" in username:
                user = User.objects.filter(email=username).first()
                if user is None:
                    messages.error(request, "البريد الإلكتروني غير مسجل.")
                    return redirect("login")
                username = user.username
            else:
                user = User.objects.filter(username=username).first()
                if user is None:
                    messages.error(request, "اسم المستخدم غير مسجل.")
                    return redirect("login")
            
            # التحقق من صحة كلمة المرور
            authenticated_user = authenticate(request, username=username, password=password)
            
            if authenticated_user is not None:
                # مسح محاولات الدخول الفاشلة إذا نجح الدخول
                limit_login.clear(username)
                
                # التحقق من حالة الحساب
                if not authenticated_user.is_active:
                    messages.error(request, "الحساب غير مفعل. الرجاء التواصل مع الدعم الفني.")
                    return redirect("login")
                
                # التحقق من توثيق الحساب
                if not hasattr(authenticated_user, 'profile') or not authenticated_user.profile.is_verified:
                    # إرسال رمز التحقق مرة أخرى
                    if send_otp(authenticated_user.email):
                        request.session['email_for_verification'] = authenticated_user.email
                        messages.warning(request, "الحساب غير موثوق. تم إرسال رمز تحقق جديد إلى بريدك الإلكتروني.")
                        return redirect("verify-otp")
                    else:
                        messages.error(request, "فشل في إرسال رمز التحقق. الرجاء المحاولة لاحقاً.")
                        return redirect("login")
                
                # تسجيل الدخول إذا كان الحساب موثوقاً
                login(request, authenticated_user)
                
                # التوجيه بعد تسجيل الدخول
                if "next" in request.POST:
                    return redirect(request.POST["next"])
                else: 
                    return redirect("index")
            else:
                # زيادة عدد المحاولات الفاشلة
                error_message = limit_login.attempt(username)
                messages.error(request, error_message)
                return redirect("login")
