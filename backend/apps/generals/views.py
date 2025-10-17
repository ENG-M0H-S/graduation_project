from io import BytesIO
from django.http import JsonResponse
from django.shortcuts import render, get_object_or_404
from django.views.generic import TemplateView, ListView
from django.views.decorators.csrf import csrf_exempt
from django.contrib import messages
from weasyprint import HTML
from apps.generals.weather_utils import get_weather_for_governate
from apps.marketing.models import Order, Product, Sale
from auth.models import Profile
from web_project import TemplateLayout
from .models import AreaSeason, Governates
from apps.generals.models import Governates, Areas, Seasons
from apps.plantations.models import Crops, Plants
from .forms import *
from django.db import IntegrityError
from django.shortcuts import render
from django.db.models import Q, Sum, Prefetch, F, functions, Count, Value, CharField
from django.db import models  
from django.http import HttpResponse
from django.template.loader import render_to_string
import pandas as pd
from django.utils import timezone

from django.db.models.functions import Concat


class GeneralsView(TemplateView):
    template_name = "govarnates.html"
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context["governates"] = Governates.objects.all()  
        context["areas"] = Areas.objects.all()
        context["seasons"] = Seasons.objects.all()
        context["areaseasons"] = AreaSeason.objects.all()
        context["plants"] = Plants.objects.all()

        return context

def plants_list_ajax(request):
    if request.headers.get("x-requested-with") == "XMLHttpRequest":
        plants = Plants.objects.all().values("id", "plant_name")
        return JsonResponse({"plants": list(plants)})
    return JsonResponse({"error": "غير مصرح"}, status=400)
   
class AreasListView(ListView):
    model = Areas
    template_name = "areas.html"
    context_object_name = "areas"
    
class SeasonsListView(ListView):
    model = Seasons
    template_name = "seasons.html"
    context_object_name = "seasons"

class AreaSeasonsListView(ListView):
    model = AreaSeason
    template_name = "areaseasons.html"
    context_object_name = "areaseasons"
    paginate_by = 10  # الترقيم الصفحي
    ordering = ['id']
    
    def get_queryset(self):
        queryset = super().get_queryset().select_related('area', 'season')
        
        # فلترة حسب المنطقة
        area_id = self.request.GET.get('area')
        if area_id:
            queryset = queryset.filter(area_id=area_id)
        
        # فلترة حسب الموسم
        season_id = self.request.GET.get('season')
        if season_id:
            queryset = queryset.filter(season_id=season_id)
        
        # بحث بالاسم
        search_query = self.request.GET.get('search')
        if search_query:
            queryset = queryset.filter(
                Q(area__area_name__icontains=search_query) |
                Q(season__season_name__icontains=search_query)
            )
        
        return queryset.order_by('id')
    
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        
        # إضافة معلومات الترقيم إلى السياق
        page_obj = context['page_obj']
        paginator = page_obj.paginator
        
        context.update({
            'areas': Areas.objects.all(),
            'seasons': Seasons.objects.all(),
            'current_area': self.request.GET.get('area', ''),
            'current_season': self.request.GET.get('season', ''),
            'current_search': self.request.GET.get('search', ''),
            'paginator': paginator,
            'is_paginated': paginator.num_pages > 1,
        })
        return context

class GovernatesListView(ListView):
    model = Governates
    template_name = "govarnates.html"
    context_object_name = "governates"
    
@csrf_exempt  # تعطيل CSRF مؤقتًا (يمكن تحسين ذلك بإرسال التوكن من الـ JS)
def Add_Governate(request):
    if request.method == 'POST':
        governate_id = request.POST.get('governateId', None)
        gv_name = request.POST.get('gv_name')

        if governate_id:  # إذا كانت هذه عملية تعديل
            governate = get_object_or_404(Governates, id=governate_id)
            governate.gv_name = gv_name
            governate.save()
            return JsonResponse({"success": True, "id": governate.id, "message": "تم التعديل بنجاح!"})
        else:  # إذا كانت هذه عملية إضافة
            form = GovernateForm(request.POST)
            if form.is_valid():
                new_governate = form.save()
                return JsonResponse({"success": True, "id": new_governate.id, "message": "تمت إضافة المحافظة بنجاح!"})
            else:
                return JsonResponse({"success": False, "errors": form.errors})
    else:
        return JsonResponse({"success": False, "message": "طلب غير صالح"})   

