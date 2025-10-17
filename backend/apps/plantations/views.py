from django.shortcuts import get_object_or_404, redirect, render
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.generic import TemplateView, ListView
from apps.generals.models import AreaSeason
from apps.plantations.models import Categories, Plants, Crops
from web_project import TemplateLayout
from .forms import PlantForm, CropForm, WateringForm, FertilizationForm
from django.utils import timezone
from datetime import date, datetime, timedelta
from django.views.generic import DetailView
from django.contrib import messages
from apps.marketing.models import Product
from django.utils.timezone import now

#دالة عرض النباتات بحسب الصنف
class PlantationsView(TemplateView):
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        # جلب جميع الأصناف
        categories = Categories.objects.all()
        context["categories"] = categories
         # تخزين اسم المسار الحالي في الجلسة
        category_name = None
        if self.request.path.startswith('/vegetables/'):
            category_name = "vegetable"
        elif self.request.path.startswith('/fruits/'):
            category_name = "fruite"
        elif self.request.path.startswith('/grains/'):
            category_name = "grain"
        elif self.request.path.startswith('/herbs/'):
            category_name = "herbs"  
        if category_name:
            category = Categories.objects.filter(category_name=category_name).first()
            if category:
                context["current_category"] = category    
        # عرض تفاصيل نبات معين
        if 'plant_id' in self.kwargs:
            plant_id = self.kwargs['plant_id']
            context["plant"] = get_object_or_404(Plants, id=plant_id)
            context["page_title"] = "تفاصيل النبات"
            context["template_name"] = "plant_details.html"   
        # تحديد الصفحة المطلوبة بناءً على المسار
        if self.request.path == '/vegetables/':
            context["plants"] = Plants.objects.filter(category__category_name="vegetable")
            context["page_title"] = "الخضروات"
        elif self.request.path == '/fruits/':
            context["plants"] = Plants.objects.filter(category__category_name="fruite")
            context["page_title"] = "الفواكه"
        elif self.request.path == '/grains/':
            context["plants"] = Plants.objects.filter(category__category_name="grain")
            context["page_title"] = "الحبوب"
        elif self.request.path == '/herbs/':
            context["plants"] = Plants.objects.filter(category__category_name="herbs")
            context["page_title"] = "الاعشاب"
        else:
            context["categories"] = Categories.objects.all()
            context["plants"] = Plants.objects.all()
        
        return context

#دالة تمرر النباتات الى صفحة المحاصيل 
# def plants_list_view(request):
#     # جلب المنطقة الخاصة بالمستخدم
#     user_area = request.user.profile.area
    
#     # التاريخ الحالي بتنسيق MM-DD
#     current_date_str = timezone.now().strftime("%m-%d")
#     current_date = datetime.strptime(current_date_str, "%m-%d")
    
#     # قائمة لتخزين النباتات المتاحة للزراعة
#     available_plants = []
    
#     # جلب جميع النباتات
#     all_plants = Plants.objects.all()
    
#     for plant in all_plants:
#         # جلب مواسم النبات في منطقة المستخدم
#         seasons = AreaSeason.objects.filter(
#             area=user_area,
#             season__plant=plant
#         )
        
#         # التحقق من وجود مواسم لهذا النبات في المنطقة
#         if seasons.exists():
#             for season in seasons:
#                 try:
#                     # تحويل تواريخ الموسم من نص إلى تاريخ
#                     start_date = datetime.strptime(season.start_date, "%m-%d")
#                     end_date = datetime.strptime(season.end_date, "%m-%d")
                    
#                     # التحقق إذا كان التاريخ الحالي ضمن الموسم
#                     if start_date <= current_date <= end_date:
#                         available_plants.append(plant)
#                         break  # لا داعي للتحقق من المواسم الأخرى لنفس النبات
#                 except ValueError:
#                     continue  # في حالة وجود تنسيق تاريخ غير صحيح
    
#     # تمرير النباتات المتاحة فقط إلى التمبلت
#     return render(request, 'crop_list.html', {'plants': available_plants})


#دالة لجلب الاصناف 
class CategoriesListView(ListView):
    model = Categories
    template_name = "categories.html"
    context_object_name = "categories"
    def get_queryset(self):
        category_id = self.kwargs.get("category_id")
        category = get_object_or_404(Categories, id=category_id)
        return Plants.objects.filter(category=category)
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        context["category"] = get_object_or_404(Categories, id=self.kwargs.get("category_id"))
        return context

#دالة اضافة وتعديل نبات    
@csrf_exempt
def manage_plant(request):
    if request.method == 'POST':
        plant_id = request.POST.get('plantId', None)
        category_id = request.POST.get('category')
        plant_name = request.POST.get('plantName')
        water = request.POST.get('water')
        fertilizer = request.POST.get('fertilizer')
        harvest = request.POST.get('harvest')
        validity = request.POST.get('validity')
        informations = request.POST.get('informations')
        image = request.FILES.get('image')
        img1 = request.FILES.get('img1')
        img2 = request.FILES.get('img2')
        img3 = request.FILES.get('img3')

        if plant_id:  # تعديل النبات
            plant = get_object_or_404(Plants, id=plant_id)
            form = PlantForm(request.POST, request.FILES, instance=plant)
        else:  # إضافة نبات جديد
            form = PlantForm(request.POST, request.FILES)

        if form.is_valid():
            plant = form.save()
            return JsonResponse({"success": True, "id": plant.id, "message": "تم حفظ النبات بنجاح!"})
        else:
            return JsonResponse({"success": False, "errors": form.errors})
    
    return JsonResponse({"success": False, "message": "طلب غير صالح"})

