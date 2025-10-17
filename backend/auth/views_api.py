from django.db import IntegrityError
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status, permissions, generics
from rest_framework_simplejwt.tokens import RefreshToken
from django.utils import timezone
from django.contrib.auth import authenticate
from apps.generals.models import Governates
from .serializers import *
from .services import *
from .authentication import CustomAuthentication
from drf_spectacular.utils import extend_schema
from rest_framework_simplejwt.views import TokenObtainPairView
from .serializers import CustomTokenObtainPairSerializer

class CustomTokenObtainPairView(TokenObtainPairView):
    serializer_class = CustomTokenObtainPairSerializer
    
@extend_schema(
    tags=['Authentication'],
    request=UserCreateSerializer,
    responses={
        201: {"description": "تم إنشاء الحساب بنجاح"},
        400: {"description": "بيانات غير صالحة"},
        500: {"description": "خطأ في الخادم الداخلي"}
    }
)
class UserRegistrationAPI(APIView):
    permission_classes = []
    
    def post(self, request):
        serializer = UserCreateSerializer(data=request.data)
        if serializer.is_valid():
            try:
                user = create_user_with_profile(serializer.validated_data)
                
                # إرسال كود التفعيل
                if send_otp(user.email):
                    return Response(
                        {
                            "message": "تم إنشاء الحساب بنجاح",
                            "email": user.email,
                            "next_step": "verify_otp",
                            "user_type": user.profile.user_type,
                            "group": user.groups.first().name if user.groups.exists() else None
                        },
                        status=status.HTTP_201_CREATED
                    )
                else:
                    user.delete()
                    return Response(
                        {"error": "فشل في إرسال كود التفعيل"},
                        status=status.HTTP_500_INTERNAL_SERVER_ERROR
                    )
                    
            except IntegrityError as e:
                return Response(
                    {"error": "حدث خطأ في قاعدة البيانات أثناء إنشاء الحساب"},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
            except Exception as e:
                return Response(
                    {"error": "حدث خطأ غير متوقع أثناء إنشاء الحساب"},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
                
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
@extend_schema(tags=['Authentication'])
class OTPSendAPI(APIView):
    serializer_class = OTPSendSerializer
    permission_classes = []
    
    def post(self, request):
        serializer = self.serializer_class(data=request.data)
        if serializer.is_valid():
            if send_otp(serializer.validated_data['email']):
                return Response({"message": "OTP sent successfully."}, 
                              status=status.HTTP_200_OK)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

@extend_schema(tags=['Authentication'])
class OTPVerifyAPI(APIView):
    serializer_class = OTPVerifySerializer
    permission_classes = []
    
    def post(self, request):
        serializer = self.serializer_class(data=request.data)
        if serializer.is_valid():
            email = serializer.validated_data['email']
            otp = serializer.validated_data['otp']
            
            if verify_otp(email, otp):
                try:
                    user = User.objects.get(email=email)
                    profile = user.profile  # الحصول على البروفايل المرتبط
                    
                    # تحديث حالة المستخدم
                    profile.is_verified = True
                    profile.save()
                    
                    # تحديث آخر وقت تسجيل دخول
                    user.last_login = timezone.now()
                    user.save()
                    
                    return Response({
                        "message": "تم التحقق من الحساب بنجاح",
                        "verified": True
                    }, status=status.HTTP_200_OK)
                    
                except User.DoesNotExist:
                    return Response({"message": "المستخدم غير موجود"}, status=status.HTTP_404_NOT_FOUND)
                except Profile.DoesNotExist:
                    return Response({"message": "الملف الشخصي غير موجود"}, status=status.HTTP_404_NOT_FOUND)
                    
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
       
@extend_schema(tags=['Authentication'])
class UserProfileAPI(APIView):
    serializer_class = UserOutputSerializer
    
    def get(self, request):
        serializer = self.serializer_class(request.user)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
class AreaListAPI(APIView):
    authentication_classes = []  # إزالة متطلبات المصادقة لهذه الواجهة
    permission_classes = []     # السماح للجميع بالوصول
    
    def get(self, request):
        # جلب جميع المحافظات مع المناطق التابعة لكل محافظة
        governates = Governates.objects.prefetch_related('areas_set').all()
        
        result = []
        for gov in governates:
            areas = gov.areas_set.all().values('id', 'area_name')
            result.append({
                'governate_id': gov.id,
                'governate_name': gov.gv_name,
                'areas': list(areas)
            })
        
        return Response(result, status=status.HTTP_200_OK)
    
class ProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = ProfileSerializer
    permission_classes = [permissions.IsAuthenticated]
    
    def get_object(self):
        return get_object_or_404(Profile, user=self.request.user)
    
    def delete(self, request, *args, **kwargs):
        profile = self.get_object()
        if profile.image:
            profile.image.delete()  # حذف الملف من التخزين
            profile.image = None
            profile.save()
            return Response(status=status.HTTP_204_NO_CONTENT)
        return Response(
            {"detail": "لا يوجد صورة لحذفها"},
            status=status.HTTP_400_BAD_REQUEST
        )
        
