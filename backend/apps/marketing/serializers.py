from decimal import Decimal
from rest_framework import serializers
from apps.usermanage.models import Account
from .models import *
from django.utils import timezone


class FarmerProductsSerializer(serializers.ModelSerializer):
    category_id = serializers.IntegerField(source='crop.plant.category.id', read_only=True)
    category_name = serializers.CharField(source='crop.plant.category.name', read_only=True)
    plant_name = serializers.CharField(source='crop.plant.plant_name', read_only=True)
    
    class Meta:
        model = Product
        fields = [
            'id',
            'name',
            'image',
            'quantity',
            'unit',
            'unit_price',
            'expiration_date',
            'is_available',
            'created_at',
            'category_id',
            'category_name',
            'plant_name'
        ]
        
class DirectSaleSerializer(serializers.Serializer):
    product_id = serializers.IntegerField()
    quantity = serializers.IntegerField(min_value=1)

    def validate_product_id(self, value):
        try:
            Product.objects.get(id=value)
        except Product.DoesNotExist:
            raise serializers.ValidationError("المنتج غير موجود")
        return value

class SaleSerializer(serializers.ModelSerializer):
    product_name = serializers.CharField(source='product.name', read_only=True)
    customer_name = serializers.CharField(source='customer_name.username', read_only=True)
    
    class Meta:
        model = Sale
        fields = [
            'id',
            'product',
            'product_name',
            'quantity',
            'unit',
            'total_price',
            'sold_at',
            'customer_name'
        ]
             
class FarmerSalesSerializer(serializers.ModelSerializer):
    product_name = serializers.CharField(source='product.name', read_only=True)
    customer_name = serializers.SerializerMethodField()
    product_image = serializers.ImageField(source='product.image', read_only=True)
    category_name = serializers.CharField(source='product.crop.plant.category.name', read_only=True)
    plant_name = serializers.CharField(source='product.crop.plant.plant_name', read_only=True)
    
    class Meta:
        model = Sale
        fields = [
            'id',
            'product',
            'product_name',
            'product_image',
            'quantity',
            'unit',
            'total_price',
            'sold_at',
            'customer_name',
            'category_name',
            'plant_name'
        ]
    
    def get_customer_name(self, obj):
        if obj.customer_name:
            return obj.customer_name.get_full_name() or obj.customer_name.username
        return "غير معروف"
    
class SimpleOrderProductSerializer(serializers.ModelSerializer):
    product_name = serializers.CharField(source='product.name')
    product_image = serializers.ImageField(source='product.image')
    farmer_phone = serializers.SerializerMethodField()  # تغيير من farmer_name إلى farmer_phone
    
    class Meta:
        model = OrderProduct
        fields = [
            'id',
            'product',
            'product_name',
            'product_image',
            'quantity',
            'unit',
            'unit_price',
            'farmer_phone'
        ]
    
    def get_farmer_phone(self, obj): 
        farmer_profile = obj.product.crop.user.profile
        return farmer_profile.phone_number if hasattr(farmer_profile, 'phone_number') else 'غير متوفر'
    
class SimpleOrderSerializer(serializers.ModelSerializer):
    products = SimpleOrderProductSerializer(source='order_products', many=True)
    customer_name = serializers.SerializerMethodField()
    status_display = serializers.CharField(source='get_status_display')
    
    class Meta:
        model = Order
        fields = [
            'id',
            'order_date',
            'total_price',
            'status',
            'status_display',
            'customer_name',
            'products'
        ]
    
    def get_customer_name(self, obj):
        return obj.user.get_full_name() or obj.user.username

class OrderActionSerializer(serializers.Serializer):
    order_id = serializers.IntegerField()
  
class MarketProductSerializer(serializers.ModelSerializer):
    farmer_name = serializers.SerializerMethodField()
    farmer_area = serializers.SerializerMethodField()
    category_name = serializers.CharField(source='crop.plant.category.category_name')
    plant_name = serializers.CharField(source='crop.plant.plant_name')
    expiration_status = serializers.SerializerMethodField()
    
    class Meta:
        model = Product
        fields = [
            'id',
            'name',
            'image',
            'quantity',
            'unit',
            'unit_price',
            'expiration_date',
            'farmer_name',
            'farmer_area',
            'category_name',
            'plant_name',
            'expiration_status'
        ]
    
    def get_farmer_name(self, obj):
        return obj.crop.user.get_full_name() or obj.crop.user.username
    
    def get_farmer_area(self, obj):
        if hasattr(obj.crop.user, 'profile') and obj.crop.user.profile.area:
            return obj.crop.user.profile.area.area_name
        return "غير محدد"
    
    def get_expiration_status(self, obj):
        if obj.expiration_date < timezone.now().date():
            return "منتهي الصلاحية"
        elif (obj.expiration_date - timezone.now().date()).days <= 3:
            return "قريب الانتهاء"
        return "ساري"  

class CartItemSerializer(serializers.Serializer):
    product_id = serializers.IntegerField()
    quantity = serializers.DecimalField(max_digits=10, decimal_places=2)
    unit_price = serializers.DecimalField(max_digits=10, decimal_places=2)

class OrderConfirmSerializer(serializers.Serializer):
    cart_items = serializers.ListField(child=CartItemSerializer())

    def validate(self, data):
        cart_items = data.get('cart_items', [])
        
        if not cart_items:
            raise serializers.ValidationError("السلة فارغة")
        
        # حساب السعر الكلي
        total_price = sum(
            Decimal(item['quantity']) * Decimal(item['unit_price']) 
            for item in cart_items
        )
        
        # التحقق من رصيد المستخدم
        user = self.context['request'].user
        try:
            account = Account.objects.get(user=user)
            if account.balance < total_price:
                raise serializers.ValidationError("الرصيد غير كافٍ.")
        except Account.DoesNotExist:
            raise serializers.ValidationError("الحساب غير موجود")
        
        # التحقق من توفر الكمية للمنتجات
        for item in cart_items:
            try:
                product = Product.objects.get(id=item['product_id'])
                if product.quantity < Decimal(item['quantity']):
                    raise serializers.ValidationError(
                        f"الكمية غير متوفرة لمنتج: {product.name}"
                    )
            except Product.DoesNotExist:
                raise serializers.ValidationError(f"المنتج غير موجود: {item['product_id']}")
        
        data['total_price'] = total_price
        return data


class OrderReportSerializer(serializers.ModelSerializer):
    class Meta:
        model = OrderReport
        fields = ['id', 'order', 'report_type', 'details', 'report_date', 
                 'reported_by', 'status', 'resolved_date']
        read_only_fields = ['id', 'report_date', 'reported_by', 'status', 'resolved_date']
        
class InventorySerializer(serializers.ModelSerializer):
    plant_name = serializers.CharField(source='plant.plant_name', read_only=True)
    category_name = serializers.CharField(source='plant.category.category_name', read_only=True)
    image_url = serializers.SerializerMethodField()
    
    def get_image_url(self, obj):
        if obj.image:
            return self.context['request'].build_absolute_uri(obj.image.url)
        return None
    
    class Meta:
        model = Inventory
        fields = [
            'id',
            'plant',
            'plant_name',
            'category_name',
            'image',
            'image_url',
            'quantity',
            'unit',
            'unit_price',
            'created_at',
            'expiration_date',
            'is_active'
        ]
        
     