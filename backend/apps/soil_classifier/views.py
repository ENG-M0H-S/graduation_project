from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from .serializers import SoilImageSerializer
from .ml_model import predict_soil_type

class SoilClassificationView(APIView):
    def post(self, request, *args, **kwargs):
        serializer = SoilImageSerializer(data=request.data)
        if serializer.is_valid():
            image_file = serializer.validated_data['image']
            result = predict_soil_type(image_file)
            return Response(result, status=status.HTTP_200_OK)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