@csrf_exempt  # تعطيل CSRF مؤقتًا (يفضل استخدام التوكن بدلًا من ذلك)
def Delete_Governate(request, governate_id):
    if request.method == 'POST':
        governate = get_object_or_404(Governates, id=governate_id)
        governate.delete()
        return JsonResponse({"success": True, "message": "تم حذف المحافظة بنجاح!"})
    
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

@csrf_exempt  # يفضل استخدام توكن CSRF بدلًا من تعطيله
def Add_Area(request):
    if request.method == 'POST':
        area_id = request.POST.get('areaId', None)
        governate_id = request.POST.get('governates')
        area_name = request.POST.get('area_name')

        if area_id:  # تعديل المنطقة
            area = get_object_or_404(Areas, id=area_id)
            area.governates_id = governate_id
            area.area_name = area_name
            area.save()
            return JsonResponse({"success": True, "id": area.id, "message": "تم تعديل المنطقة بنجاح!"})
        else:  # إضافة منطقة جديدة
            form = AreaForm(request.POST)
            if form.is_valid():
                new_area = form.save()
                return JsonResponse({"success": True, "id": new_area.id, "message": "تمت إضافة المنطقة بنجاح!"})
            else:
                return JsonResponse({"success": False, "errors": form.errors})
    
    return JsonResponse({"success": False, "message": "طلب غير صالح"})

@csrf_exempt
def Delete_Area(request, area_id):
    if request.method == 'POST':
        area = get_object_or_404(Areas, id=area_id)
        area.delete()
        return JsonResponse({"success": True, "message": "تم حذف المنطقة بنجاح!"})
    
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

@csrf_exempt
def Add_Season(request):
    if request.method == 'POST':
        season_id = request.POST.get('seasonId')
        season_name = request.POST.get('season_name')
        plant_id = request.POST.get('plant')

        if season_id:  # تعديل
            season = get_object_or_404(Seasons, id=season_id)
            season.season_name = season_name
            season.plant_id = plant_id
            season.save()
            return JsonResponse({"success": True, "id": season.id, "message": "تم التعديل بنجاح!"})
        else:  # إضافة
            form = SeasonForm(request.POST)
            if form.is_valid():
                new_season = form.save()
                return JsonResponse({"success": True, "id": new_season.id, "message": "تمت إضافة الموسم بنجاح!"})
            else:
                return JsonResponse({"success": False, "errors": form.errors})
    else:
        return JsonResponse({"success": False, "message": "طلب غير صالح"})

@csrf_exempt
def Delete_Season(request, season_id):
    if request.method == 'POST':
        season = get_object_or_404(Seasons, id=season_id)
        season.delete()
        return JsonResponse({"success": True, "message": "تم حذف الموسم بنجاح!"})
    
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

@csrf_exempt
def Add_Area_Season(request):
    if request.method == 'POST':
        area_season_id = request.POST.get('areaSeasonId', None)
        area_id = request.POST.get('area_id')
        season_id = request.POST.get('season_id')
        start_date = request.POST.get('start_date')  # سيأتي بالشكل MM-DD
        end_date = request.POST.get('end_date')      # سيأتي بالشكل MM-DD

        # عملية التعديل
        if area_season_id:
            area_season = get_object_or_404(AreaSeason, id=area_season_id)
            area_season.area_id = area_id
            area_season.season_id = season_id
            area_season.start_date = start_date
            area_season.end_date = end_date
            try:
                area_season.save()
                return JsonResponse({"success": True, "message": "تم التعديل بنجاح!"})
            except IntegrityError:
                return JsonResponse({"success": False, "errors": {"__all__": ["هذا الموسم موجود بالفعل لهذه المنطقة."]}})
        
        # عملية الإضافة
        else:
            try:
                new_area_season = AreaSeason(
                    area_id=area_id,
                    season_id=season_id,
                    start_date=start_date,
                    end_date=end_date
                )
                new_area_season.save()
                return JsonResponse({
                    "success": True, 
                    "id": new_area_season.id, 
                    "message": "تمت إضافة موسم المنطقة بنجاح!"
                })
            except IntegrityError:
                return JsonResponse({
                    "success": False, 
                    "errors": {"__all__": ["هذا الموسم موجود بالفعل لهذه المنطقة."]}
                })
    else:
        return JsonResponse({"success": False, "message": "طلب غير صالح"})
    
