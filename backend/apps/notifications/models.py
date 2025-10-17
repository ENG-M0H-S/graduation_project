from django.db import models
from django.contrib.auth.models import User
from apps.generals.models import AreaSeason
from apps.usermanage.models import Transactions
from apps.plantations.models import Crops
from auditlog.registry import auditlog

# جدول إدارة الإشعارات
class Notifications(models.Model):
    NOTIFICATION_TYPES = [
        ('transaction', 'معاملة مالية'),
        ('season', 'موسم زراعي'),
        ('crop', 'محصول زراعي'),
        ('general', 'إشعار عام'),
    ]
    
    notification_type = models.CharField(max_length=50, choices=NOTIFICATION_TYPES, verbose_name="نوع الإشعار")
    title = models.CharField(max_length=255, null=True, blank=True, verbose_name="عنوان الإشعار")
    message = models.TextField(verbose_name="محتوى الإشعار")

    def __str__(self):
        return self.title if self.title else "إشعار بدون عنوان"

    class Meta:
        verbose_name = "إشعار"
        verbose_name_plural = "الإشعارات العامة"

# جدول إشعارات المواسم الزراعية
class SeasonAreaAlert(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, verbose_name="المستخدم")
    notification = models.ForeignKey(Notifications, on_delete=models.CASCADE, verbose_name="الإشعار")
    season = models.ForeignKey(AreaSeason, on_delete=models.CASCADE, verbose_name="الموسم الزراعي")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ الإنشاء")
    is_read = models.BooleanField(default=False, verbose_name="تم القراءة")

    def __str__(self):
        return f"إشعار لموسم {self.season.season.season_name}"

    class Meta:
        verbose_name = "إشعار موسم زراعي"
        verbose_name_plural = "إشعارات المواسم الزراعية"

# جدول إشعارات العمليات المالية
class TransactionAlert(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, verbose_name="المستخدم")
    notification = models.ForeignKey(Notifications, on_delete=models.CASCADE, verbose_name="الإشعار")
    transaction = models.ForeignKey(Transactions, on_delete=models.CASCADE, verbose_name="المعاملة المالية")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ الإنشاء")
    is_read = models.BooleanField(default=False, verbose_name="تم القراءة")

    def __str__(self):
        return f"إشعار لمعاملة {self.transaction.transaction_type}"

    class Meta:
        verbose_name = "إشعار معاملة مالية"
        verbose_name_plural = "إشعارات العمليات المالية"

# جدول إشعارات المحاصيل الزراعية
class CropsAlert(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, verbose_name="المستخدم")
    notification = models.ForeignKey(Notifications, on_delete=models.CASCADE, verbose_name="الإشعار")
    crop = models.ForeignKey(Crops, on_delete=models.CASCADE, verbose_name="المحصول الزراعي")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ الإنشاء")
    is_read = models.BooleanField(default=False, verbose_name="تم القراءة")

    def __str__(self):
        return f"إشعار لمحصول {self.crop.crop_name}"

    class Meta:
        verbose_name = "إشعار محصول زراعي"
        verbose_name_plural = "إشعارات المحاصيل الزراعية"

auditlog.register(Notifications)
auditlog.register(SeasonAreaAlert)    
auditlog.register(TransactionAlert)    
auditlog.register(CropsAlert)