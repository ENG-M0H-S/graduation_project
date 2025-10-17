from celery import shared_task
from django.utils import timezone
from datetime import date
from .models import CropsAlert,SeasonAreaAlert, Notifications
from django.contrib.auth import get_user_model
from apps.plantations.models import Crops
from apps.generals.models import AreaSeason
User = get_user_model()

#مهمة تقوم بمراقبة المحاصيل الزراعية وترسل الاشعارات
@shared_task
def check_crop_dates_and_create_alerts():
    today = date.today()
    crops = Crops.objects.filter(
        next_watering_date=today
    ) | Crops.objects.filter(
        next_fertilization_date=today
    ) | Crops.objects.filter(
        harvest_date=today
    )
    for crop in crops.distinct():
        matched_fields = []        
        if crop.next_watering_date == today:
            matched_fields.append("موعد الري اليوم")
        if crop.next_fertilization_date == today:
            matched_fields.append("موعد التسميد اليوم")
        if crop.harvest_date == today:
            matched_fields.append("موعد الحصاد اليوم")
        message = f"لديك إشعار لمحصول {crop.crop_name}: " + ", ".join(matched_fields)
        notification = Notifications.objects.create(
            notification_type='crop',
            title="تنبيه بخصوص المحصول",
            message=message,
        )
        CropsAlert.objects.create(
            user=crop.user,
            notification=notification,
            crop=crop
        )
        
        
#مهمة تقوم بمراقبة المواسم الزراعية وترسل الاشعارات     
@shared_task
def check_area_season_dates_and_create_alerts():
    today = timezone.now().date()
    today_str = today.strftime('%m-%d')  # "04-12" مثلاً
    matching_seasons = AreaSeason.objects.filter(
        start_date=today_str
    ) | AreaSeason.objects.filter(
        end_date=today_str
    )
    for season in matching_seasons.distinct():
        matched_fields = []
        if season.start_date == today_str:
            matched_fields.append("بداية الموسم اليوم")
        if season.end_date == today_str:
            matched_fields.append("نهاية الموسم اليوم")
        message = f"المنطقة {season.area.area_name} - الموسم {season.season.season_name}: " + ", ".join(matched_fields)
        notification = Notifications.objects.create(
            notification_type='season',
            title="تنبيه بخصوص الموسم الزراعي",
            message=message,
        )
        users = User.objects.filter(profile__area=season.area)
        for user in users:
            SeasonAreaAlert.objects.create(
                user=user,
                notification=notification,
                season=season
            )
