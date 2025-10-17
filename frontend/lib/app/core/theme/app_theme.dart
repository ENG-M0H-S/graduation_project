import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // --- Colors ---
  static const Color primaryColor = Color(0xFF2E7D32); // Green
  static const Color secondaryColor = Color(0xFF8D6E63); // Brown/Earthy
  static const Color backgroundColor = Color(0xFFFFFFFF); // White
  static const Color textColor = Colors.black87;
  static const Color accentColor = Color(0xFFFFA000); // Example Accent (can be adjusted)

  // --- Text Style ---
  static final String? _fontFamily = GoogleFonts.tajawal().fontFamily;

  // --- Light Theme ---
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: backgroundColor,
    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      secondary: secondaryColor,
      background: backgroundColor,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onBackground: textColor,
      error: Colors.redAccent,
    ),
    appBarTheme: AppBarTheme(
      color: primaryColor,
      elevation: 0, // Flat app bar
      iconTheme: const IconThemeData(color: Colors.white),
      titleTextStyle: GoogleFonts.tajawal(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.tajawal(fontSize: 96.0, fontWeight: FontWeight.w300, color: textColor),
      displayMedium: GoogleFonts.tajawal(fontSize: 60.0, fontWeight: FontWeight.w400, color: textColor),
      displaySmall: GoogleFonts.tajawal(fontSize: 48.0, fontWeight: FontWeight.w400, color: textColor),
      headlineMedium: GoogleFonts.tajawal(fontSize: 34.0, fontWeight: FontWeight.w400, color: textColor),
      headlineSmall: GoogleFonts.tajawal(fontSize: 24.0, fontWeight: FontWeight.w400, color: textColor),
      titleLarge: GoogleFonts.tajawal(fontSize: 20.0, fontWeight: FontWeight.w500, color: textColor),
      bodyLarge: GoogleFonts.tajawal(fontSize: 16.0, fontWeight: FontWeight.w400, color: textColor),
      bodyMedium: GoogleFonts.tajawal(fontSize: 14.0, fontWeight: FontWeight.w400, color: textColor),
      bodySmall: GoogleFonts.tajawal(fontSize: 12.0, fontWeight: FontWeight.w400, color: textColor),
      labelLarge: GoogleFonts.tajawal(fontSize: 14.0, fontWeight: FontWeight.w500, color: Colors.white), // For buttons
    ).apply(
      bodyColor: textColor,
      displayColor: textColor,
      fontFamily: _fontFamily,
    ),
    buttonTheme: ButtonThemeData(
      buttonColor: primaryColor,
      textTheme: ButtonTextTheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        textStyle: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: secondaryColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: primaryColor, width: 2.0),
      ),
      labelStyle: GoogleFonts.tajawal(color: secondaryColor),
      hintStyle: GoogleFonts.tajawal(color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(vertical: 15.0, horizontal: 10.0),
    ),
    // Add other theme properties as needed
  );

  // --- Dark Theme (Optional Placeholder) ---
  // static final ThemeData darkTheme = ThemeData(
  //   brightness: Brightness.dark,
  //   // Define dark theme colors and properties
  // );
}
