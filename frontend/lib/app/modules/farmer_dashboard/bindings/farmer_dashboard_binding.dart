import 'package:get/get.dart';
import '../../../services/api_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/farmer_dashboard_controller.dart';
import '../controllers/farm_tracking_controller.dart';
import '../controllers/product_controller.dart';
import '../controllers/notification_controller.dart';
import '../controllers/harvest_controller.dart';
import '../controllers/soil_classifier_controller.dart';
import '../controllers/weather_controller.dart';

class FarmerDashboardBinding extends Bindings {
  @override
  void dependencies() {

    Get.lazyPut<ApiService>(() => ApiService());
    Get.lazyPut(() => AuthController());
    Get.lazyPut<FarmerDashboardController>(
      () => FarmerDashboardController(),
    );
    Get.lazyPut<FarmTrackingController>(
      () => FarmTrackingController(),
    );
    Get.lazyPut<ProductController>(
      () => ProductController(),
    );
    Get.lazyPut<NotificationController>(
      () => NotificationController(),
    );
    Get.put<HarvestController>(
      HarvestController(),
    );
    Get.put<WeatherController>(
      WeatherController(),
    );
    Get.put<SoilClassifierController>(
      SoilClassifierController(),
    );
  }
}