# حذف موسم منطقة
@csrf_exempt
def Delete_Area_Season(request, area_season_id):
    if request.method == 'POST':
        try:
            area_season = AreaSeason.objects.get(id=area_season_id)
            area_season.delete()
            return JsonResponse({"success": True, "message": "تم حذف موسم المنطقة بنجاح!"})
        except AreaSeason.DoesNotExist:
            return JsonResponse({"success": False, "error": "لم يتم العثور على موسم المنطقة"}, status=404)
    return JsonResponse({"success": False, "error": "طلب غير صالح"}, status=400)

def Days(request):
    days = range(1, 31)  # إنشاء قائمة بالأرقام من 1 إلى 30
    return render(request, 'areaseasons.html', {'days': days})


#------------------------reports--------------------------

#احصائيات المستخدمين
class website_dashboard(TemplateView):

    template_name = "index.html"
    
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context["total_users"] = Profile.objects.count()
        context["farmers"] = Profile.objects.filter(user_type='farmer').count()
        context["merchants"] = Profile.objects.filter(user_type='merchant').count()
        context["managers"] = Profile.objects.filter(user_type='manager').count()
        
        # إحصائيات المحاصيل
        context["total_crops"] = Crops.objects.count()
        context["growing_crops"] = Crops.objects.filter(status='growing').count()
        context["harvested_crops"] = Crops.objects.filter(status='harvested').count()
        context["failed_crops"] = Crops.objects.filter(status='failed').count()
        
        
        # إحصائيات الطلبات
        context["total_orders"] = Order.objects.count()
        context["pending_orders"] = Order.objects.filter(status='pending').count()
        context["completed_orders"] = Order.objects.filter(status='completed').count()
        context["canceled_orders"] = Order.objects.filter(status='canceled').count()
        context["total_orders_value"] = Order.objects.aggregate(total=Sum('total_price'))['total'] or 0
        
        # إحصائيات المبيعات
        context["total_sales"] = Sale.objects.count()
        context["total_sales_value"] = Sale.objects.aggregate(total=Sum('total_price'))['total'] or 0
        
        # حساب النسب المئوية
        total_value = context["total_orders_value"] + context["total_sales_value"]
        if total_value > 0:
            context["orders_percentage"] = round((context["total_orders_value"] / total_value) * 100, 2)
            context["sales_percentage"] = round((context["total_sales_value"] / total_value) * 100, 2)
        else:
            context["orders_percentage"] = 0
            context["sales_percentage"] = 0
        
        
        # إحصائيات المنتجات
        context['total_products'] = Product.objects.count()
        context['available_products'] = Product.objects.filter(is_available=True,expiration_date__gt=timezone.now().date()).count()
        context['available_expired_products'] = Product.objects.filter(is_available=True,expiration_date__lte=timezone.now().date()).count()
        context['unavailable_products'] = Product.objects.filter(is_available=False).count()
        
        
        context["layout_path"]
        
        
        
        return context

#تصدير المستخدمين الى ملف pdf    
def export_users_pdf(request):
    # جلب بيانات التقرير الكامل
    users_data = Profile.objects.select_related('user', 'area').all()
    
    html_string = render_to_string('reports/users_report.html', {
        'users': users_data,
        'title': 'تقرير المستخدمين'
    })
    
    pdf = HTML(string=html_string).write_pdf()
    response = HttpResponse(pdf, content_type='application/pdf')
    response['Content-Disposition'] = 'attachment; filename="users_report.pdf"'
    return response

#تصدير المستخدمين الى ملف excel
def export_users_excel(request):
    users_data = Profile.objects.select_related('user', 'area').values(
        'user__username',
        'user_type',
        'email',
        'phone_number',
        'area__area_name'
    )
    
    df = pd.DataFrame(users_data)
    df.rename(columns={
        'user__username': 'اسم المستخدم',
        'user_type': 'نوع المستخدم',
        'email': 'البريد الإلكتروني',
        'phone_number': 'رقم الهاتف',
        'area__area_name': 'المنطقة'
    }, inplace=True)
    
    response = HttpResponse(content_type='application/ms-excel')
    response['Content-Disposition'] = 'attachment; filename="users_report.xlsx"'
    df.to_excel(response, index=False)
    return response


def export_crops_pdf(request):
    # جلب البيانات مصنفة حسب المنطقة
    areas = Areas.objects.prefetch_related(
        Prefetch('profile_set__user__crops_set', 
                queryset=Crops.objects.select_related('plant', 'user'))
    ).all()
    
    html_string = render_to_string('reports/crops_report.html', {
        'areas': areas,
        'title': 'تقرير المحاصيل الزراعية حسب المنطقة'
    })
    
    pdf = HTML(string=html_string).write_pdf()
    response = HttpResponse(pdf, content_type='application/pdf')
    response['Content-Disposition'] = 'attachment; filename="crops_report.pdf"'
    return response
  

