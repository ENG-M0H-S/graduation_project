import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/core/data/mock_data.dart';

import '../../../services/api_service.dart';
import 'farmer_dashboard_controller.dart';

class HarvestController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  var harvestedCrops = <Map<String, dynamic>>[].obs;
  var failedCrops = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;




  @override
  void onInit() {
    fetchHarvestData();
    super.onInit();
  }


  Future<void> fetchHarvestData() async {
    try {
      isLoading.value = true;
      final response = await Get.find<ApiService>().get('plantation/crops/');
      final List<dynamic> cropsData = response.data;

      // تحويل البيانات وتصفيتها بشكل صحيح
      final List<Map<String, dynamic>> allCrops = cropsData.cast<Map<String, dynamic>>();

      harvestedCrops.assignAll(
          allCrops.where((crop) => crop['status']?.toString() == 'harvested')
      );

      failedCrops.assignAll(
          allCrops.where((crop) => crop['status']?.toString() == 'failed')
      );

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات المحاصيل');
      print('Error fetching harvest data: $e');
    } finally {
      isLoading.value = false;
    }
  }


  void showCropDetails(Map<String, dynamic> crop) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 5,
                  margin: EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Text(
                crop['crop_name'] ?? 'بدون اسم',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              _buildDetailRow('نوع النبات', crop['plant']['plant_name']),
              _buildDetailRow('تاريخ الزراعة', crop['planting_date']),
              _buildDetailRow('حالة المحصول', _getStatusText(crop['status'])),
              if (crop['harvest_date'] != null)
                _buildDetailRow('تاريخ الحصاد', crop['harvest_date']),
              SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  child: Text('إغلاق'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(value),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'harvested': return 'محصود';
      case 'failed': return 'تالف';
      default: return 'غير معروف';
    }
  }









  // المزرعة المختارة للحصاد
  final Rx<Map<String, dynamic>> selectedFarm = Rx<Map<String, dynamic>>({});



  // المزارع المتاحة للحصاد
  final RxList<Map<String, dynamic>> availableFarms = <Map<String, dynamic>>[].obs;


  // قائمة المنتجات التي تم إنشاؤها

  // قائمة مستويات الجودة
  final List<String> qualityLevels = ['ممتاز', 'جيد', 'متوسط', 'منخفض'];




  // تحميل المزارع المتاحة للحصاد
  void loadAvailableFarms() {
    availableFarms.assignAll([
      {
        "id": "1",
        "name": "مزرعة النخيل",
        "type": "تمور",
        "date": "15/03/2023",
        "status": "مثمرة",
        "progress": 0.85,
        "readyForHarvest": true,
      },
      {
        "id": "2",
        "name": "حقل القمح",
        "type": "قمح",
        "date": "01/02/2023",
        "status": "في النمو",
        "progress": 0.70,
        "readyForHarvest": true,
      },
      {
        "id": "3",
        "name": "حديقة الخضروات",
        "type": "خضروات",
        "date": "10/04/2023",
        "status": "مبكرة",
        "progress": 0.40,
        "readyForHarvest": false,
      },
    ]);
  }





  // تحويل نوع المنتج من النص
  ProductType getProductTypeFromText(String typeText) {
    switch (typeText) {
      case 'تمور':
        return ProductType.dates;
      case 'قمح':
        return ProductType.wheat;
      case 'خضروات':
        return ProductType.vegetables;
      case 'فواكه':
        return ProductType.fruits;
      case 'أعلاف':
        return ProductType.fodder;
      case 'زيتون':
        return ProductType.olives;
      default:
        return ProductType.other;
    }
  }
  
  // حصاد المزرعة وإنشاء منتج جديد

  

  

  
  // الحصول على لون حالة المزرعة
  Color getFarmStatusColor(String status) {
    switch (status) {
      case 'مثمرة':
        return Colors.green;
      case 'في النمو':
        return Colors.blue;
      case 'مبكرة':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
  
  // الحصول على أيقونة نوع المنتج
  IconData getProductTypeIcon(ProductType type) {
    switch (type) {
      case ProductType.dates:
        return Icons.spa;
      case ProductType.wheat:
        return Icons.grass;
      case ProductType.vegetables:
        return Icons.eco;
      case ProductType.fruits:
        return Icons.apple;
      case ProductType.fodder:
        return Icons.local_florist;
      case ProductType.olives:
        return Icons.nature;
      case ProductType.other:
        return Icons.more_horiz;
      default:
        return Icons.help_outline;
    }
  }
  
  // الحصول على لون نوع المنتج
  Color getProductTypeColor(ProductType type) {
    switch (type) {
      case ProductType.dates:
        return Colors.brown;
      case ProductType.wheat:
        return Colors.amber;
      case ProductType.vegetables:
        return Colors.green;
      case ProductType.fruits:
        return Colors.red;
      case ProductType.fodder:
        return Colors.lightGreen;
      case ProductType.olives:
        return Colors.green[800]!;
      case ProductType.other:
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}



// Future<bool> harvestFarmAndCreateProduct() async {
//   if (selectedFarm.value.isEmpty) {
//     _showError('يرجى اختيار مزرعة للحصاد');
//     return false;
//   }
//
//   if (productName.value.isEmpty) {
//     _showError('يرجى إدخال اسم المنتج');
//     return false;
//   }
//
//   try {
//     final quantity = double.parse(quantityController.text);
//     if (quantity <= 0) {
//       _showError('يجب أن تكون الكمية أكبر من صفر');
//       return false;
//     }
//
//     // إنشاء منتج جديد
//     final newProduct = Product(
//       id: DateTime.now().millisecondsSinceEpoch.toString(),
//       name: productName.value,
//       farmId: selectedFarm.value['id'],
//       farmName: selectedFarm.value['name'],
//       type: getProductTypeFromText(selectedFarm.value['type']),
//       productionDate: DateTime.now(),
//       expiryDate: DateTime.now().add(const Duration(days: 180)), // افتراضياً 6 أشهر
//       quantity: quantity,
//       unit: selectedUnit.value,
//       price: price.value,
//       status: ProductStatus.available,
//       farmerName: 'أحمد الزراعي', // افتراضياً اسم المزارع الحالي
//       region: 'تعز', // افتراضياً منطقة المزارع الحالي
//     );
//
//     // تسجيل عملية الحصاد
//     final newRecord = HarvestRecord(
//       id: DateTime.now().millisecondsSinceEpoch.toString(),
//       farmId: selectedFarm.value['id'],
//       farmName: selectedFarm.value['name'],
//       productType: getProductTypeFromText(selectedFarm.value['type']),
//       harvestDate: DateTime.now(),
//       quantity: quantity,
//       unit: selectedUnit.value,
//       quality: selectedQualityLevel.value,
//       notes: notesController.text,
//       createdProductId: newProduct.id,
//     );
//
//     // إضافة السجل والمنتج
//     harvestRecords.insert(0, newRecord);
//     createdProducts.insert(0, newProduct);
//
//     // في التطبيق الحقيقي، سيتم إرسال البيانات إلى الخادم
//
//     // إعادة تعيين الحقول
//     _resetForm();
//
//     _showSuccess('تم تسجيل الحصاد وإنشاء المنتج بنجاح');
//     return true;
//   } catch (e) {
//     _showError('يرجى التأكد من صحة البيانات المدخلة');
//     return false;
//   }
// }

// عرض رسالة نجاح
void _showSuccess(String message) {
  Get.snackbar(
    'نجاح',
    message,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: Colors.green[100],
    colorText: Colors.green[800],
  );
}

// عرض رسالة خطأ
void _showError(String message) {
  Get.snackbar(
    'خطأ',
    message,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: Colors.red[100],
    colorText: Colors.red[800],
  );
}