#دالة حذف نبات
@csrf_exempt
def delete_plant(request, plant_id):
    if request.method == 'POST':
        plant = get_object_or_404(Plants, id=plant_id)
        plant.delete()
        return JsonResponse({"success": True, "message": "تم حذف النبات بنجاح!"})
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

class AvailablePlantsMixin:
    def get_available_plants(self):
        user_area = self.request.user.profile.area
        current_date_str = timezone.now().strftime("%m-%d")
        current_date = datetime.strptime(current_date_str, "%m-%d")
        
        available_plants = []
        
        for plant in Plants.objects.all():
            seasons = AreaSeason.objects.filter(area=user_area, season__plant=plant)
            
            if not seasons.exists():
                available_plants.append(plant)
                continue
                
            for season in seasons:
                try:
                    start_date = datetime.strptime(season.start_date, "%m-%d")
                    end_date = datetime.strptime(season.end_date, "%m-%d")
                    
                    if start_date <= current_date <= end_date:
                        available_plants.append(plant)
                        break
                except ValueError:
                    continue
        
        return available_plants


#دالة عرض المحاصيل الزراعية
class CropListView(AvailablePlantsMixin, ListView):
    model = Crops
    template_name = 'crop_list.html'
    context_object_name = 'crops'

    def get_queryset(self):
        user = self.request.user
        crop_status = self.kwargs.get('status', 'growing')  
        if crop_status == 'growing':
            crops = Crops.objects.filter(user=user, status='growing')
        elif crop_status == 'harvested':
            crops = Crops.objects.filter(user=user, status='harvested')
        elif crop_status == 'failed':
            crops = Crops.objects.filter(user=user, status='failed')
        else:
            crops = Crops.objects.filter(user=user)
        return crops
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        user = self.request.user
        context['crop_list_harvested'] = Crops.objects.filter(user=user, status='harvested')
        context['crop_list_failed'] = Crops.objects.filter(user=user, status='failed')
        context['page_title'] = 'قائمة المزروعات'
        context['plants'] = self.get_available_plants()
        context["layout_path"]
        return context

#دالة عرض تفاصيل المحصول الزراعي
class CropDetailView(DetailView):
    model = Crops
    template_name = 'crop_detail.html'
    context_object_name = 'crop'

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        # context = super().get_context_data(**kwargs)
        crop = self.get_object()

        # حساب عدد الأيام المتبقية لكل موعد
        def days_left(target_date):
            if target_date:
                delta = (target_date - date.today()).days
                return max(delta, 0)
            return None

        context['water_days_left'] = days_left(crop.next_watering_date)
        context['fertilizer_days_left'] = days_left(crop.next_fertilization_date)
        context['harvest_days_left'] = days_left(crop.harvest_date)
        
        context["layout_path"]
        return context
    
#دالة اضافة محصول زراعي
@csrf_exempt
def manage_crop(request):
    if request.method == 'POST':
        crop_id = request.POST.get('cropId', None)
        plant_id = request.POST.get('plant')
        crop_name = request.POST.get('crop_name')

        if crop_id:  # تعديل
            crop = get_object_or_404(Crops, id=crop_id)
            form = CropForm(request.POST, instance=crop)
        else:  # إضافة
            form = CropForm(request.POST)

        if form.is_valid():
            crop = form.save(commit=False)
            if not crop_id:
                crop.user = request.user  # ربط بالمستخدم الحالي فقط عند الإضافة
            crop.calculate_next_dates()  # حساب التواريخ التلقائية
            crop.save()
            return JsonResponse({
                "success": True,
                "id": crop.id,
                "message": "تم حفظ المزروع بنجاح!"
            })
        else:
            return JsonResponse({
                "success": False,
                "errors": form.errors
            })

    return JsonResponse({
        "success": False,
        "message": "طلب غير صالح"
    })
    
#دالة حذف محصول زراعي
@csrf_exempt
def delete_crop(request, crop_id):
    if request.method == 'POST':
        crop = get_object_or_404(Crops, id=crop_id)
        crop.delete()
        return JsonResponse({"success": True, "message": "تم حذف المزروع بنجاح!"})
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

