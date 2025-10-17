from django.utils import timezone
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from django.contrib.auth.models import User
from apps.generals.weather_utils import get_weather_for_governate
from auth.models import Profile
from .models import *


class WeatherAPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        try:
            # جلب بيانات المستخدم
            profile = request.user.profile
            
            # التحقق من وجود منطقة للمستخدم
            if not profile.area:
                return Response(
                    {"error": "لم يتم تعيين منطقة لهذا المستخدم"},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # جلب بيانات الطقس لمنطقة المستخدم
            user_governate = profile.area.governates.gv_name
            weather = get_weather_for_governate(user_governate)
            
            if "error" in weather:
                return Response(
                    {"error": f"تعذر جلب بيانات الطقس لـ {user_governate}"},
                    status=status.HTTP_503_SERVICE_UNAVAILABLE
                )
            
            # إعداد بيانات الاستجابة
            response_data = {
                "user": {
                    "username": request.user.username,
                    "area": profile.area.area_name,
                    "governate": user_governate
                },
                "weather": {
                    "temperature_c": weather.get("temperature_c"),
                    "condition": weather.get("condition"),
                    "icon": weather.get("icon"),
                    "humidity": weather.get("humidity"),
                    "wind_kph": weather.get("wind_kph"),
                    "localtime": weather.get("localtime"),
                    "last_updated": timezone.now().strftime("%Y-%m-%d %H:%M:%S")
                }
            }
            
            return Response(response_data, status=status.HTTP_200_OK)
            
        except Profile.DoesNotExist:
            return Response(
                {"error": "الملف الشخصي للمستخدم غير موجود"},
                status=status.HTTP_404_NOT_FOUND
            )
        except Exception as e:
            return Response(
                {"error": str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

class AllGovernatesWeatherAPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        try:
            governates = Governates.objects.all()
            data = []
            
            for gov in governates:
                weather = get_weather_for_governate(gov.gv_name)
                
                if "error" in weather:
                    weather_info = {"error": f"تعذر جلب بيانات الطقس لـ {gov.gv_name}"}
                else:
                    weather_info = {
                        "temperature_c": weather.get("temperature_c"),
                        "condition": weather.get("condition"),
                        "icon": weather.get("icon"),
                        "humidity": weather.get("humidity"),
                        "wind_kph": weather.get("wind_kph"),
                        "localtime": weather.get("localtime")
                    }
                
                data.append({
                    "governate": gov.gv_name,
                    "weather": weather_info
                })
            
            return Response(data, status=status.HTTP_200_OK)
            
        except Exception as e:
            return Response(
                {"error": str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
            