def export_crops_excel(request):
    crops_data = Crops.objects.select_related(
        'plant', 'user', 'user__profile__area'
    ).values(
        'crop_name',
        'plant__plant_name',
        'user__username',
        'user__profile__area__area_name',
        'planting_date',
        'harvest_date',
        'status'
    )
    
    df = pd.DataFrame(crops_data)
    df.rename(columns={
        'crop_name': 'اسم المحصول',
        'plant__plant_name': 'نوع النبات',
        'user__username': 'المزارع',
        'user__profile__area__area_name': 'المنطقة',
        'planting_date': 'تاريخ الزراعة',
        'harvest_date': 'تاريخ الحصاد',
        'status': 'الحالة'
    }, inplace=True)
    
    # تحويل الحالة إلى نص مفهوم
    status_mapping = {
        'growing': 'في مرحلة النمو',
        'harvested': 'تم الحصاد',
        'failed': 'محصول تالف'
    }
    df['الحالة'] = df['الحالة'].map(status_mapping)
    
    response = HttpResponse(content_type='application/ms-excel')
    response['Content-Disposition'] = 'attachment; filename="crops_report.xlsx"'
    df.to_excel(response, index=False)
    return response  
 
def export_sales_orders_pdf(request):
    # جلب البيانات مصنفة حسب المنطقة
    areas = Areas.objects.prefetch_related(
        Prefetch('profile_set__user__orders', 
                queryset=Order.objects.select_related('user')),
        Prefetch('profile_set__user__purchases', 
                queryset=Sale.objects.select_related('product', 'customer_name'))
    ).all()
    
    # حساب الإجماليات
    total_orders = Order.objects.count()
    total_sales = Sale.objects.count()
    total_orders_value = Order.objects.aggregate(total=Sum('total_price'))['total'] or 0
    total_sales_value = Sale.objects.aggregate(total=Sum('total_price'))['total'] or 0
    
    html_string = render_to_string('reports/sales_orders_report.html', {
        'areas': areas,
        'title': 'تقرير المبيعات والطلبات حسب المنطقة',
        'total_orders': total_orders,
        'total_sales': total_sales,
        'total_orders_value': total_orders_value,
        'total_sales_value': total_sales_value
    })
    
    pdf = HTML(string=html_string).write_pdf()
    response = HttpResponse(pdf, content_type='application/pdf')
    response['Content-Disposition'] = 'attachment; filename="sales_orders_report.pdf"'
    return response

def export_sales_orders_excel(request):
    # بيانات الطلبات مع التاريخ فقط
    orders_data = Order.objects.select_related(
        'user', 'user__profile__area'
    ).annotate(
        order_date_only=models.functions.TruncDate('order_date')
    ).values(
        'id',
        'user__username',
        'user__profile__area__area_name',
        'order_date_only',
        'total_price',
        'status'
    )
    
    # بيانات المبيعات مع التاريخ فقط
    sales_data = Sale.objects.select_related(
        'product', 'customer_name', 'customer_name__profile__area'
    ).annotate(
        sold_date_only=models.functions.TruncDate('sold_at')
    ).values(
        'id',
        'product__name',
        'quantity',
        'unit',
        'total_price',
        'sold_date_only',
        'customer_name__username',
        'customer_name__profile__area__area_name'
    )
    
    # إنشاء DataFrames
    df_orders = pd.DataFrame(list(orders_data))
    df_sales = pd.DataFrame(list(sales_data))
    
    # تسمية الأعمدة للطلبات
    df_orders.rename(columns={
        'id': 'رقم الطلب',
        'user__username': 'العميل',
        'user__profile__area__area_name': 'المنطقة',
        'order_date_only': 'تاريخ الطلب',
        'total_price': 'القيمة (ريال)',
        'status': 'حالة الطلب'
    }, inplace=True)
    
    # تسمية الأعمدة للمبيعات
    df_sales.rename(columns={
        'id': 'رقم البيع',
        'product__name': 'المنتج',
        'quantity': 'الكمية',
        'unit': 'الوحدة',
        'total_price': 'القيمة (ريال)',
        'sold_date_only': 'تاريخ البيع',
        'customer_name__username': 'العميل',
        'customer_name__profile__area__area_name': 'المنطقة'
    }, inplace=True)
    
    # تحويل حالة الطلب إلى نص مفهوم
    status_mapping = {
        'pending': 'قيد التنفيذ',
        'completed': 'مكتمل',
        'canceled': 'ملغي'
    }
    df_orders['حالة الطلب'] = df_orders['حالة الطلب'].map(status_mapping)
    
    # إنشاء شيت الإجماليات
    summary_data = {
        'نوع العملية': ['الطلبات', 'المبيعات'],
        'العدد': [len(df_orders), len(df_sales)],
        'الإجمالي (ريال)': [df_orders['القيمة (ريال)'].sum(), df_sales['القيمة (ريال)'].sum()]
    }
    df_summary = pd.DataFrame(summary_data)
    
    # إنشاء Excel مع 3 شيتات
    output = BytesIO()
    with pd.ExcelWriter(output, engine='openpyxl') as writer:
        df_summary.to_excel(writer, sheet_name='الإجماليات', index=False)
        df_orders.to_excel(writer, sheet_name='الطلبات', index=False)
        df_sales.to_excel(writer, sheet_name='المبيعات', index=False)
    
    # تنزيل الملف
    response = HttpResponse(content_type='application/ms-excel')
    response['Content-Disposition'] = 'attachment; filename="sales_orders_report.xlsx"'
    response.write(output.getvalue())
    return response

