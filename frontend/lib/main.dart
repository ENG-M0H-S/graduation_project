import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import route and theme files (will be created later)
import 'app/routes/app_pages.dart';
import 'app/core/theme/app_theme.dart';
import 'app/services/local_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.initialize();
  runApp(MyApp());
  await SharedPreferences.getInstance(); // تهيئة SharedPreferences
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'تطبيق الزراعة اليمني', // Yemeni Agriculture App
      debugShowCheckedModeBanner: false,

      // --- Localization ---
      locale: const Locale('ar'), // Default language: Arabic
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        // Add other locales here if needed in the future
      ],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // --- Theme ---
      theme: AppTheme.lightTheme,
      // darkTheme: AppTheme.darkTheme, // Optional: Define a dark theme later
      themeMode: ThemeMode.light, // Force light theme for now

      // --- Routing ---
      initialRoute: AppPages.INITIAL, // Define the initial route
      getPages: AppPages.routes, // Define all app routes
    );
  }
}
