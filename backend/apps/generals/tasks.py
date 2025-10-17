from datetime import datetime
from django.contrib.auth import get_user_model
from apps.generals.models import AreaSeason
from apps.notifications.models import SeasonAreaAlert,Notifications

User = get_user_model()

def check_area_season_notifications():
    today_str = datetime.today().strftime('%m-%d')  # مثل: "04-08"
    matching_seasons = AreaSeason.objects.filter(start_date=today_str) | AreaSeason.objects.filter(end_date=today_str)

    # بإمكانك استهداف مستخدمين محددين، أو كل المستخدمين
    users = User.objects.all()

    for season in matching_seasons:
        # تحقق من نوع الإشعار: بداية أو نهاية
        if season.start_date == today_str:
            title = "بداية الموسم"
            message = f"اليوم هو بداية الموسم {season.season.season_name} في المنطقة {season.area.area_name}."
        elif season.end_date == today_str:
            title = "نهاية الموسم"
            message = f"اليوم هو نهاية الموسم {season.season.season_name} في المنطقة {season.area.area_name}."
        else:
            continue  # لا حاجة لإنشاء إشعار

        # إنشاء الإشعار العام
        notification = Notifications.objects.create(
            title=title,
            message=message
        )

        # ربط الإشعار بالمستخدمين والموسم
        for user in users:
            SeasonAreaAlert.objects.create(
                user=user,
                notification=notification,
                season=season
            )
