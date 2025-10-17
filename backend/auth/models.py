from django.db import models
from django.contrib.auth.models import User
from django.db.models.signals import post_save
from django.dispatch import receiver
from auditlog.registry import auditlog
from apps.generals.models import Areas
from apps.usermanage.models import Account, generate_account_number

# جدول الملف الشخصي للمستخدمين
class Profile(models.Model):
    USER_TYPE = [
        ('farmer', 'مزارع'),
        ('merchant', 'تاجر'),
        ('manager', 'إداري')
    ]
    
    user = models.OneToOneField(User, on_delete=models.CASCADE,related_name='profile',verbose_name="المستخدم")
    email = models.EmailField(max_length=100, unique=True, verbose_name="البريد الإلكتروني")
    email_token = models.CharField(max_length=100, blank=True, null=True,verbose_name="رمز التحقق بالبريد")
    forget_password_token = models.CharField(max_length=100, blank=True, null=True,verbose_name="رمز استعادة كلمة المرور")
    is_verified = models.BooleanField(default=False, verbose_name="حساب موثوق")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ الإنشاء")
    area = models.ForeignKey(Areas, on_delete=models.CASCADE,null=True, blank=True,verbose_name="المنطقة")
    user_type = models.CharField(max_length=100, choices=USER_TYPE,null=True, blank=True,verbose_name="نوع المستخدم")
    phone_number = models.IntegerField(unique=True, null=True, blank=True,verbose_name="رقم الهاتف")
    image = models.ImageField(upload_to='photo/%y/%m/%d',null=True, blank=True,verbose_name="الصورة الشخصية")
    account = models.OneToOneField(Account, on_delete=models.SET_NULL,null=True, blank=True,related_name='profile_account',verbose_name="الحساب البنكي")

    def __str__(self):
        return f"الملف الشخصي لـ {self.user.username}"

    class Meta:
        verbose_name = "ملف شخصي"
        verbose_name_plural = "الملفات الشخصية للمستخدمين"
        ordering = ['-created_at']

# إنشاء ملف شخصي تلقائيًا عند إنشاء مستخدم
@receiver(post_save, sender=User)
def create_profile(sender, instance, created, **kwargs):
    if created:
        profile, created_profile = Profile.objects.get_or_create(
            user=instance, 
            defaults={'email': instance.email}
        )
        # إنشاء حساب بنكي تلقائي وربطه بالملف الشخصي
        if not profile.account:
            account = Account.objects.create(
                user=instance, 
                account_number=generate_account_number()
            )
            profile.account = account
            profile.save()

auditlog.register(Profile)