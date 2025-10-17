from django.views.decorators.http import require_POST
import openpyxl
from django.contrib.auth.decorators import login_required
from io import BytesIO
from django.views.generic import View, TemplateView,ListView
from web_project import TemplateLayout
from auditlog.models import LogEntry
from user_sessions.models import Session
from .models import Account ,Transactions
from user_agents import parse
from django.utils import timezone
from django.http import HttpResponse, JsonResponse
from django.db import transaction
from decimal import Decimal
from django.contrib import messages
from django.contrib.auth.models import User
from auth.models import Profile
from django.shortcuts import render, redirect, get_object_or_404
import json
from django.contrib.auth.models import Group, Permission
from collections import defaultdict
from apps.generals.models import Areas
from apps.notifications.models import *
from django.utils.timezone import now
from django.db.models import Q

class UserManageView(TemplateView):
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context['log_entries'] = LogEntry.objects.all().select_related('actor')  # تحميل المستخدم مسبقًا
        context['sessions'] = Session.objects.all()
        # context['all_accounts'] = Account.objects.all()
        # context["layout_path"]
        return context

#دالة عرض الحسابات
class AccountsListView(ListView):
    model = Account
    template_name = 'accounts.html'
    context_object_name = 'all_accounts'
    paginate_by = 10  # الترقيم الصفحي

    def get_queryset(self):
        queryset = super().get_queryset().select_related('user__profile')
        
        # فلترة حسب حالة الحساب
        status = self.request.GET.get('status')
        if status:
            queryset = queryset.filter(status=status)
        
        # فلترة حسب نوع المستخدم
        user_type = self.request.GET.get('user_type')
        if user_type:
            queryset = queryset.filter(
                Q(user__profile__user_type=user_type) |
                Q(user__profile__isnull=True)
            )
        
        # بحث بالاسم أو رقم الحساب
        search_query = self.request.GET.get('search')
        if search_query:
            queryset = queryset.filter(
                Q(account_number__icontains=search_query) |
                Q(user__username__icontains=search_query) |
                Q(user__first_name__icontains=search_query) |
                Q(user__last_name__icontains=search_query)
            )
        
        return queryset
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        
        # إعداد بيانات التخطيط
        context = TemplateLayout.init(self, context)
        
        # إحصائيات الحسابات
        context['total_accounts'] = Account.objects.count()
        context['active_accounts'] = Account.objects.filter(status='active').count()
        context['inactive_accounts'] = Account.objects.filter(status='inactive').count()
        
        # تمرير قيم الفلترة للقالب
        context['current_status'] = self.request.GET.get('status', '')
        context['current_user_type'] = self.request.GET.get('user_type', '')
        context['current_search'] = self.request.GET.get('search', '')  # إضافة قيمة البحث
        
        return context
      
#دالة عرض حساب المستخدم
class AccountView(ListView):
    model = Account
    template_name = "myaccount.html"
    context_object_name = "accounts"

    def get_context_data(self, **kwargs):
        """إرجاع الحساب الخاص بالمستخدم وإضافة بيانات إضافية"""
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context["accounts"] = Account.objects.filter(user=self.request.user)  # جلب الحساب الحالي فقط
        context["layout_path"]  # تأكد من تمرير القالب الأساسي
        return context

#دالة عرض جميع العمليات على النظام 
class AuditLogView(ListView):
    model = LogEntry
    template_name = 'auditlog.html'
    context_object_name = 'log_entries'
    paginate_by = 20  # عدد العناصر في كل صفحة
    
    def get_context_data(self, **kwargs):
        context = super().get_context_data(**kwargs)
        # تأكيد إرسال المتغيرات المطلوبة للباجينيشن
        context['is_paginated'] = context.get('is_paginated', False)
        context['page_obj'] = context.get('page_obj', None)
        return context

