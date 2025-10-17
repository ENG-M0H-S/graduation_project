from django.db import models
from django.core.validators import RegexValidator
from auditlog.registry import auditlog
from apps.plantations.models import Plants


class Governates(models.Model):
    gv_name = models.CharField(max_length=255, verbose_name="اسم المحافظة")

    def __str__(self):
        return self.gv_name

    class Meta:
        verbose_name = "المحافظة"
        verbose_name_plural = "المحافظات"


class Areas(models.Model):
    governates = models.ForeignKey(Governates, on_delete=models.CASCADE, verbose_name="المحافظة")
    area_name = models.CharField(max_length=255, verbose_name="اسم المنطقة")

    def __str__(self):
        return self.area_name

    class Meta:
        verbose_name = "المنطقة"
        verbose_name_plural = "المناطق"


class Seasons(models.Model):
    season_name = models.CharField(max_length=255, verbose_name="اسم الموسم")
    plant = models.OneToOneField(Plants, on_delete=models.CASCADE, 
                               related_name='plant_season', 
                               null=True, blank=True,
                               verbose_name="النبات")

    def __str__(self):
        return self.season_name

    class Meta:
        verbose_name = "الموسم"
        verbose_name_plural = "المواسم"
    

class AreaSeason(models.Model):
    area = models.ForeignKey(Areas, on_delete=models.CASCADE, verbose_name="المنطقة")
    season = models.ForeignKey(Seasons, on_delete=models.CASCADE, verbose_name="الموسم")
    start_date = models.CharField(max_length=5, 
                                 validators=[RegexValidator(regex=r'^\d{2}-\d{2}$')],
                                 verbose_name="تاريخ البداية")
    end_date = models.CharField(max_length=5, 
                               validators=[RegexValidator(regex=r'^\d{2}-\d{2}$')],
                               verbose_name="تاريخ النهاية")

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['area','season'], name='unique_area_season')
        ]
        verbose_name = "منطقة الموسم"
        verbose_name_plural = "مناطق المواسم"

    def __str__(self):
        return f"موسم {self.season.season_name} في {self.area.area_name}"


auditlog.register(Governates)
auditlog.register(Areas)
auditlog.register(Seasons)
auditlog.register(AreaSeason)