import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../../services/api_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../farmer_dashboard/controllers/farmer_dashboard_controller.dart';
import '../../farmer_dashboard/controllers/weather_controller.dart';
import '../controllers/merchant_Inventory_controller.dart';
import '../controllers/trader_dashboard_controller.dart';
import '../controllers/market_controller.dart';
import '../controllers/notifications_controller.dart'; // Import new controller
import '../controllers/order_tracking_controller.dart'; // Import new controller

class TraderDashboardBinding extends Bindings {
  @override

  void dependencies() {

    Get.lazyPut<ApiService>(() => ApiService());

    Get.lazyPut<AuthController>(() => AuthController());

    Get.put(Dio());
    // Use Get.put for the main dashboard controller if it manages state across tabs
    Get.put<WeatherController>(
      WeatherController(),
    );
    Get.put<TraderDashboardController>(
      TraderDashboardController(),
    );
    // LazyPut is often suitable for controllers specific to a tab/view
    Get.lazyPut<MarketController>(
      () => MarketController(),
    );
    Get.lazyPut<TraderNotificationsController>( // Add NotificationsController
      () => TraderNotificationsController(),
    );
    Get.lazyPut<OrderTrackingController>( // Add OrderTrackingController
      () => OrderTrackingController(),
    );
    Get.lazyPut<FarmerDashboardController>( // Add OrderTrackingController
      () => FarmerDashboardController(),
    );
    Get.lazyPut<MerchantInventoryController>( // Add OrderTrackingController
      () => MerchantInventoryController(),
    );
  }
}