def export_products_report_pdf(request):
    # جلب البيانات مصنفة حسب المنطقة باستخدام العلاقة الصحيحة
    areas = Areas.objects.prefetch_related(
        Prefetch('profile_set__user__crops_set__product',
                queryset=Product.objects.filter(is_available=True)
                      .select_related('crop', 'crop__user', 'crop__user__profile'))
    ).all()
    
    # حساب الإجماليات
    total_products = Product.objects.count()
    available_products = Product.objects.filter(is_available=True).count()
    expired_products = Product.objects.filter(
        is_available=True,
        expiration_date__lte=timezone.now().date()
    ).count()
    unavailable_products = Product.objects.filter(is_available=False).count()
    
    # تحضير بيانات المناطق مع منتجاتها
    area_data = []
    for area in areas:
        products_in_area = []
        for profile in area.profile_set.all():
            for product in Product.objects.filter(
                crop__user=profile.user,
                is_available=True
            ).select_related('crop', 'crop__user', 'crop__user__profile'):
                products_in_area.append(product)
        
        area_data.append({
            'area': area,
            'products': products_in_area
        })
    
    html_string = render_to_string('reports/products_report.html', {
        'area_data': area_data,
        'title': 'تقرير المنتجات حسب المنطقة',
        'total_products': total_products,
        'available_products': available_products,
        'expired_products': expired_products,
        'unavailable_products': unavailable_products,
        'now': timezone.now()
    })
    
    pdf = HTML(string=html_string).write_pdf()
    response = HttpResponse(pdf, content_type='application/pdf')
    response['Content-Disposition'] = 'attachment; filename="products_report.pdf"'
    return response

