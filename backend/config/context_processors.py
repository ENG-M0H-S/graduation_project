# context_processors.py
from apps.notifications.models import CropsAlert, SeasonAreaAlert, TransactionAlert
from apps.marketing.models import Order
from django.conf import settings

def my_setting(request):
    return {'MY_SETTING': settings}

def language_code(request):
    return {"LANGUAGE_CODE": request.LANGUAGE_CODE}

def get_cookie(request):
    return {"COOKIES": request.COOKIES}

# Add the 'ENVIRONMENT' setting to the template context
def environment(request):
    return {'ENVIRONMENT': settings.ENVIRONMENT}


def unread_notifications_count(request):
    if request.user.is_authenticated:
        # حساب الإشعارات غير المقروءة من جميع الجداول
        season_count = SeasonAreaAlert.objects.filter(user=request.user, is_read=False).count()
        transaction_count = TransactionAlert.objects.filter(user=request.user, is_read=False).count()
        crops_count = CropsAlert.objects.filter(user=request.user, is_read=False).count()
        
        total_count = season_count + transaction_count + crops_count
        return {'unread_notifications_count': total_count}
    return {'unread_notifications_count': 0}


def pending_orders_count(request):
    if request.user.is_authenticated:
        # حساب الطلبات ذات الحالة "قيد التنفيذ"
        pending_count = Order.objects.filter(
            user=request.user,
            status='pending'
        ).count()
        return {'pending_orders_count_all': pending_count}
    return {'pending_orders_count_all': 0}
