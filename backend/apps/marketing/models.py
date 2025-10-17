from django.db import models
from apps.plantations.models import Crops, Plants
from django.contrib.auth.models import User
from django.utils import timezone
from auditlog.registry import auditlog
from django.core.validators import MinLengthValidator
from django.utils.translation import gettext_lazy as _

# الوحدات المستخدمة في البيع والشراء
UNIT_CHOICES = [
    ('kg', 'كيلوغرام'),
    ('box', 'سلة'),
    ('bundle', 'ربطة'),
    ('cup', 'قدح'),
    ('bag', 'كيس'),
]

# جدول المنتجات (منتجات المزارعين)
class Product(models.Model):
    crop = models.OneToOneField(Crops, on_delete=models.CASCADE, related_name="product", verbose_name="المحصول")
    name = models.CharField(max_length=255, verbose_name="اسم المنتج")  # نفس اسم النبات
    image = models.ImageField(null=True, upload_to='photo/%y/%m/%d', verbose_name="صورة المنتج")
    quantity = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="الكمية المتاحة")
    unit = models.CharField(max_length=100, choices=UNIT_CHOICES, verbose_name="وحدة القياس")
    unit_price = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="سعر الوحدة")
    created_at = models.DateTimeField(default=timezone.now, editable=False, verbose_name="تاريخ الإضافة")
    expiration_date = models.DateField(verbose_name="تاريخ انتهاء الصلاحية")
    is_available = models.BooleanField(default=True, verbose_name="متاح للبيع")

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.name:
            self.name = self.crop.plant.plant_name
        # تحقق من الكمية
        if self.quantity <= 0:
            self.is_available = False
        super().save(*args, **kwargs)
        
    class Meta:
        verbose_name = "منتج"
        verbose_name_plural = "منتجات المزارعين"
        
#جدول المبيعات الخاصة بالمزارع        
class Sale(models.Model):
    product = models.ForeignKey(
        'Product', 
        on_delete=models.CASCADE,
        verbose_name="المنتج"
    )
    quantity = models.PositiveIntegerField(verbose_name="الكمية")
    unit = models.CharField(
        max_length=100, 
        choices=UNIT_CHOICES, 
        null=True, 
        blank=True,
        verbose_name="وحدة القياس"
    )
    total_price = models.DecimalField(
        max_digits=10, 
        decimal_places=2,
        verbose_name="السعر الإجمالي"
    )
    sold_at = models.DateTimeField(
        default=timezone.now,
        verbose_name="تاريخ البيع"
    )
    customer_name = models.ForeignKey(
        User, 
        on_delete=models.CASCADE, 
        null=True, 
        blank=True, 
        related_name='purchases',
        verbose_name="اسم العميل"
    )
    
    def __str__(self):
        return f"بيع {self.product.name}"

    def save(self, *args, **kwargs):
        self.total_price = self.product.unit_price * self.quantity
        super().save(*args, **kwargs)
    
    class Meta:
        verbose_name = "بيع"
        verbose_name_plural = "المبيعات"


# جدول المخزون (منتجات التجار)    
class Inventory(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="inventory", verbose_name="التاجر")
    plant = models.ForeignKey(Plants, on_delete=models.CASCADE, verbose_name="النبات")
    image = models.ImageField(null=True, upload_to='photo/%y/%m/%d', verbose_name="صورة المنتج")
    quantity = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="الكمية المتاحة")
    unit = models.CharField(max_length=100, choices=UNIT_CHOICES, verbose_name="وحدة القياس")
    unit_price = models.DecimalField(max_digits=10, decimal_places=2, default=0.00, verbose_name="سعر الوحدة")
    created_at = models.DateTimeField(default=timezone.now, editable=False, verbose_name="تاريخ الإضافة")
    expiration_date = models.DateField(null=True, blank=True, verbose_name="تاريخ انتهاء الصلاحية")
    is_active = models.BooleanField(default=True, verbose_name="نشط")

    def __str__(self):
        return f"Inventory of {self.plant.plant_name}"
    
    class Meta:
        verbose_name = "مخزون التاجر"
        verbose_name_plural = "مخازن التجار"
    
# جدول الطلبات (Orders)    
class Order(models.Model):
    STATUS_CHOICES = [
        ('pending', 'قيد التنفيذ'),
        ('completed', 'مكتمل'),
        ('canceled', 'ملغي'),
    ]
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="orders", verbose_name="العميل")
    order_date = models.DateTimeField(auto_now_add=True, verbose_name="تاريخ الطلب")
    total_price = models.DecimalField(max_digits=10, decimal_places=2, default=0.00, verbose_name="المبلغ الإجمالي")
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending', verbose_name="حالة الطلب")

    def __str__(self):
        return f"Order {self.pk} by {self.user.username}"
        
    class Meta:
        verbose_name = "طلب"
        verbose_name_plural = "الطلبات"
        
# جدول وسيط بين الطلبات والمنتجات (منتجات المزارعين)
class OrderProduct(models.Model):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name="order_products", verbose_name="الطلب")
    product = models.ForeignKey(Product, on_delete=models.CASCADE, related_name="order_products", verbose_name="المنتج")
    quantity = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="الكمية")
    unit = models.CharField(max_length=100, choices=UNIT_CHOICES, null=True, blank=True, verbose_name="وحدة القياس")
    unit_price = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="سعر الوحدة")

    def __str__(self):
        return f"{self.quantity} {self.product.unit} of {self.product.name} in Order {self.order.pk}"
    
    class Meta:
        verbose_name = "منتج في الطلب"
        verbose_name_plural = "المنتجات في الطلبات"

# جدول بلاغات الطلبات
class OrderReport(models.Model):
    REPORT_TYPE_CHOICES = [
        ('Quality', 'مشكلة في الجوده'),
        ('Quantity', 'مشكلة في الكمية'),
        ('Financial', 'مشكلة مالية'),
        ('other', 'أخرى'),
    ]
    
    STATUS_CHOICES = [
        ('new', 'جديد'),
        ('in_progress', 'قيد المعالجة'),
        ('resolved', 'تم الحل'),
        ('rejected', 'مرفوض'),
    ]
    
    order = models.ForeignKey('Order', on_delete=models.CASCADE, related_name="reports", verbose_name="رقم الطلب")
    report_type = models.CharField(max_length=20, choices=REPORT_TYPE_CHOICES, verbose_name="نوع البلاغ")
    details = models.TextField(verbose_name="التفاصيل")
    report_date = models.DateTimeField(default=timezone.now, verbose_name="تاريخ البلاغ")
    reported_by = models.ForeignKey(User, on_delete=models.CASCADE, related_name="reports", verbose_name="مقدم البلاغ")
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='new', verbose_name="حالة البلاغ")
    resolved_date = models.DateTimeField(null=True, blank=True, verbose_name="تاريخ الحل")

    def __str__(self):
        return f"Report #{self.pk} for Order {self.order.pk}"

    class Meta:
        verbose_name = "بلاغ"
        verbose_name_plural = "البلاغات"
        ordering = ['-report_date']  # ترتيب حسب الأحدث
        
    def save(self, *args, **kwargs):
        if self.status in ['resolved', 'rejected'] and not self.resolved_date:
            self.resolved_date = timezone.now()
        super().save(*args, **kwargs)
        
auditlog.register(Product)
auditlog.register(Sale)
auditlog.register(Inventory)
auditlog.register(Order)
auditlog.register(OrderProduct)
auditlog.register(OrderReport)