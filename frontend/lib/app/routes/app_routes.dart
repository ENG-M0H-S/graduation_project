part of 'app_pages.dart'; // Indicates this file is part of app_pages.dart

// DO NOT EDIT. This is code generated via package:get_cli/get_cli.dart

abstract class Routes {
  Routes._(); // Private constructor to prevent instantiation

  // --- Core Routes ---
  // static const HOME = _Paths.HOME; // Example for later use

  // --- Auth Routes ---
  static const ONBOARDING = _Paths.ONBOARDING;
  static const LOGIN = _Paths.LOGIN;
  static const SIGNUP = _Paths.SIGNUP;
  static const FORGOT_PASSWORD = _Paths.FORGOT_PASSWORD;
  static const OTP_VERIFICATION = _Paths.OTP_VERIFICATION;
  static const RESET_PASSWORD = _Paths.RESET_PASSWORD;
  
  // --- Dashboard Routes ---
  static const FARMER_DASHBOARD = _Paths.FARMER_DASHBOARD;
  static const TRADER_DASHBOARD = _Paths.TRADER_DASHBOARD;
  // --- Trader Specific Sub-Routes ---
  static const TRADER_NOTIFICATIONS = _Paths.TRADER_NOTIFICATIONS;
  static const TRADER_ORDER_TRACKING = _Paths.TRADER_ORDER_TRACKING;
  // static const TRADER_ADD_ORDER = _Paths.TRADER_ADD_ORDER; // Example if needed later
}

abstract class _Paths {
  _Paths._(); // Private constructor

  // --- Core Routes ---
  // static const HOME = '/home';

  // --- Auth Routes ---
  static const ONBOARDING = '/onboarding';
  static const LOGIN = '/login';
  static const SIGNUP = '/signup';
  static const FORGOT_PASSWORD = '/forgot-password';
  static const OTP_VERIFICATION = '/otp-verification';
  static const RESET_PASSWORD = '/reset-password';
  
  // --- Dashboard Routes ---
  static const FARMER_DASHBOARD = '/farmer-dashboard';
  static const TRADER_DASHBOARD = '/trader-dashboard';
  // --- Trader Specific Sub-Routes ---
  static const TRADER_NOTIFICATIONS = '/trader-dashboard/notifications';
  static const TRADER_ORDER_TRACKING = '/trader-dashboard/order-tracking';
  // static const TRADER_ADD_ORDER = '/trader-dashboard/add-order'; // Example if needed later
}