# دالة الري
def watering_crop(request, crop_id):
    if not request.user.is_authenticated:
        return JsonResponse({'status': 'error', 'message': 'يجب تسجيل الدخول أولاً'}, status=403)
    
    crop = get_object_or_404(Crops, id=crop_id)
    today = date.today()
    
    # التحقق من موعد الري
    if crop.next_watering_date > today:
        days_left = (crop.next_watering_date - today).days
        return JsonResponse({
            'status': 'warning',
            'message': f'لم يحن موعد الري بعد! متبقي {days_left} يوم',
            'days_left': days_left
        }, status=200)
    
    try:
        # تحديث موعد الري التالي
        crop.next_watering_date = today + timedelta(days=crop.plant.water_requirement)
        crop.save()
        
        return JsonResponse({
            'status': 'success',
            'message': f'تم ري المحصول "{crop.crop_name}" بنجاح',
            'new_date': crop.next_watering_date.strftime("%Y-%m-%d"),
            'water_days_left': crop.plant.water_requirement
        })
    except Exception as e:
        return JsonResponse({
            'status': 'error',
            'message': f'حدث خطأ أثناء عملية الري: {str(e)}'
        }, status=500)
        
        
# دالة التسميد
def fertilization_crop(request, crop_id):
    if not request.user.is_authenticated:
        return JsonResponse({'status': 'error', 'message': 'يجب تسجيل الدخول أولاً'}, status=403)
    
    crop = get_object_or_404(Crops, id=crop_id)
    today = date.today()
    
    if crop.next_fertilization_date > today:
        days_left = (crop.next_fertilization_date - today).days
        return JsonResponse({
            'status': 'warning',
            'message': f'لم يحن موعد التسميد بعد! متبقي {days_left} يوم',
            'days_left': days_left
        }, status=200)
    
    try:
        crop.next_fertilization_date = today + timedelta(days=crop.plant.fertilizer_requirement)
        crop.save()
        
        return JsonResponse({
            'status': 'success',
            'message': f'تم تسميد المحصول "{crop.crop_name}" بنجاح',
            'new_date': crop.next_fertilization_date.strftime("%Y-%m-%d"),
            'fertilizer_days_left': crop.plant.fertilizer_requirement
        })
    except Exception as e:
        return JsonResponse({
            'status': 'error',
            'message': f'حدث خطأ أثناء عملية التسميد: {str(e)}'
        }, status=500)
        
        
# دالة الحصاد وانشاء منتج زراعي
def harvest_crop(request, crop_id):
    if not request.user.is_authenticated:
        return JsonResponse({'status': 'error', 'message': 'يجب تسجيل الدخول أولاً'}, status=403)
    
    crop = get_object_or_404(Crops, id=crop_id)
    plant = get_object_or_404(Plants, id=crop.plant.pk)
    today = date.today()
    
    # التحقق من حالة المحصول
    if crop.status == 'harvested':
        return JsonResponse({
            'status': 'warning',
            'message': 'المحصول تم حصاده بالفعل!'
        }, status=200)
    
    # التحقق من موعد الحصاد
    if crop.harvest_date > today:
        days_left = (crop.harvest_date - today).days
        return JsonResponse({
            'status': 'warning',
            'message': f'لم يحن موعد الحصاد بعد! متبقي {days_left} يوم',
            'days_left': days_left
        }, status=200)
    
    if request.method == 'POST':
        try:
            unit = request.POST.get('unit')
            quantity = int(request.POST.get('quantity', 0))
            unit_price = float(request.POST.get('unit_price', 0))
            
            if quantity <= 0 or unit_price <= 0:
                raise ValueError('يجب أن تكون الكمية والسعر أكبر من الصفر')
            
            expiration_date = now().date() + timedelta(days=plant.validity)
            
            # إنشاء المنتج
            product = Product.objects.create(
                crop=crop,
                name=plant.plant_name,
                image=plant.image,
                quantity=quantity,
                unit=unit,
                unit_price=unit_price,
                expiration_date=expiration_date,
                is_available=True
            )
            
            # تحديث حالة المحصول
            crop.status = 'harvested'
            if not crop.harvest_date:
                crop.harvest_date = today
            crop.save()
            
            return JsonResponse({
                'status': 'success',
                'message': f'تم حصاد المحصول "{crop.crop_name}" بنجاح وإضافة المنتج',
                'product_id': product.id
            })
            
        except ValueError as e:
            return JsonResponse({
                'status': 'error',
                'message': f'بيانات غير صالحة: {str(e)}'
            }, status=400)
            
        except Exception as e:
            return JsonResponse({
                'status': 'error',
                'message': f'حدث خطأ أثناء الحصاد: {str(e)}'
            }, status=500)
    
    return JsonResponse({
        'status': 'error',
        'message': 'طريقة الطلب غير مسموحة'
    }, status=405)
    
    
# دالة التلف
def fail_crop(request, crop_id):
    crop = get_object_or_404(Crops, id=crop_id)

    if request.method == 'POST':
        crop.status = 'failed'
        crop.save()
        messages.warning(request, f"تم وضع المحصول '{crop.crop_name}' في حالة تالف.")

        if request.headers.get('x-requested-with') == 'XMLHttpRequest':
            return JsonResponse({"success": True, "message": "تم اتلاف المزروع بنجاح!"})
        
        return redirect('crop_detail', pk=crop.id)

    return JsonResponse({"success": False, "message": "عملية الإتلاف لم تتم."})
