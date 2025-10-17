from django.urls import path
from . import views
from django.contrib.auth.decorators import login_required


urlpatterns = [
    path(
        "notifications",
        login_required(views.NotificationsView.as_view(template_name="notifications.html")),
        name="notifications",
    ),
    path('notifications/manage/', login_required(views.manage_notification), name='manage_notification'),
    path('notifications/delete/<int:notification_id>/', login_required(views.delete_notification), name='delete_notification'),
    path(
        "all-season-area-alert",
        login_required(views.UserNotificationListView.as_view(template_name="usernotification.html")),
        name="all_season_area_alert",
    ),
    path('mark-as-read/<str:alert_type>/<int:alert_id>/', login_required(views.mark_as_read), name='mark_as_read'),
    
]
