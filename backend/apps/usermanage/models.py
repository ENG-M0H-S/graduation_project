from django.db import models
from django.contrib.auth.models import User
import random
from auditlog.registry import auditlog

# جدول حسابات المستخدمين
class Account(models.Model):
    STATUS_CHOICES = [
        ("active", "مفعل"),
        ("inactive", "معطل"),
    ]
    
    user = models.OneToOneField(User, on_delete=models.CASCADE, verbose_name="المستخدم")
    balance = models.DecimalField(max_digits=10, decimal_places=2, default=0.00, verbose_name="الرصيد")
    account_number = models.CharField(max_length=16, unique=True, verbose_name="رقم الحساب")
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default="active", verbose_name="حالة الحساب")

    def __str__(self):
        return f"الحساب رقم {self.account_number} للمستخدم {self.user.username}"

    class Meta:
        verbose_name = "حساب بنكي"
        verbose_name_plural = "الحسابات البنكية"

# دالة إنشاء رقم حساب فريد
def generate_account_number():
    while True:
        account_number = ''.join(random.choices('0123456789', k=16))  # 16 رقم
        if not Account.objects.filter(account_number=account_number).exists():
            return account_number

# جدول المعاملات المالية
class Transactions(models.Model):
    TRANSACTION_TYPE = [
        ('deposit', 'إيداع نقدي'),
        ('withdraw', 'سحب نقدي'),
    ]
    
    account = models.ForeignKey(Account, on_delete=models.CASCADE, verbose_name="الحساب")
    transaction_date = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ المعاملة")
    amount = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="المبلغ")
    transaction_type = models.CharField(max_length=100, choices=TRANSACTION_TYPE, verbose_name="نوع المعاملة")
    description = models.TextField(null=True, blank=True, verbose_name="وصف المعاملة")
    
    def __str__(self):
        return f"{self.get_transaction_type_display()} بقيمة {self.amount} بتاريخ {self.transaction_date}"
    
    class Meta:
        verbose_name = "معاملة مالية"
        verbose_name_plural = "المعاملات المالية"
        ordering = ['-transaction_date']

auditlog.register(Account)
auditlog.register(Transactions)