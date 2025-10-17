from django.db import models
from auditlog.registry import auditlog
from django.contrib.auth.models import User
from django.utils import timezone
from datetime import timedelta

# جدول الأصناف
class Categories(models.Model):
    TYPE_CHOICES = [
        ('fruite', 'الفواكه'),
        ('vegetable', 'الخضار'),
        ('grain', 'الحبوب'),
        ('herbs', 'الأعشاب'),
        ('ornamental', 'نباتات الزينة'),
    ]
    
    category_name = models.CharField(max_length=255, choices=TYPE_CHOICES, verbose_name="اسم الصنف")
    category_name_ar = models.CharField(max_length=255, null=True, blank=True, verbose_name="اسم الصنف (عربي)")
    category_image = models.ImageField(upload_to='photo/%y/%m/%d', verbose_name="صورة الصنف")

    def __str__(self):
        return self.category_name

    class Meta:
        verbose_name = "صنف"
        verbose_name_plural = "الأصناف النباتية"

# جدول النباتات
class Plants(models.Model):
    category = models.ForeignKey(Categories, on_delete=models.CASCADE, 
                               related_name='plants', 
                               verbose_name="الصنف")
    plant_name = models.CharField(max_length=255, verbose_name="اسم النبات")
    water_requirement = models.PositiveIntegerField(verbose_name="احتياج الماء (يوم)")
    fertilizer_requirement = models.PositiveIntegerField(verbose_name="احتياج السماد (يوم)")
    harvest = models.PositiveIntegerField(verbose_name="مدة الحصاد (يوم)")
    validity = models.PositiveIntegerField(default=0, verbose_name="صلاحية المنتج (يوم)")
    informations = models.TextField(verbose_name="معلومات إضافية")
    image = models.ImageField(upload_to='plants/main/', verbose_name="الصورة الرئيسية")
    img1 = models.ImageField(upload_to='plants/extra/', blank=True, null=True, 
                           verbose_name="صورة إضافية 1")
    img2 = models.ImageField(upload_to='plants/extra/', blank=True, null=True, 
                           verbose_name="صورة إضافية 2")
    img3 = models.ImageField(upload_to='plants/extra/', blank=True, null=True, 
                           verbose_name="صورة إضافية 3")

    def __str__(self):
        return self.plant_name

    class Meta:
        verbose_name = "نبات"
        verbose_name_plural = "النباتات"

# جدول المحاصيل الزراعية
class Crops(models.Model):
    STATUS_CHOICES = [
        ('growing', 'في مرحلة النمو'),
        ('harvested', 'تم الحصاد'),
        ('failed', 'محصول تالف'),
    ]
    
    plant = models.ForeignKey(Plants, on_delete=models.CASCADE, verbose_name="النبات")
    user = models.ForeignKey(User, on_delete=models.CASCADE, verbose_name="المزارع")
    crop_name = models.CharField(max_length=255, verbose_name="اسم المحصول")
    planting_date = models.DateField(default=timezone.now, verbose_name="تاريخ الزراعة")
    next_watering_date = models.DateField(null=True, blank=True, verbose_name="موعد الري القادم")
    next_fertilization_date = models.DateField(null=True, blank=True, verbose_name="موعد التسميد القادم")
    harvest_date = models.DateField(null=True, blank=True, verbose_name="موعد الحصاد المتوقع")
    status = models.CharField(max_length=255, choices=STATUS_CHOICES, 
                            default='growing', verbose_name="حالة المحصول")

    def calculate_next_dates(self):
        if not self.next_watering_date:
            self.next_watering_date = self.planting_date + timedelta(days=self.plant.water_requirement)
        if not self.next_fertilization_date:
            self.next_fertilization_date = self.planting_date + timedelta(days=self.plant.fertilizer_requirement)
        if not self.harvest_date:
            self.harvest_date = self.planting_date + timedelta(days=self.plant.harvest)

    def __str__(self):
        return self.crop_name

    class Meta:
        verbose_name = "محصول زراعي"
        verbose_name_plural = "المحاصيل الزراعية"

auditlog.register(Categories)
auditlog.register(Plants)
auditlog.register(Crops)