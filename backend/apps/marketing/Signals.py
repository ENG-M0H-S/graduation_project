from django.db.models.signals import post_save
from django.dispatch import receiver
from apps.marketing.models import Report
from apps.notifications.models import Notifications
from django.utils.translation import gettext_lazy as _

@receiver(post_save, sender=Report)
def handle_report_status_change(sender, instance, created, **kwargs):
    if not created:
        # إرسال إشعار للمستخدم عند تغيير حالة البلاغ
        message = ""
        if instance.status == Report.ReportStatus.RESOLVED:
            message = _("تم حل البلاغ الخاص بك على الطلب #{}").format(instance.order.id)
        elif instance.status == Report.ReportStatus.REJECTED:
            message = _("تم رفض البلاغ الخاص بك على الطلب #{}").format(instance.order.id)
        elif instance.status == Report.ReportStatus.IN_PROGRESS:
            message = _("جاري التحقيق في البلاغ الخاص بك على الطلب #{}").format(instance.order.id)

        if message:
            Notifications.objects.create(
                recipient=instance.reporter,
                verb=message,
                target=instance.order,
                description=instance.admin_notes
            )