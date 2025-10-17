from rest_framework import serializers


class SoilImageSerializer(serializers.Serializer):
    image = serializers.ImageField()



# class SoilImageSerializer(serializers.ModelSerializer):
#     class Meta:
#         model = SoilImage
#         fields = ['id', 'image', 'predicted_class', 'confidence', 'description', 'created_at']
#         read_only_fields = ['predicted_class', 'confidence', 'description', 'created_at']