import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import '../../../core/models/Plant_Model.dart';
import '../../../services/api_service.dart';
import 'harvest_controller.dart';
import 'notification_controller.dart';

class FarmerDashboardController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final String baseUrl = 'http://192.168.1.105:9999';
  final harvestController = Get.put(HarvestController());
  final NotificationController Ncontroller = Get.put(NotificationController());

  // --- User Data ---
  final RxString userName = "".obs;
  final RxString userImage = "".obs;
  final RxString accountNumber = "".obs;
  final RxString balance = "0.00".obs;
  final RxBool balanceVisible = false.obs;

  // --- Wallet Data ---
  final RxDouble totalDeposit = 0.0.obs;
  final RxDouble totalWithdraw = 0.0.obs;
  final RxDouble currentBalance = 0.0.obs;


  final RxBool showAllTransactions = false.obs;



  // --- Transactions ---
  final RxList<Map<String, dynamic>> transactions = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingTransactions = false.obs;

  // --- Crops ---
  var isLoadingCrops = false.obs;
  var failedCrops = <Map<String, dynamic>>[].obs;
  var harvestedCrops = <Map<String, dynamic>>[].obs;
  var growingCrops = <Map<String, dynamic>>[].obs;

  // -- farms --
  var totalFarms = 0.obs;
  var growingFarms = 0.obs;
  var harvestedFarms = 0.obs;
  var failedFarms = 0.obs;

  // متغيرات لحفظ بيانات الحصاد
  final quantityController = TextEditingController();
  final priceController = TextEditingController();
  String selectedUnit = 'kg'; // الوحدة الافتراضية
  var selectedIndex = 0.obs;

// قائمة الوحدات المتاحة
  final List<String> units = ['kg', 'box', 'bundle', 'cup', 'bag'];

  final TextEditingController farmNameController = TextEditingController();
  RxList<PlantModel> availablePlants = <PlantModel>[].obs;
  RxString selectedPlantId = ''.obs; // لتخزين ID النبات المختار
  RxBool isAddingCrop = false.obs;


  // متغيرات لتحميل البيانات
  var farmerId = 0.obs;
  var farmerName = ''.obs;
  var productsCount = 0.obs;
  var availableProductsCount = 0.obs;

  // تصنيف المنتجات حسب الفئة
  var allProducts = <Map<String, dynamic>>[].obs;
  var fruits = <Map<String, dynamic>>[].obs;
  var vegetables = <Map<String, dynamic>>[].obs;
  var grains = <Map<String, dynamic>>[].obs;
  var herbs = <Map<String, dynamic>>[].obs;

  // خيارات الفلترة
  final filterOptions = ['الكل', 'فواكه', 'خضار', 'حبوب', 'أعشاب'].obs;
  final filterType = 'الكل'.obs;


  // خيارات الوحدات مع الترجمة
  final Map<String, String> unitTranslations = {
    'kg': 'كيلو',
    'box': 'سلة',
    'bundle': 'ربطة',
    'cup': 'قدح',
    'bag': 'كيس',
  };

