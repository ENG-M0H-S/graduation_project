from django.contrib.auth.backends import BaseBackend
from django.contrib.auth import get_user_model
from django.db.models import Q
from .utils import LimitLoginAttempt
from rest_framework.exceptions import AuthenticationFailed

User = get_user_model()
login_attempt = LimitLoginAttempt()

class CustomAuthentication(BaseBackend):
    def authenticate(self, request, username=None, password=None, **kwargs):
        identifier = username or kwargs.get('email')
        
        if not identifier:
            return None

        try:
            user = User.objects.get(
                Q(username=identifier) | Q(email=identifier)
            )
        except User.DoesNotExist:
            return None

        # التحقق من المحاولات
        login_attempt(identifier)
        
        if user.check_password(password):
            if not user.is_active:
                raise AuthenticationFailed("الحساب غير مفعل، يرجى التحقق من بريدك الإلكتروني")
            login_attempt.clear(identifier)
            return user
        
        login_attempt.attempt(identifier)
        return None

    def get_user(self, user_id):
        try:
            return User.objects.get(pk=user_id)
        except User.DoesNotExist:
            return None