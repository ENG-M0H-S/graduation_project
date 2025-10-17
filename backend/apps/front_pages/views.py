from django.shortcuts import get_object_or_404, render
from django.views.generic import TemplateView
from apps.plantations.models import *
from web_project import TemplateLayout
from web_project.template_helpers.theme import TemplateHelper
from django.views.generic import DetailView
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.core.mail import send_mail

"""
This file is a view controller for multiple pages as a module.
Here you can override the page view layout.
Refer to front_pages/urls.py file for more pages.
"""


class FrontPagesView(TemplateView):
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        # A function to init the global layout. It is defined in web_project/__init__.py file
        context = TemplateLayout.init(self, context)
        
        context.update({
            "layout": "front",
            "layout_path": TemplateHelper.set_layout("layout_front.html", context),
            "active_url": self.request.path,
        })
        
        # جلب جميع النباتات أولاً (سيتم تصفيتها عبر AJAX لاحقاً)
        context["plants"] = Plants.objects.all()
        context["categories"] = Categories.objects.all()
        
        TemplateHelper.map_context(context)
        return context
    
    def get(self, request, *args, **kwargs):
        if request.headers.get('X-Requested-With') == 'XMLHttpRequest':
            # إذا كان الطلب AJAX، نرجع البيانات كـ JSON
            category_name = request.GET.get('category')
            
            category_mapping = {
                'fruits': 'fruite',
                'vegetables': 'vegetable',
                'grains': 'grain',
                'herbs': 'herbs',
                'all': None
            }
            
            if category_name in category_mapping:
                if category_name == 'all':
                    plants = Plants.objects.all()
                else:
                    plants = Plants.objects.filter(
                        category__category_name=category_mapping[category_name]
                    )
                
                plants_data = []
                for plant in plants:
                    plants_data.append({
                        'id': plant.id,
                        'plant_name': plant.plant_name,
                        'category': plant.category.get_category_name_display(),
                        'water_requirement': plant.water_requirement,
                        'fertilizer_requirement': plant.fertilizer_requirement,
                        'harvest': plant.harvest,
                        'validity': plant.validity,
                        'informations': plant.informations,
                        'image_url': plant.image.url,
                    })
                
                return JsonResponse({'plants': plants_data})
        
        return super().get(request, *args, **kwargs)


def plant_detail_modal(request, plant_id):
    plant = get_object_or_404(Plants, id=plant_id)
    
    data = {
        'id': plant.id,
        'plant_name': plant.plant_name,
        'category': plant.category.get_category_name_display(),
        'water_requirement': plant.water_requirement,
        'fertilizer_requirement': plant.fertilizer_requirement,
        'harvest': plant.harvest,
        'validity': plant.validity,
        'informations': plant.informations,
        'image_url': plant.image.url,
        'img1_url': plant.img1.url if plant.img1 else None,
        'img2_url': plant.img2.url if plant.img2 else None,
        'img3_url': plant.img3.url if plant.img3 else None,
    }
    
    return JsonResponse(data)


@csrf_exempt
def contact_us(request):
    if request.method == 'POST':
        name = request.POST.get('name')
        email = request.POST.get('email')
        phone = request.POST.get('phone', '')
        subject = request.POST.get('subject', 'استفسار عام')
        message = request.POST.get('message')
        
        # هنا يمكنك إضافة إرسال البريد الإلكتروني أو حفظ البيانات في قاعدة البيانات
        try:
            send_mail(
                f'{subject} من {name}',
                f'الرسالة: {message}\n\nالبريد: {email}\nالهاتف: {phone}',
                'no-reply@buthra-wahsad.com',
                ['info@buthra-wahsad.com'],
                fail_silently=False,
            )
            return JsonResponse({'success': True})
        except Exception as e:
            return JsonResponse({'success': False, 'error': str(e)})
    
    return JsonResponse({'success': False, 'error': 'Method not allowed'}, status=405)