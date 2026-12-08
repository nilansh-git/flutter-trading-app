import 'package:flutter/material.dart';

/// App theme configuration
class AppTheme {
  // Color palette
  static const Color primaryGreen = Color(0xFF10B981); // Profit green
  static const Color primaryRed = Color(0xFFEF4444); // Loss red
  static const Color surfaceColor = Color(0xFF1E1E2E); // Dark surface
  static const Color backgroundColor = Color(0xFF111827); // Dark background
  static const Color cardColor = Color(0xFF1F2937); // Card background
  static const Color borderColor = Color(0xFF374151); // Border color
  static const Color textPrimary = Color(0xFFF9FAFB); // Primary text
  static const Color textSecondary = Color(0xFF9CA3AF); // Secondary text
  static const Color textMuted = Color(0xFF6B7280); // Muted text
  static const Color accentBlue = Color(0xFF3B82F6); // Accent blue
  static const Color accentOrange = Color(0xFFF59E0B); // Accent orange

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1F2937), Color(0xFF111827)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Light theme (defined for completeness)
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: primaryGreen,
          secondary: accentBlue,
          surface: Colors.white,
          error: primaryRed,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F4F6),
        cardColor: Colors.white,
        dividerColor: const Color(0xFFE5E7EB),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF111827)),
          bodyMedium: TextStyle(color: Color(0xFF374151)),
          bodySmall: TextStyle(color: Color(0xFF6B7280)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF111827),
          elevation: 0,
          centerTitle: true,
        ),
      );

  /// Dark theme - main theme for the app
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: primaryGreen,
          secondary: accentBlue,
          surface: surfaceColor,
          error: primaryRed,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: textPrimary,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: backgroundColor,
        cardColor: cardColor,
        dividerColor: borderColor,
        textTheme: const TextTheme(
          displayLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          displayMedium:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          displaySmall:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          headlineLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          headlineMedium:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          headlineSmall:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          titleLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          titleMedium:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          titleSmall:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          bodyLarge: TextStyle(color: textPrimary),
          bodyMedium: TextStyle(color: textSecondary),
          bodySmall: TextStyle(color: textMuted),
          labelLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          labelMedium: TextStyle(color: textSecondary),
          labelSmall: TextStyle(color: textMuted),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceColor,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: true,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        cardTheme: CardThemeData(
          color: cardColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: borderColor, width: 0.5),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: primaryGreen, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: primaryRed),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          hintStyle: const TextStyle(color: textMuted),
          labelStyle: const TextStyle(color: textSecondary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: accentBlue,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            side: const BorderSide(color: borderColor),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: surfaceColor,
          selectedItemColor: primaryGreen,
          unselectedItemColor: textMuted,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
          selectedLabelStyle:
              TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
          unselectedLabelStyle:
              TextStyle(fontWeight: FontWeight.w400, fontSize: 12),
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: primaryGreen,
          unselectedLabelColor: textMuted,
          indicatorColor: primaryGreen,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          unselectedLabelStyle:
              TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titleTextStyle: const TextStyle(
              color: textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          contentTextStyle: const TextStyle(color: textSecondary, fontSize: 14),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          modalBackgroundColor: surfaceColor,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: surfaceColor,
          selectedColor: primaryGreen.withValues(alpha: 0.2),
          labelStyle: const TextStyle(color: textPrimary),
          secondaryLabelStyle: const TextStyle(color: Colors.white),
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
}
