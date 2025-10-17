from django.views.generic import TemplateView
from web_project import TemplateLayout
from django.views.generic import ListView
from .models import *
from .forms import NotificationForm
from django.utils import timezone
from django.shortcuts import render, get_object_or_404
from django.http import JsonResponse
from celery import shared_task
from django.db.models import Q
from apps.generals.models import AreaSeason
from django.contrib.auth.models import User
from django.views.decorators.http import require_POST
from django.views.decorators.csrf import csrf_exempt



class NotificationsView(TemplateView):
    # Predefined function
    def get_context_data(self, **kwargs):
        # A function to init the global layout. It is defined in web_project/__init__.py file
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))

        context["notifications"] = Notifications.objects.all()

        return context

#دالة عرض جميع الاشعارات
class NotificationsListView(ListView):
    model = Notifications
    template_name = "notifications.html"
    context_object_name = "notifications"

#دالة اضافة وتعديل الاشعارات
@csrf_exempt
def manage_notification(request):
    if request.method == 'POST':
        notification_id = request.POST.get('notificationId', None)
        title = request.POST.get('title')
        message = request.POST.get('message')
        notification_type = request.POST.get('notification_type')

        # عملية التعديل
        if notification_id:
            notification = get_object_or_404(Notifications, id=notification_id)
            notification.title = title
            notification.message = message
            notification.notification_type = notification_type
            try:
                notification.save()
                return JsonResponse({"success": True, "message": "تم التعديل بنجاح!"})
            except Exception as e:
                return JsonResponse({"success": False, "errors": {"__all__": [str(e)]}})

        # عملية الإضافة
        else:
            form = NotificationForm(request.POST)
            if form.is_valid():
                try:
                    new_notification = form.save()
                    return JsonResponse({"success": True, "id": new_notification.id, "message": "تمت إضافة الإشعار بنجاح!"})
                except Exception as e:
                    return JsonResponse({"success": False, "errors": {"__all__": [str(e)]}})
            else:
                return JsonResponse({"success": False, "errors": form.errors})
    else:
        return JsonResponse({"success": False, "message": "طلب غير صالح"})

#دالة حذف الاشعارات
@csrf_exempt
def delete_notification(request, notification_id):
    if request.method == 'POST':
        notification = get_object_or_404(Notifications, id=notification_id)
        try:
            notification.delete()
            return JsonResponse({"success": True, "message": "تم حذف الإشعار بنجاح!"})
        except Exception as e:
            return JsonResponse({"success": False, "error": str(e)})
    else:
        return JsonResponse({"success": False, "message": "طلب غير صالح"})

#دالة عرض الاشعارات للمستخدم
class UserNotificationListView(ListView):
    model = SeasonAreaAlert
    template_name = 'usernotification.html'
    context_object_name = 'all_season_area_alert'
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        # إشعارات المواسم الزراعية
        context["season_count"] = SeasonAreaAlert.objects.filter(user=self.request.user, is_read=False).count()
        context["season_false"] = SeasonAreaAlert.objects.filter(user=self.request.user, is_read=False)
        context["season_true"] = SeasonAreaAlert.objects.filter(user=self.request.user, is_read=True)
        # إشعارات المعاملات المالية
        context["transaction_count"] = TransactionAlert.objects.filter(user=self.request.user, is_read=False).count()
        context["transaction_false"] = TransactionAlert.objects.filter(user=self.request.user, is_read=False)
        context["transaction_true"] = TransactionAlert.objects.filter(user=self.request.user, is_read=True)
        # إشعارات المحاصيل
        context["crops_count"] = CropsAlert.objects.filter(user=self.request.user, is_read=False).count()
        context["crops_false"] = CropsAlert.objects.filter(user=self.request.user, is_read=False)
        context["crops_true"] = CropsAlert.objects.filter(user=self.request.user, is_read=True)

        context["layout_path"]
        return context

#دالة تحديد نوع الرسائل المعروضه
@require_POST
@csrf_exempt
def mark_as_read(request, alert_type, alert_id):
    try:
        # تحديد النموذج المناسب حسب alert_type
        if alert_type == 'season':
            alert = SeasonAreaAlert.objects.get(id=alert_id, user=request.user)
        elif alert_type == 'transaction':
            alert = TransactionAlert.objects.get(id=alert_id, user=request.user)
        elif alert_type == 'crops':
            alert = CropsAlert.objects.get(id=alert_id, user=request.user)
        else:
            return JsonResponse({'success': False, 'message': 'نوع الإشعار غير صحيح'}, status=400)

        alert.is_read = True
        alert.save()
        return JsonResponse({'success': True})

    except Exception as e:
        return JsonResponse({'success': False, 'message': str(e)}, status=400)
