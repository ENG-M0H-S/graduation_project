from django.urls import path
from .api_views import *

urlpatterns = [
    path('notifications/', NotificationController.as_view(), name='notifications-controller'),
    path('notifications/mark-as-read/<str:alert_type>/<int:alert_id>/', 
         MarkNotificationAsRead.as_view(), name='mark-as-read'),
]