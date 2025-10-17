from django.urls import path
from rest_framework_simplejwt.views import (
    TokenObtainPairView,
    TokenRefreshView,
    TokenVerifyView,
)

from auth.authentication import CustomAuthentication
from .views_api import *

urlpatterns = [
    path('api/register/', UserRegistrationAPI.as_view(), name='user-register'),
    path('api/otp/send/', OTPSendAPI.as_view(), name='otp-send'),
    path('api/otp/verify/', OTPVerifyAPI.as_view(), name='otp-verify'),
    path('api/profile/', UserProfileAPI.as_view(), name='profile'),
    path('api/my_profile/', ProfileView.as_view(), name='my-profile'),
    
    # JWT Endpoints
    path('api/login/', CustomTokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('api/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('api/token/verify/', TokenVerifyView.as_view(), name='token-verify'),
    
    
    path('api/areas/', AreaListAPI.as_view(), name='areas-list'),
    
]