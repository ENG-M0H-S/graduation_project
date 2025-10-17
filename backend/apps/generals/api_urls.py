from django.urls import path
from .api_views import *

urlpatterns = [
    path('weather/my-location/', WeatherAPIView.as_view(), name='user-weather'),
    path('weather/all-governates/', AllGovernatesWeatherAPIView.as_view(), name='all-governates-weather'),
]