// دالة تحويل الوحدة
  String translateUnit(String unit) {
    return unitTranslations[unit.toLowerCase()] ?? unit;
  }

  List<Map<String, dynamic>> get availableProducts {
    return allProducts.where((product) {
      final bool isAvailable = product['is_available'] == true;
      final expiryDate = product['expiration_date'] != null
          ? DateTime.tryParse(product['expiration_date'])
          : null;
      final bool isNotExpired = expiryDate == null || expiryDate.isAfter(DateTime.now());
      return isAvailable && isNotExpired;
    }).toList();
  }

  List<Map<String, dynamic>> getFilteredProducts() {
    final productsToFilter = availableProducts; // نستخدم المنتجات المتاحة فقط

    switch (filterType.value) {
      case 'فواكه':
        return productsToFilter.where((p) => p['category_id'] == 1).toList();
      case 'خضار':
        return productsToFilter.where((p) => p['category_id'] == 2).toList();
      case 'حبوب':
        return productsToFilter.where((p) => p['category_id'] == 3).toList();
      case 'أعشاب':
        return productsToFilter.where((p) => p['category_id'] == 4).toList();
      default:
        return productsToFilter;
    }
  }

  final RxBool isSelling = false.obs;
  final TextEditingController QuantityController = TextEditingController();
  final RxString saleMessage = ''.obs;
  final RxMap<String, dynamic> lastSale = <String, dynamic>{}.obs;

  RxList<Map<String, dynamic>> farmerSales = <Map<String, dynamic>>[].obs;
  RxBool isLoadingSales = false.obs;
  RxString errorMessage = ''.obs;

  RxString selectedTimeFilter = 'الكل'.obs;
  RxList<String> timeFilters = ['الكل', 'أمس', 'أسبوع', 'شهر', 'سنة'].obs;

  final RxString email = ''.obs;
  final RxString phoneNumber = ''.obs;
  final RxString userType = ''.obs;
  final RxString area = ''.obs;

  // دالة الفلترة
  void applyTimeFilter(String filter) {
    selectedTimeFilter.value = filter;
    fetchFilteredSales();
  }
  @override
  void onInit() {
    super.onInit();
    fetchAccountData();
    fetchTransactions();
    fetchCropsData();
    calculateFarmsStatistics();
    fetchFarmerProducts();
    fetchFilteredSales();
    fetchProfileData();
    Ncontroller.loadNotifications();
  }

  final RxBool isLoading = false.obs;

  void changeTab(int index) {
    selectedIndex.value = index;
  }

  void navigateToTab(int index) {
    selectedIndex.value = index;
  }

  Future<void> directSellProduct(int productId, String productName, String unit) async {
    try {
      isSelling.value = true;

      // البحث عن المنتج للحصول على الكمية المتوفرة
      final productIndex = allProducts.indexWhere((p) => p['id'] == productId);
      if (productIndex == -1) {
        throw Exception('المنتج غير موجود');
      }

      final availableQuantity = double.tryParse(allProducts[productIndex]['quantity'].toString()) ?? 0;
      final requestedQuantity = double.tryParse(QuantityController.text) ?? 0;

      if (requestedQuantity > availableQuantity) {
        throw Exception('الكمية المحددة ($requestedQuantity) أكبر من الكمية المتوفرة ($availableQuantity)');
      }

      final response = await _apiService.post('direct_sell/', {
        'product_id': productId,
        'quantity': QuantityController.text,
      });

      final data = response.data as Map<String, dynamic>;

      if (data['status'] == 'success') {
        lastSale.value = data['sale'];
        saleMessage.value = data['message'];

        // تحديث كمية المنتج المتبقية
        if (productIndex != -1) {
          allProducts[productIndex]['quantity'] = data['remaining_quantity'];
          allProducts.refresh();
        }

        Get.back(); // إغلاق الدايلوج
        Get.snackbar('نجاح', data['message'],
            duration: const Duration(seconds: 3),
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في عملية البيع: ${e.toString()}',
          duration: const Duration(seconds: 3),
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSelling.value = false;
      QuantityController.clear();
    }
  }
  // دالة جلب البيانات من API مع الترتيب
  Future<List<Map<String, dynamic>>> _fetchSalesFromAPI() async {
    try {
      final response = await _apiService.get('farmer/sales/');
      final data = response.data as Map<String, dynamic>;

      if (data.containsKey('sales')) {
        return (data['sales'] as List).cast<Map<String, dynamic>>();
      }
      throw Exception('لا توجد بيانات مبيعات');
    } catch (e) {
      errorMessage.value = 'خطأ في الاتصال: ${e.toString()}';
      return [];
    }
  }

  // دالة فلترة وترتيب المبيعات
  Future<void> fetchFilteredSales() async {
    try {
      isLoadingSales.value = true;
      errorMessage.value = '';

      final sales = await _fetchSalesFromAPI();
      if (sales.isEmpty) return;

      // تطبيق الفلترة الزمنية
      final filteredSales = _applyTimeFilter(sales);

      // الترتيب حسب التاريخ
      _sortSalesByDate(filteredSales);

      farmerSales.assignAll(filteredSales);
    } catch (e) {
      errorMessage.value = 'فشل في التحميل: ${e.toString()}';
    } finally {
      isLoadingSales.value = false;
    }
  }

  // تطبيق الفلترة الزمنية
  List<Map<String, dynamic>> _applyTimeFilter(List<Map<String, dynamic>> sales) {
    final now = DateTime.now();
    DateTime startDate;

    switch (selectedTimeFilter.value) {
      case 'أمس':
        startDate = now.subtract(Duration(days: 1));
        break;
      case 'أسبوع':
        startDate = now.subtract(Duration(days: 7));
        break;
      case 'شهر':
        startDate = now.subtract(Duration(days: 30));
        break;
      case 'سنة':
        startDate = now.subtract(Duration(days: 365));
        break;
      case 'الكل':
      default:
        return sales;
    }

    return sales.where((sale) {
      final saleDate = DateTime.parse(sale['sold_at']);
      return saleDate.isAfter(startDate);
    }).toList();
  }

  // دالة الترتيب حسب التاريخ (من الأحدث للأقدم)
  void _sortSalesByDate(List<Map<String, dynamic>> sales) {
    sales.sort((a, b) => DateTime.parse(b['sold_at']).compareTo(DateTime.parse(a['sold_at'])));
  }

  // الإحصائيات
  int get totalSalesCount => farmerSales.length;

  double get totalSalesValue => farmerSales.fold(0, (sum, sale) {
    return sum + (double.tryParse(sale['total_price'].toString()) ?? 0);
  });

  int get uniqueCustomersCount {
    return farmerSales.map((sale) => sale['customer_name']).toSet().length;
  }




  Future<void> fetchFarmerProducts() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('farmer/products/');
      final data = response.data as Map<String, dynamic>;

      farmerId.value = data['farmer_id'] ?? 0;
      farmerName.value = data['farmer_name'] ?? '';

      final List<dynamic> products = data['products'] is List ? data['products'] : [];

      // تصفية أولية للمنتجات الصالحة
      final List<Map<String, dynamic>> validProducts = [];
      final List<Map<String, dynamic>> fruitsList = [];
      final List<Map<String, dynamic>> vegetablesList = [];
      final List<Map<String, dynamic>> grainsList = [];
      final List<Map<String, dynamic>> herbsList = [];

      for (var product in products) {
        if (product is Map<String, dynamic>) {
          // معالجة بيانات المنتج
          product['image'] = product['image'] != null ? _formatImageUrl(product['image']) : null;

          // تحويل الوحدة إلى العربية
          if (product['unit'] != null) {
            product['unit'] = translateUnit(product['unit']);
          }

          // إضافة المنتج للقائمة العامة
          validProducts.add(product);

          // التصنيف حسب الفئة
          switch (product['category_id']) {
            case 1: fruitsList.add(product); break;
            case 2: vegetablesList.add(product); break;
            case 3: grainsList.add(product); break;
            case 4: herbsList.add(product); break;
          }
        }
      }

      // تحديث الإحصائيات
      productsCount.value = validProducts.length;
      availableProductsCount.value = availableProducts.length;

      // تعيين القوائم
      allProducts.assignAll(validProducts);
      fruits.assignAll(fruitsList);
      vegetables.assignAll(vegetablesList);
      grains.assignAll(grainsList);
      herbs.assignAll(herbsList);

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات المنتجات');
      print('Error fetching farmer products: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchAccountData() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('myaccount/'); // استخدم apiService بدلاً من dio مباشرة
      final data = response.data as Map<String, dynamic>;

      userName.value = data['user_name'] ?? "";
      accountNumber.value = data['account_number'] ?? "";
      balance.value = data['balance'] ?? "0.00";


      // معالجة مسار الصورة بشكل صحيح
      if (data['image'] != null && data['image'].toString().isNotEmpty) {
        userImage.value = _formatImageUrl(data['image'].toString());
      } else {
        userImage.value = '';
      }


    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات الحساب');
      print('Error fetching account data: $e');
    } finally {
      isLoading.value = false;
    }

  }

  Future<void> fetchTransactions() async {
    try {
      isLoadingTransactions.value = true;
      final response = await _apiService.get('transactions/');

      // تحقق من أن البيانات موجودة وتحتوي على الهيكل المتوقع
      if (response.data == null || response.data is! Map<String, dynamic>) {
        throw Exception('استجابة غير صالحة من الخادم');
      }

      final data = response.data as Map<String, dynamic>;

      // تحديث بيانات الملخص بقيم افتراضية إذا كانت غير موجودة
      totalDeposit.value = (data['summary']?['total_deposit'] as num?)?.toDouble() ?? 0.0;
      totalWithdraw.value = (data['summary']?['total_withdraw'] as num?)?.toDouble() ?? 0.0;
      currentBalance.value = (data['summary']?['current_balance'] as num?)?.toDouble() ?? 0.0;

      // تحديث قائمة المعاملات
      transactions.clear();
      if (data['transactions'] is List) {
        for (var transaction in data['transactions']) {
          if (transaction is Map<String, dynamic>) {
            transactions.add({
              'id': transaction['id'],
              'date': _formatDate(transaction['transaction_date']),
              'amount': transaction['amount'],
              'type': transaction['transaction_type'] == 'deposit' ? 'إيداع' : 'سحب',
              'description': transaction['description'] ?? '',
            });
          }
        }
      }

      // (اختياري) إظهار رسالة إذا لم يكن هناك معاملات
      if (transactions.isEmpty) {
        Get.snackbar(
          'معلومات',
          'لا توجد معاملات لعرضها',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.blue[100],
          colorText: Colors.blue[800],
          duration: Duration(seconds: 2),
        );
      }

    } on dio.DioException catch (e) {
      // معالجة أخطاء الاتصال بشكل خاص
      Get.snackbar(
        'خطأ في الاتصال',
        'تعذر الاتصال بالخادم: ${e.message ?? 'سبب غير معروف'}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
    } catch (e) {
      // معالجة الأخطاء العامة
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء جلب البيانات: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
    } finally {
      isLoadingTransactions.value = false;
    }
  }

  Future<void> fetchCropsData() async {
    try {
      isLoadingCrops.value = true;
      final response = await _apiService.get('plantation/crops/');
      final List<dynamic> cropsData = response.data;

      final List<Map<String, dynamic>> processedCrops = cropsData
          .where((crop) => crop is Map<String, dynamic> && crop['status'] == 'growing')
          .map<Map<String, dynamic>>((crop) {
        final Map<String, dynamic> processedCrop = Map<String, dynamic>.from(crop);

        // معالجة الصورة
        if (processedCrop['plant'] != null && processedCrop['plant']['image'] != null) {
          processedCrop['plant']['image'] = _formatImageUrl(processedCrop['plant']['image']);
        }

        // حساب الأيام المتبقية
        processedCrop['days_until_water'] = _calculateDaysRemaining(crop['next_watering_date']);
        processedCrop['days_until_fertilize'] = _calculateDaysRemaining(crop['next_fertilization_date']);
        processedCrop['days_until_harvest'] = _calculateDaysRemaining(crop['harvest_date']);

        return processedCrop;
      }).toList();

      // ترتيب المحاصيل حسب تاريخ الزراعة (الأقدم أولاً)
      processedCrops.sort((a, b) {
        final dateA = DateTime.parse(a['planting_date']);
        final dateB = DateTime.parse(b['planting_date']);
        return dateA.compareTo(dateB);
      });

      growingCrops.assignAll(processedCrops);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات المحاصيل الزراعية');
      print('Error fetching crops data: $e');
    } finally {
      isLoadingCrops.value = false;
    }
  }

  Future<void> fetchProfileData() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('profile/');
      final data = response.data as Map<String, dynamic>;

      // تعبئة البيانات في المتغيرات القابلة للملاحظة
      userName.value = data['username'] ?? "";
      email.value = data['email'] ?? "";
      phoneNumber.value = data['phone_number']?.toString() ?? "";
      userType.value = data['user_type'] ?? "";
      area.value = data['area'] ?? "";

      // معالجة رقم الحساب (للتجار فقط)
      if (userType.value == 'farmer') {
        accountNumber.value = data['account_number'] ?? "";
      } else {
        accountNumber.value = "";
      }

      // معالجة مسار الصورة بشكل صحيح
      if (data['image'] != null && data['image'].toString().isNotEmpty) {
        userImage.value = _formatImageUrl(data['image'].toString());
      } else {
        userImage.value = '';
      }

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات البروفايل');
      print('Error fetching profile data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لتحديث البيانات العامة
  Future<void> updateProfileData({
    String? username,
    String? phoneNumber,
  }) async {
    try {
      isLoading.value = true;

      final Map<String, dynamic> data = {};

      // إنشاء كائن user المتداخل إذا كان هناك أي تحديث لبيانات المستخدم
      if (username != null) {
        data['user'] = {};
        if (username != null) data['user']['username'] = username;

      }

      // إضافة الحقول الأخرى
      if (phoneNumber != null) data['phone_number'] = phoneNumber;

      final response = await _apiService.patch('my_profile/', data: data);

      // تحديث البيانات المحلية
      if (username != null) userName.value = username;
      if (phoneNumber != null) this.phoneNumber.value = phoneNumber;

      Get.snackbar('نجاح', 'تم تحديث البيانات بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث البيانات: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error updating profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لتحديث الصورة
  Future<void> updateProfileImage() async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;

      isLoading.value = true;

      final bytes = await pickedFile.readAsBytes();
      final imageFile = dio.MultipartFile.fromBytes(
        bytes,
        filename: 'profile_image.jpg',
        contentType: MediaType('image', 'jpeg'), // أضف نوع المحتوى
      );

      final response = await _apiService.patch(
        'my_profile/',
        data: {},
        files: {'image': imageFile},
      );

      // تحديث الصورة المحلية
      userImage.value = _formatImageUrl(response.data['image']);

      Get.snackbar('نجاح', 'تم تحديث الصورة بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث الصورة: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error updating profile image: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لحذف الصورة
  Future<void> deleteProfileImage() async {
    try {
      isLoading.value = true;

      await _apiService.delete('my_profile/');

      // تحديث الصورة المحلية
      userImage.value = '';

      Get.snackbar('نجاح', 'تم حذف الصورة بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في حذف الصورة',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error deleting profile image: $e');
    } finally {
      isLoading.value = false;
    }
  }

  int _calculateDaysRemaining(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      return date.difference(now).inDays;
    } catch (e) {
      return 0;
    }
  }

  String _formatImageUrl(String imagePath) {
    if (imagePath.startsWith('http')) {
      return imagePath;
    }

    // إزالة أي شرطة مائلة زائدة في البداية
    final cleanedPath = imagePath.startsWith('/')
        ? imagePath.substring(1)
        : imagePath;

    final fullUrl = '$baseUrl/$cleanedPath';
    print('Formatted Image URL: $fullUrl'); // أضف هذا السطر للتصحيح
    return fullUrl;
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  void toggleBalanceVisibility() {
    balanceVisible.toggle();
  }

  void toggleShowAllTransactions() {
    showAllTransactions.toggle();
  }

  Future<void> calculateFarmsStatistics() async {
    try {
      final response = await _apiService.get('plantation/crops/');
      final List<dynamic> cropsData = response.data;

      totalFarms.value = cropsData.length;
      growingFarms.value = cropsData.where((c) => c['status'] == 'growing').length;
      harvestedFarms.value = cropsData.where((c) => c['status'] == 'harvested').length;
      failedFarms.value = cropsData.where((c) => c['status'] == 'failed').length;

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في حساب إحصائيات المزارع');
      print('Error calculating farms statistics: $e');
    }
  }

  void showGrowingCropDetails(Map<String, dynamic> crop) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailHeader(crop),
              const SizedBox(height: 20),
              _buildWateringCard(crop),
              const SizedBox(height: 10),
              _buildFertilizingCard(crop),
              const SizedBox(height: 10),
              _buildHarvestCard(crop),
              const SizedBox(height: 20),
              _buildDangerButton(crop),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      enableDrag: true,
    );
  }

  Widget _buildDetailHeader(Map<String, dynamic> crop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 60,
            height: 5,
            margin: EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10)),
          ),
        ),
        Text(
            crop['crop_name'] ?? 'بدون اسم',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        SizedBox(height: 5),
        Text(
            'نوع النبات: ${crop['plant']['plant_name'] ?? 'غير معروف'}',
            style: TextStyle(fontSize: 16, color: Colors.grey[600])),
        SizedBox(height: 5),
        Text(
            'تاريخ الزراعة: ${_formatDate(crop['planting_date'])}',
            style: TextStyle(fontSize: 16)),
        SizedBox(height: 10),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20)),
          child: Text(
              'حالة المحصول: ينمو',
              style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildWateringCard(Map<String, dynamic> crop) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('الري القادم', style: TextStyle(fontWeight: FontWeight.bold)),
                Icon(Icons.water_drop, color: Colors.blue),
              ],
            ),
            SizedBox(height: 10),
            Text('موعد الري: ${_formatDate(crop['next_watering_date'])}'),
            SizedBox(height: 5),
            Text('الأيام المتبقية: ${crop['days_until_water']} يوم'),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(Icons.water),
                label: Text('تم الري'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[50],
                  foregroundColor: Colors.blue,
                ),
                onPressed: () => _waterCrop(crop['id']),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFertilizingCard(Map<String, dynamic> crop) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('التسميد القادم', style: TextStyle(fontWeight: FontWeight.bold)),
                Icon(Icons.grass, color: Colors.green),
              ],
            ),
            SizedBox(height: 10),
            Text('موعد التسميد: ${_formatDate(crop['next_fertilization_date'])}'),
            SizedBox(height: 5),
            Text('الأيام المتبقية: ${crop['days_until_fertilize']} يوم'),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(Icons.grass),
                label: Text('تم التسميد'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[50],
                  foregroundColor: Colors.green,
                ),
                onPressed: () => _fertilizeCrop(crop['id']),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHarvestCard(Map<String, dynamic> crop) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('الحصاد', style: TextStyle(fontWeight: FontWeight.bold)),
                Icon(Icons.agriculture, color: Colors.orange),
              ],
            ),
            SizedBox(height: 10),
            Text('موعد الحصاد: ${_formatDate(crop['harvest_date'])}'),
            SizedBox(height: 5),
            Text('الأيام المتبقية: ${crop['days_until_harvest']} يوم'),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(Icons.agriculture),
                label: Text('حصاد الآن'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange[50],
                  foregroundColor: Colors.orange,
                ),
                onPressed: () => _harvestCrop(crop['id']),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerButton(Map<String, dynamic> crop) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(Icons.warning_amber_rounded),
        label: Text('إتلاف المحصول'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red[50],
          foregroundColor: Colors.red,
        ),
        onPressed: () => _confirmCropDestruction(crop['id']),
      ),
    );
  }

  // دالة تأكيد الإتلاف
  void _confirmCropDestruction(int cropId) {
    Get.dialog(
      AlertDialog(
        title: Text('تأكيد الإتلاف'),
        content: Text('هل أنت متأكد من أنك تريد إتلاف هذا المحصول؟ لا يمكن التراجع عن هذا الإجراء.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
            Get.back();
            Get.back();
            await _destroyCrop(cropId);

            // الانتقال إلى تبويب المنتجات (التبويب رقم 1)
            navigateToTab(1);

            // عرض رسالة نجاح
            Get.snackbar(
              'تم بنجاح',
              'تم إتلاف المحصول بنجاح',
              backgroundColor: Colors.green,
              colorText: Colors.white,
              duration: Duration(seconds: 3),
            );
            },
            child: Text('تأكيد', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _waterCrop(int cropId) async {
    try {
      final response = await _apiService.post('plantation/crops/$cropId/water/', {});
      final responseData = response.data as Map<String, dynamic>;

      if (responseData['status'] == 'success') {
        Get.back();
        Get.snackbar('نجاح', responseData['message'],
          backgroundColor: Colors.green,
          colorText: Colors.white,
         );
        await fetchCropsData();
      } else if (responseData['status'] == 'warning') {
        Get.snackbar('تنبيه', responseData['message'],
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
      } else {
        Get.snackbar('خطأ', 'استجابة غير متوقعة من الخادم');
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تسجيل عملية الري');
      print('Error watering crop: $e');
    }
  }

  Future<void> _fertilizeCrop(int cropId) async {
    try {
      final response = await _apiService.post('plantation/crops/$cropId/fertilize/', {});
      final responseData = response.data as Map<String, dynamic>;

      if (responseData['status'] == 'success') {
        Get.back();
        Get.snackbar('نجاح', responseData['message'],
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
        await fetchCropsData();
      } else if (responseData['status'] == 'warning') {
        Get.snackbar('تنبيه', responseData['message'],
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
      } else {
        Get.snackbar('خطأ', 'استجابة غير متوقعة من الخادم');
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تسجيل عملية التسميد');
      print('Error fertilizing crop: $e');
    }
  }

  Future<void> _destroyCrop(int cropId) async {
    try {
      final response = await _apiService.post('plantation/crops/$cropId/fail/', {});
      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200 || responseData['status'] == 'success') {
        Get.back();
        Get.snackbar('نجاح', responseData['message'] ?? 'تم إتلاف المحصول بنجاح',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
        await fetchCropsData();
      } else if (responseData['status'] == 'warning') {
        Get.snackbar('تنبيه', responseData['message'],
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
      } else {
        Get.snackbar('خطأ', 'استجابة غير متوقعة من الخادم');
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في إتلاف المحصول');
      print('Error destroying crop: $e');
    }
  }

  Future<void> _harvestCrop(int cropId) async {
    // عرض دايلوج إدخال تفاصيل الحصاد
    final result = await Get.dialog(
      AlertDialog(
        title: const Text('تفاصيل الحصاد', textAlign: TextAlign.center),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الكمية المحصودة',
                  hintText: 'أدخل الكمية التي تم حصادها',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedUnit,
                decoration: const InputDecoration(
                  labelText: 'وحدة القياس',
                  border: OutlineInputBorder(),
                ),
                items: units.map((String unit) {
                  return DropdownMenuItem<String>(
                    value: unit,
                    child: Text(_getUnitName(unit)),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    selectedUnit = newValue;
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'سعر الوحدة',
                  hintText: 'أدخل سعر الوحدة',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              if (quantityController.text.isEmpty ||
                  priceController.text.isEmpty ) {
                Get.snackbar('خطأ', 'يرجى إدخال جميع البيانات المطلوبة');
                return;
              }

              Get.back(result: true);
            },
            child: const Text('تأكيد الحصاد'),
          ),
        ],
      ),
    );

    if (result != true) return;

    try {
      final quantity = double.parse(quantityController.text);
      final unitPrice = double.parse(priceController.text);

      if (quantity <= 0 || unitPrice <= 0) {
        Get.snackbar('خطأ', 'يجب أن تكون الكمية والسعر أكبر من صفر');
        return;
      }

      final response = await _apiService.post('plantation/crops/$cropId/harvest/', {
        'quantity': quantity,
        'unit': selectedUnit,
        'unit_price': unitPrice,
      });

      final responseData = response.data as Map<String, dynamic>;

      if (responseData['status'] == 'success') {
        Get.back();
        Get.snackbar('نجاح', responseData['message'],
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
        fetchCropsData();


        // الانتقال إلى تبويب المنتجات (التبويب رقم 2)
        navigateToTab(2);
        fetchFarmerProducts();

      } else if (responseData['status'] == 'warning') {
        Get.snackbar('تنبيه', responseData['message'],
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: Duration(seconds: 3),);
      } else {
        Get.snackbar('خطأ', 'استجابة غير متوقعة من الخادم');
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تسجيل عملية الحصاد: ${e.toString()}');
      print('Error harvesting crop: $e');
    } finally {
      quantityController.clear();
      priceController.clear();
    }
  }


// دالة مساعدة للحصول على اسم الوحدة
  String _getUnitName(String unit) {
    switch (unit) {
      case 'kg':
        return 'كيلو';
      case 'box':
        return 'سلة';
      case 'bundle':
        return 'ربطة';
      case 'cup':
        return 'قدح';
      case 'bag':
        return 'كيس';
      default:
        return unit;
    }
  }

  Future<void> fetchAvailablePlants() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('plantation/plants/');
      final List<dynamic> data = response.data;

      // تصفية البيانات لاستخراج فقط الحقول المطلوبة
      availablePlants.assignAll(
          data.map((plant) => PlantModel.fromJson(plant)).toList()
      );

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب النباتات المتاحة');
      print('Error fetching available plants: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void showDevelopmentMessage() {
    Get.snackbar(
      'قيد التطوير',
      'هذه الميزة قيد التطوير',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
  
  void showNoNotifications() {
    Get.snackbar(
      'الإشعارات',
      'لا توجد إشعارات جديدة',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void showNewFarmDialog() {
    fetchAvailablePlants();

    // // إغلاق الكيبورد أولاً قبل عرض الدايلوج
    // FocusManager.instance.primaryFocus?.unfocus();

    Get.dialog(
      Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 500,
            maxHeight: 600,
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'إضافة محصول زراعي جديد',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // حقل اسم المزرعة
                TextField(
                  controller: farmNameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم المزرعة',
                    border: OutlineInputBorder(),
                    hintText: 'أدخل اسم المزرعة',
                    contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                  ),
                ),
                const SizedBox(height: 20),

                // قائمة النباتات
                Obx(() {
                  if (isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: 'اختر نوع النبات',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                    ),
                    isExpanded: true,
                    value: selectedPlantId.value.isNotEmpty ? int.tryParse(selectedPlantId.value) : null,
                    items: availablePlants.map((plant) {
                      return DropdownMenuItem<int>(
                        value: plant.id,
                        child: Text(
                          plant.plantName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        selectedPlantId.value = value.toString();
                      }
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'يرجى اختيار نبات';
                      }
                      return null;
                    },
                  );
                }),

                const SizedBox(height: 30),

                // أزرار الإجراءات
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          Get.back();
                          farmNameController.clear();
                          selectedPlantId.value = '';
                        },
                        child: const Text('إلغاء', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Obx(() => ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: isAddingCrop.value ? null : addNewCrop,
                        child: isAddingCrop.value
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('إضافة', style: TextStyle(fontSize: 16)),
                      )),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  Future<void> addNewCrop() async {
    // التحقق من إدخال البيانات المطلوبة
    if (farmNameController.text.isEmpty) {
      Get.snackbar('خطأ', 'يرجى إدخال اسم المزرعة');
      return;
    }

    if (selectedPlantId.value.isEmpty) {
      Get.snackbar('خطأ', 'يرجى اختيار نوع النبات');
      return;
    }

    try {
      isAddingCrop.value = true;

      final response = await _apiService.post(
        'crops/create/',
        {
          'crop_name': farmNameController.text,
          'plant_id': selectedPlantId.value, // تغيير من plant_id إلى plant
        },
      );

      // إغلاق الدايلوج وإظهار رسالة نجاح
      Get.back();
      Get.snackbar('نجاح', 'تمت إضافة المحصول الزراعي بنجاح');

      // تفريغ الحقول لإعدادها لاستخدام جديد
      farmNameController.clear();
      selectedPlantId.value = '';

      // يمكنك هنا استدعاء دالة لتحميل المحاصيل المحدثة إذا كنت بحاجة لذلك
      fetchCropsData();
      changeTab(1);

    } catch (e) {
      String errorMessage = 'فشل في إضافة المحصول الزراعي';
      if (e is dio.DioError && e.response?.statusCode == 400) {
        errorMessage = 'بيانات غير صالحة. يرجى التحقق من المدخلات';
      } else if (e is dio.DioError && e.response?.data != null) {
        errorMessage = e.response?.data['message'] ?? errorMessage;
      }
      Get.snackbar('خطأ', errorMessage);
      print(e.toString());
    }finally {
      isAddingCrop.value = false;
    }
  }

  // دالة تعيين الفلتر
  void setFilter(String category) {
    filterType.value = category;
  }

  // دالة للحصول على أيقونة الفئة
  IconData getFilterIcon(String category) {
    switch (category) {
      case 'فواكه':
        return Icons.apple;
      case 'خضار':
        return Icons.eco;
      case 'حبوب':
        return Icons.grain;
      case 'أعشاب':
        return Icons.grass;
      default:
        return Icons.all_inbox;
    }
  }

  // دالة للحصول على أيقونة نوع المنتج
  IconData getProductTypeIcon(int? categoryId) {
    switch (categoryId) {
      case 1: // فواكه
        return Icons.apple;
      case 2: // خضار
        return Icons.eco;
      case 3: // حبوب
        return Icons.grain;
      case 4: // أعشاب
        return Icons.grass;
      default:
        return Icons.category;
    }
  }

  // دالة للحصول على لون نوع المنتج
  Color getProductTypeColor(int? categoryId) {
    switch (categoryId) {
      case 1: // فواكه
        return Colors.red;
      case 2: // خضار
        return Colors.green;
      case 3: // حبوب
        return Colors.amber;
      case 4: // أعشاب
        return Colors.lightGreen;
      default:
        return Colors.grey;
    }
  }


  void showSaleDialog(Map<String, dynamic> product) {
    QuantityController.clear();
    saleMessage.value = '';

    Get.defaultDialog(
      title: 'بيع مباشر - ${product['name']}',
      content: Column(
        children: [
          Text('الوحدة: ${_getUnitName(product['unit'])}'),
          Text('الكمية المتوفرة: ${product['quantity']}'), // إظهار الكمية المتوفرة للمستخدم
          const SizedBox(height: 20),
          TextField(
            controller: QuantityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'الكمية',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Obx(() {
            if (isSelling.value) {
              return const CircularProgressIndicator();
            }
            return ElevatedButton(
              onPressed: () {
                if (QuantityController.text.isEmpty) {
                  Get.snackbar('تنبيه', 'الرجاء إدخال الكمية');
                  return;
                }

                final availableQuantity = double.tryParse(product['quantity'].toString()) ?? 0; // تحويل إلى رقم
                final requestedQuantity = double.tryParse(QuantityController.text) ?? 0;

                if (requestedQuantity > availableQuantity) {
                  Get.snackbar('خطأ', 'الكمية المحددة ($requestedQuantity) أكبر من الكمية المتوفرة ($availableQuantity)',
                      duration: const Duration(seconds: 3),
                      snackPosition: SnackPosition.BOTTOM);
                  return;
                }

                directSellProduct(
                  product['id'],
                  product['name'],
                  product['unit'],
                );
              },
              child: const Text('تأكيد البيع'),
            );
          }),
        ],
      ),
      barrierDismissible: true,
    );
  }





}