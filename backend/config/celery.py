from __future__ import absolute_import, unicode_literals
import os
from celery import Celery
from celery.schedules import crontab
from datetime import timedelta


# تعيين إعدادات Django كإعدادات افتراضية لـ Celery
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
os.environ.setdefault('FORKED_BY_MULTIPROCESSING', '1')
app = Celery('config')

# تحميل الإعدادات من ملف settings.py
app.config_from_object('django.conf:settings', namespace='CELERY')

# اكتشاف المهام تلقائيًا من التطبيقات المثبتة
app.autodiscover_tasks()
app.conf.broker_connection_retry_on_startup = True
app.conf.beat_schedule = {
    'check-crop-dates-every-day': {
        'task': 'apps.notifications.tasks.check_crop_dates_and_create_alerts',
        'schedule': crontab(hour=8, minute=30),
        # 'schedule': timedelta(minutes=1),

    },
    'check-area-season-dates-every-day': {
        'task': 'apps.notifications.tasks.check_area_season_dates_and_create_alerts',
        'schedule': crontab(hour=8, minute=20),
        # 'schedule': timedelta(minutes=1),
        
    },
}

@app.task(bind=True)
def debug_task(self):
    print(f'Request: {self.request!r}')


# & "C:\Users\ibrahim\AppData\Roaming\Python\Python311\Scripts\celery.exe" -A co
# nfig beat --loglevel=info
# & "C:\Users\ibrahim\AppData\Roaming\Python\Python311\Scripts\celery.exe" -A co
# nfig worker --loglevel=info

#  celery -A config beat --loglevel=info
# celery -A config worker --loglevel=info 