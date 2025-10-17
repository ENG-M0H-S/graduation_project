import 'package:get/get.dart';

// Import placeholder views and bindings (will be created next)
import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/views/forgot_password_view.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/onboarding_view.dart';
import '../modules/auth/views/otp_verification_view.dart';
import '../modules/auth/views/reset_password_view.dart';
import '../modules/auth/views/signup_view.dart';

// Import dashboard modules
import '../modules/farmer_dashboard/bindings/farmer_dashboard_binding.dart';
import '../modules/farmer_dashboard/views/farmer_dashboard_view.dart';

// Import trader dashboard and its sub-views
import '../modules/trader_dashboard/bindings/trader_dashboard_binding.dart';
import '../modules/trader_dashboard/views/trader_dashboard_view.dart';
import '../modules/trader_dashboard/views/notifications_view.dart'; // Import new view
import '../modules/trader_dashboard/views/order_tracking_view.dart'; // Import new view


part 'app_routes.dart'; // Includes the Routes class from app_routes.dart

class AppPages {
  AppPages._(); // Private constructor

  // Define the initial route when the app starts
  static const INITIAL = Routes.ONBOARDING;

  static final routes = [
    GetPage(
      name: _Paths.ONBOARDING,
      page: () => OnboardingView(), // Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),
    GetPage(
      name: _Paths.LOGIN,
      page: () => LoginView(), // Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),
    GetPage(
      name: _Paths.SIGNUP,
      page: () => SignupView(), // Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),
    GetPage(
      name: _Paths.FORGOT_PASSWORD,
      page: () => ForgotPasswordView(), // Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),
    GetPage(
      name: _Paths.OTP_VERIFICATION,
      page: () {
        // استقبال البريد الإلكتروني كمعامل
        final email = Get.arguments as String? ?? '';
        return OtpVerificationView(email: email);
      },// Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),
    GetPage(
      name: _Paths.RESET_PASSWORD,
      page: () => ResetPasswordView(), // Placeholder View
      binding: AuthBinding(), // Placeholder Binding
    ),

    // Dashboard Routes
    GetPage(
      name: _Paths.FARMER_DASHBOARD,
      page: () =>  FarmerDashboardView(),
      binding: FarmerDashboardBinding(),
    ),
    GetPage(
      name: _Paths.TRADER_DASHBOARD,
      page: () => TraderDashboardView(), // Use const if possible
      binding: TraderDashboardBinding(),
      // Define sub-routes for trader dashboard sections
      children: [
        GetPage(
          name: _Paths.TRADER_NOTIFICATIONS,
          page: () => const TraderNotificationsView(),
          // Binding is inherited from parent or can be specified if needed
          // binding: TraderDashboardBinding(), // Usually not needed if controllers are in parent binding
        ),
         GetPage(
          name: _Paths.TRADER_ORDER_TRACKING,
          page: () => const OrderTrackingView(),
          // binding: TraderDashboardBinding(), // Usually not needed
        ),
        // Add other trader sub-routes here if necessary
      ],
    ),
  ];
}