def export_products_report_excel(request):
    try:
        # جلب بيانات المنتجات مع العلاقة الصحيحة
        products_data = Product.objects.select_related(
            'crop', 'crop__user', 'crop__user__profile', 'crop__user__profile__area'
        ).annotate(
            area_name=F('crop__user__profile__area__area_name'),
            farmer_name=F('crop__user__username')
        ).values(
            'id',
            'name',
            'quantity',
            'unit',
            'unit_price',
            'created_at',
            'expiration_date',
            'is_available',
            'farmer_name',
            'area_name'
        )
        
        # تحويل QuerySet إلى قائمة من القواميس
        products_list = list(products_data)
        
        # إنشاء DataFrame
        df_products = pd.DataFrame(products_list)
        
        # حساب حالة المنتج باستخدام pandas
        today = timezone.now().date()
        df_products['status'] = 'متوفر'  # القيمة الافتراضية
        df_products.loc[df_products['is_available'] == False, 'status'] = 'غير متوفر'
        df_products.loc[(df_products['is_available'] == True) & 
                       (pd.to_datetime(df_products['expiration_date']).dt.date <= today), 'status'] = 'منتهي الصلاحية'
        
        # تسمية الأعمدة
        df_products.rename(columns={
            'id': 'رقم المنتج',
            'name': 'اسم المنتج',
            'quantity': 'الكمية',
            'unit': 'وحدة القياس',
            'unit_price': 'سعر الوحدة (ريال)',
            'created_at': 'تاريخ الإضافة',
            'expiration_date': 'تاريخ الانتهاء',
            'status': 'حالة المنتج',
            'farmer_name': 'المزارع',
            'area_name': 'المنطقة'
        }, inplace=True)
        
        # تحويل التواريخ إلى تنسيق مناسب
        df_products['تاريخ الإضافة'] = pd.to_datetime(df_products['تاريخ الإضافة']).dt.date
        df_products['تاريخ الانتهاء'] = pd.to_datetime(df_products['تاريخ الانتهاء']).dt.date
        
        # إعادة ترتيب الأعمدة وإزالة العمود غير الضروري
        df_products = df_products[[
            'رقم المنتج', 'اسم المنتج', 'المزارع', 'المنطقة',
            'الكمية', 'وحدة القياس', 'سعر الوحدة (ريال)',
            'تاريخ الإضافة', 'تاريخ الانتهاء', 'حالة المنتج'
        ]]
        
        # إنشاء شيت الإجماليات
        summary_data = {
            'نوع الإحصائية': [
                'إجمالي المنتجات',
                'المنتجات المتوفرة',
                'المنتجات المتوفرة منتهية الصلاحية',
                'المنتجات غير المتوفرة'
            ],
            'العدد': [
                len(df_products),
                len(df_products[df_products['حالة المنتج'] == 'متوفر']),
                len(df_products[df_products['حالة المنتج'] == 'منتهي الصلاحية']),
                len(df_products[df_products['حالة المنتج'] == 'غير متوفر'])
            ]
        }
        df_summary = pd.DataFrame(summary_data)
        
        # إنشاء Excel مع شيتين
        output = BytesIO()
        with pd.ExcelWriter(output, engine='openpyxl') as writer:
            df_summary.to_excel(writer, sheet_name='الإجماليات', index=False)
            df_products.to_excel(writer, sheet_name='المنتجات', index=False)
        
        # تنزيل الملف
        response = HttpResponse(content_type='application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')
        response['Content-Disposition'] = 'attachment; filename="products_report.xlsx"'
        response.write(output.getvalue())
        return response
    
    except Exception as e:
        # في حالة حدوث خطأ، يمكنك تسجيله أو إرجاع رسالة خطأ
        return HttpResponse(f"حدث خطأ أثناء إنشاء التقرير: {str(e)}", status=500)
    
#-------------------------------weather------------------------


class GovernateWeatherView(TemplateView):
    template_name = "weather_page.html"
    
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        
        # جلب جميع المحافظات
        governates = Governates.objects.all()
        
        # جلب منطقة المستخدم الحالي إذا كان مسجل دخول
        user_weather = None
        if self.request.user.is_authenticated:
            try:
                user_profile = self.request.user.profile
                if user_profile.area:
                    # جلب بيانات الطقس لمنطقة المستخدم
                    user_area = user_profile.area
                    user_governate = user_area.governates.gv_name
                    weather = get_weather_for_governate(user_governate)
                    
                    if "error" not in weather:
                        user_weather = {
                            "governate": user_governate,
                            "area": user_area.area_name,
                            "weather": {
                                "temperature_c": weather.get("temperature_c"),
                                "condition": weather.get("condition"),
                                "icon": weather.get("icon"),
                                "humidity": weather.get("humidity"),
                                "wind_kph": weather.get("wind_kph"),
                                "localtime": weather.get("localtime"),
                            }
                        }
            except Profile.DoesNotExist:
                pass

        if not governates.exists():
            context["error"] = "عذرًا، لم يتم العثور على مدن."
            return context

        data = []
        for gov in governates:
            # تخطي محافظة المستخدم إذا كانت موجودة لتجنب التكرار
            if user_weather and gov.gv_name == user_weather["governate"]:
                continue
                
            weather = get_weather_for_governate(gov.gv_name)
            if "error" in weather:
                weather_info = {
                    "message": f"تعذر جلب بيانات الطقس لمدينة {gov.gv_name}."
                }
            else:
                weather_info = {
                    "temperature_c": weather.get("temperature_c"),
                    "condition": weather.get("condition"),
                    "icon": weather.get("icon"),
                    "humidity": weather.get("humidity"),
                    "wind_kph": weather.get("wind_kph"),
                    "localtime": weather.get("localtime"),
                }
            data.append({
                "governate": gov.gv_name,
                "weather": weather_info
            })

        context["user_weather"] = user_weather  # بيانات طقس المستخدم
        context["weather_data"] = data  # بيانات باقي المحافظات
        context["layout_path"]  
        
        return context   