@require_POST
def export_logs(request):
    from auditlog.models import LogEntry

    # إنشاء ملف Excel جديد
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "سجل العمليات"
    
    # كتابة العناوين
    headers = [
        'التاريخ', 'الوقت', 'المستخدم', 'اسم المستخدم',
        'النموذج', 'الإجراء', 'الحقل', 
        'القيمة القديمة', 'القيمة الجديدة'
    ]
    ws.append(headers)
    
    # جلب البيانات
    filter_text = request.POST.get('filter', '')
    queryset = LogEntry.objects.all()
    
    if filter_text:
        queryset = queryset.filter(
            Q(actor__username__icontains=filter_text) |
            Q(content_type__name__icontains=filter_text) |
            Q(changes__icontains=filter_text)
        )
    
    # ملء البيانات
    for entry in queryset:
        for field, values in entry.changes.items():
            ws.append([
                entry.timestamp.strftime('%Y-%m-%d'),
                entry.timestamp.strftime('%H:%M:%S'),
                str(entry.actor),
                entry.actor.username if entry.actor else '',
                entry.content_type.name,
                entry.get_action_display(),
                field,
                str(values[0]) if values[0] is not None else '-',
                str(values[1]) if values[1] is not None else '-'
            ])
    
    # إعداد الاستجابة بشكل صحيح
    response = HttpResponse(
        content_type='application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    )
    response['Content-Disposition'] = 'attachment; filename="سجل_العمليات.xlsx"'
    
    # حفظ الملف في الاستجابة
    buffer = BytesIO()
    wb.save(buffer)
    buffer.seek(0)
    response.write(buffer.getvalue())
    
    return response

#دالة عرض جميع الجلسات
class SessionsView(ListView):
    model = Session
    template_name = 'sessions.html'
    context_object_name = 'sessions'
    ordering = ['-last_activity']  # الترتيب من الأحدث إلى الأقدم

    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        sessions_with_parsed_ua = []
        
        for session in context['sessions']:
            session.is_valid = session.expire_date > timezone.now()
            
            if session.user_agent:
                user_agent = parse(session.user_agent)
                session.browser = f"{user_agent.browser.family} {user_agent.browser.version_string}"
                session.os = f"{user_agent.os.family} {user_agent.os.version_string}"
            else:
                session.browser = "غير معروف"
                session.os = "غير معروف"
            
            sessions_with_parsed_ua.append(session)
        
        context['sessions'] = sessions_with_parsed_ua
        return context

@require_POST
def terminate_all_sessions(request):
    current_session_key = request.session.session_key
    
    try:
        # إنهاء جميع الجلسات ما عدا جلسة المسؤول الحالية
        sessions = Session.objects.exclude(session_key=current_session_key)
        count = sessions.count()
        sessions.delete()
        return JsonResponse({'success': True, 'count': count})
    except Exception as e:
        return JsonResponse({'success': False, 'error': str(e)})
    

#دالة اضافة رصيد
def Add_Balance(request, account_id):
    account = get_object_or_404(Account, id=account_id)
    user = account.user 

    if account.status == "inactive":
        messages.error(request, "لا يمكن الإيداع في حساب غير مفعل.")
        return redirect("accounts")

    if request.method == "POST":
        amount = request.POST.get("amount")

        try:
            amount = Decimal(amount)
        except:
            messages.error(request, "يجب إدخال مبلغ صحيح.")
            return redirect("accounts")

        if amount <= 0:
            messages.error(request, "يجب إدخال مبلغ صحيح.")
            return redirect("accounts")

        with transaction.atomic():
            # تنفيذ عملية الإيداع
            account.balance += amount
            account.save()

            # إنشاء سجل المعاملة
            new_transaction = Transactions.objects.create(
                account=account,
                transaction_type="deposit",
                amount=amount,
            )

            # إنشاء محتوى الإشعار
            notification_title = f"إيداع جديد - الحساب {account.account_number}"
            notification_message = f"تم إيداع مبلغ {amount:.2f} ريال إلى حسابك رقم {account.account_number}. الرصيد الحالي: {account.balance:.2f} ريال"

            # إنشاء إشعار في جدول Notifications
            notification = Notifications.objects.create(
                notification_type='transaction',
                title=notification_title,
                message=notification_message
            )

            # ربط الإشعار بالمستخدم والمعاملة
            TransactionAlert.objects.create(
                user=user,
                notification=notification,
                transaction=new_transaction
            )

        messages.success(request, f"تم إيداع {amount:.2f} ريال بنجاح في الحساب {account.account_number}.")
        return redirect("accounts")

    return redirect("accounts")


def Withdraw_balance(request, account_id):
    account = get_object_or_404(Account, id=account_id)
    user = account.user 

    if account.status == "inactive":
        messages.error(request, "لا يمكن السحب من حساب غير مفعل.")
        return redirect("accounts")

    if request.method == "POST":
        amount = request.POST.get("amount")
        if not amount or Decimal(amount) <= 0:
            messages.error(request, "يجب إدخال مبلغ صحيح.")
            return redirect("accounts")

        if Decimal(amount) > account.balance:
            messages.error(request, "الرصيد غير كافٍ لإتمام السحب.")
            return redirect("accounts")

        with transaction.atomic():
            # تنفيذ عملية السحب
            account.balance -= Decimal(amount)
            account.save()

            # إنشاء سجل المعاملة
            new_transaction = Transactions.objects.create(
                account=account,
                transaction_type="withdraw",
                amount=Decimal(amount),
            )

            # إنشاء محتوى الإشعار
            notification_title = f"سحب جديد - الحساب {account.account_number}"
            notification_message = f"تم سحب مبلغ {Decimal(amount):.2f} ريال من حسابك رقم {account.account_number}. الرصيد الحالي: {account.balance:.2f} ريال"

            # إنشاء إشعار في جدول Notifications
            notification = Notifications.objects.create(
                notification_type='transaction',
                title=notification_title,
                message=notification_message
            )

            # ربط الإشعار بالمستخدم والمعاملة
            TransactionAlert.objects.create(
                user=user,
                notification=notification,
                transaction=new_transaction
            )

        messages.success(request, f"تم سحب {Decimal(amount):.2f} ريال بنجاح من الحساب {account.account_number}.")
        return redirect("accounts")

    return redirect("accounts")


def Add_Transaction(account, amount, transaction_type, description=None):
    with transaction.atomic():
        new_transaction = Transactions.objects.create(
            account=account,
            amount=amount,
            transaction_type=transaction_type,
            description=description,
            transaction_date=now()
        )
        
        # إنشاء إشعار لصاحب الحساب
        user = account.user
        
        if transaction_type == 'deposit':
            title = f"إيداع - الحساب {account.account_number}"
            message = f"تم إيداع مبلغ {amount:.2f} ريال إلى حسابك. الرصيد الحالي: {account.balance:.2f} ريال"
        elif transaction_type == 'withdraw':
            title = f"سحب - الحساب {account.account_number}"
            message = f"تم سحب مبلغ {amount:.2f} ريال من حسابك. الرصيد الحالي: {account.balance:.2f} ريال"
        else:
            title = f"معاملة {transaction_type} - الحساب {account.account_number}"
            message = f"تمت معاملة {transaction_type} بمبلغ {amount:.2f} ريال على الحساب"
        
        if description:
            message += f"\nالتفاصيل: {description}"
        
        notification = Notifications.objects.create(
            notification_type='transaction',
            title=title,
            message=message
        )
        
        TransactionAlert.objects.create(
            user=user,
            notification=notification,
            transaction=new_transaction
        )
    
    return new_transaction

#دالة تفعيل او تعطيل حساب
def toggle_account_status(request, account_id):
    account = get_object_or_404(Account, id=account_id)

    # التبديل بين "active" و "inactive"
    account.status = "inactive" if account.status == "active" else "active"
    account.save()

    status = "مفعل" if account.status == "active" else "معطل"
    messages.success(request, f"تم تغيير حالة الحساب إلى {status}.")

    return redirect('accounts')

#دالة اضافة مستخدم
class UserManagementView(TemplateView):
    template_name = 'user_management.html'
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context['users'] = User.objects.all()
        context['groups'] = Group.objects.all()
        context['areas'] = Areas.objects.all()
        return context
    def post(self, request):
        data = json.loads(request.body)
        username = data.get('username')
        email = data.get('email')
        phone_number = data.get('phone_number')
        user_type = data.get('user_type')
        password = data.get('password') or 'defaultpassword123'
        group_id = data.get('group_id')
        area_id = data.get('area_id')
        area = Areas.objects.filter(id=area_id).first() if area_id else None
        user, created = User.objects.get_or_create(username=username, defaults={'email': email})
        if created:
            user.set_password(password)
            user.save()
        profile, profile_created = Profile.objects.get_or_create(
            user=user,
            defaults={'phone_number': phone_number, 'user_type': user_type}
        )
        if not profile_created:
            profile.phone_number = phone_number
            profile.user_type = user_type
            profile.area = area
            profile.save()
        if group_id:
            group = Group.objects.filter(id=group_id).first()
            if group:
                user.groups.add(group)
        return JsonResponse({'success': True, 'user_id': user.id})

#دالة تعديل مستخدم 
class EditUserView(View):
    def put(self, request, pk):
        user = get_object_or_404(User, pk=pk)
        data = json.loads(request.body)
        # تحديث بيانات المستخدم
        user.username = data.get('username')
        user.email = data.get('email')

        # جلب المنطقة
        area_id = data.get('area_id')
        area = Areas.objects.filter(id=area_id).first() if area_id else None

        # تحديث بيانات الملف الشخصي
        profile = getattr(user, 'profile', None)
        if profile:
            profile.phone_number = data.get('phone_number')
            profile.user_type = data.get('user_type')
            profile.area = area
            profile.save()

        # تحديث المجموعة
        group_id = data.get('group_id')
        if group_id:
            group = Group.objects.filter(id=group_id).first()
            if group:
                user.groups.clear()
                user.groups.add(group)

        user.save()
        return JsonResponse({'success': True})

#دالة حذف مستخدم 
def delete_user(request, pk):
    if request.method == 'POST':
        user = get_object_or_404(User, pk=pk)
        user.delete()
        return JsonResponse({'success': True})
    return JsonResponse({'success': False, 'error': 'Invalid request'}, status=400)

#دالة اضافة مجموعة
class GroupManagementView(TemplateView):
    template_name = 'group_management.html'
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        context['groups'] = Group.objects.all()
        return context
    def post(self, request):
        data = json.loads(request.body)
        group_name = data.get('group_name')
        if group_name:
            group = Group.objects.create(name=group_name)
            return JsonResponse({'success': True, 'group_id': group.id})
        return JsonResponse({'success': False, 'error': 'Group name is required.'}, status=400)

# دالة التعديل
def update_group(request, pk):
    if request.method == 'POST':
        group = get_object_or_404(Group, pk=pk)
        data = json.loads(request.body)
        group_name = data.get('group_name')

        if group_name:
            group.name = group_name
            group.save()
            return JsonResponse({'success': True, 'group_id': group.id})
        return JsonResponse({'success': False, 'error': 'Group name is required.'}, status=400)

#دالة حذف مجموعة 
def delete_group(request, pk):
    if request.method == 'POST':
        group = get_object_or_404(Group, pk=pk)
        group.delete()
        return JsonResponse({'success': True})
    return JsonResponse({'success': False, 'error': 'Invalid request'}, status=400)

#دالة منح الصلاحيات 
class AssignPermissionsView(TemplateView):
    template_name = "assign_permissions.html"
    def get_context_data(self, **kwargs):
        context = TemplateLayout.init(self, super().get_context_data(**kwargs))
        pk = self.kwargs.get("pk")
        group = get_object_or_404(Group, pk=pk)
        context["group"] = group
        all_permissions = Permission.objects.all()
        group_permissions = group.permissions.all()
        context["group_permissions"] = group_permissions
        permissions_by_module = defaultdict(dict)
        for perm in all_permissions:
            module = perm.content_type.name.title()
            codename = perm.codename.lower()
            if codename.startswith("view_"):
                permissions_by_module[module]["read"] = perm
            elif codename.startswith("add_"):
                permissions_by_module[module]["create"] = perm
            elif codename.startswith("change_"):
                permissions_by_module[module]["write"] = perm
            elif codename.startswith("delete_"):
                permissions_by_module[module]["delete"] = perm
        context["permissions_by_module"] = dict(permissions_by_module)
        return context
    def post(self, request, pk):
        group = get_object_or_404(Group, pk=pk)
        data = json.loads(request.body)
        selected_permissions = data.get("permissions", [])
        group.permissions.clear()
        for perm_id in selected_permissions:
            try:
                perm = Permission.objects.get(id=perm_id)
                group.permissions.add(perm)
            except Permission.DoesNotExist:
                continue
        return JsonResponse({"success": True})