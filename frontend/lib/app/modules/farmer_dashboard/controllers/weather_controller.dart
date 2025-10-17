import 'package:get/get.dart';

import '../../../services/api_service.dart';

class WeatherController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // For user's location weather
  final RxMap<String, dynamic> userWeatherData = <String, dynamic>{}.obs;
  final ApiService _apiService = Get.find<ApiService>();

  // For all governates weather
  final RxList<Map<String, dynamic>> allGovernatesWeather = <Map<String, dynamic>>[].obs;


  @override
  void onInit() {
    super.onInit();
    // تهيئة البيانات
    fetchUserLocationWeather();
    fetchAllGovernatesWeather();
  }
  // Fetch weather for user's location
  Future<void> fetchUserLocationWeather() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _apiService.get('weather/my-location/');
      final data = response.data as Map<String, dynamic>;

      userWeatherData.value = data;

    } catch (e) {
      errorMessage.value = 'فشل في جلب بيانات الطقس لموقعك: ${e.toString()}';
      Get.snackbar('خطأ', errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  // Fetch weather for all governates
  Future<void> fetchAllGovernatesWeather() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _apiService.get('weather/all-governates/');
      final data = response.data as List<dynamic>;

      allGovernatesWeather.assignAll(data.cast<Map<String, dynamic>>());

    } catch (e) {
      errorMessage.value = 'فشل في جلب بيانات الطقس لجميع المحافظات: ${e.toString()}';
      Get.snackbar('خطأ', errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  // Get user's governate name from weather data
  String get userGovernate {
    return userWeatherData['user']?['governate'] ?? '';
  }

  // Get user's area name from weather data
  String get userArea {
    return userWeatherData['user']?['area'] ?? '';
  }

  // Get user's weather condition
  String get userWeatherCondition {
    return userWeatherData['weather']?['condition'] ?? '';
  }

  // Get user's temperature
  double get userTemperature {
    return (userWeatherData['weather']?['temperature_c'] ?? 0).toDouble();
  }

  // Get user's weather icon
  String get userWeatherIcon {
    return userWeatherData['weather']?['icon'] ?? '';
  }
}