from django.urls import path
from .views import *
from django.contrib.auth.decorators import login_required


urlpatterns = [
    
    path(
        "page_2/",
        login_required(UserManageView.as_view(template_name="page_2.html")),
        name="page-2",
    ),
    path(
        "auditlog/",
        login_required(UserManageView.as_view(template_name="auditlog.html")),
        name="auditlog"
        ),
    path(
        "sessions/",
        login_required(SessionsView.as_view(template_name="sessions.html")),
        name="sessions"
        ),
    path(
        "myaccount/",
        login_required(AccountView.as_view(template_name="myaccount.html")),
        name="myaccount"
        ),
    path(
        "accounts/",
        login_required(AccountsListView.as_view(template_name="accounts.html")),
        name="accounts"
        ),

    path('accounts/deposit/<int:account_id>/', login_required(Add_Balance), name='deposit'),
    path('accounts/withdraw/<int:account_id>/', login_required(Withdraw_balance), name='withdraw'),
    path('accounts/toggle-status/<int:account_id>/', login_required(toggle_account_status), name='toggle_account_status'),

    path("users/", login_required(UserManagementView.as_view()), name="user_management"),
    path("users/edit/<int:pk>/", login_required(EditUserView.as_view()), name="edit_user"),
    path("users/delete/<int:pk>/", login_required(delete_user), name="delete_user"),

    path("groups/", login_required(GroupManagementView.as_view()), name="group_management"),
    path("groups/delete/<int:pk>/", login_required(delete_group), name="delete_group"),
    path('groups/update/<int:pk>/', login_required(update_group), name='update_group'),

    path('groups/permissions/<int:pk>/', login_required(AssignPermissionsView.as_view()), name='assign_permissions'),

    path('export-logs/', export_logs, name='export_logs'),
    path('terminate-all-sessions/', terminate_all_sessions, name='terminate_all_sessions'),
]
