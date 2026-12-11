import 'package:flutter/material.dart';

/// Modern fintech trading theme inspired by Zerodha Kite, Groww, and TradingView.
class AppTheme {
  // Semantic trading accents
  static const Color primaryGreen = Color(0xFF00D09C); // Crisp Groww/Robinhood mint-emerald
  static const Color primaryRed = Color(0xFFFF5252);   // Crisp coral-crimson
  static const Color accentBlue = Color(0xFF38BDF8);   // Electric sky
  static const Color accentOrange = Color(0xFFF59E0B); // Stress/alert amber

  // Deep obsidian dark palette (primary)
  static const Color backgroundColor = Color(0xFF0B0E14); // Deep terminal canvas
  static const Color surfaceColor = Color(0xFF121620);    // AppBar / nav surface
  static const Color cardColor = Color(0xFF161B26);       // Elevated hero card
  static const Color borderColor = Color(0xFF232A3B);     // Subtle 0.5px hairline
  static const Color textPrimary = Color(0xFFF3F4F6);     // Crisp primary
  static const Color textSecondary = Color(0xFF9CA3AF);   // Secondary
  static const Color textMuted = Color(0xFF6B7280);       // Muted metadata

  // Clean light palette
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Colors.white;
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D09C), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF181F2E), Color(0xFF10141D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<Color> allocationPalette = [
    Color(0xFF00D09C),
    Color(0xFF38BDF8),
    Color(0xFFA78BFA),
    Color(0xFFF59E0B),
    Color(0xFFF472B6),
    Color(0xFF34D399),
    Color(0xFF60A5FA),
    Color(0xFFFB7185),
    Color(0xFF2DD4BF),
    Color(0xFFFBBF24),
  ];

  /// Light theme
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF00B386),
          secondary: Color(0xFF0284C7),
          surface: lightSurface,
          error: primaryRed,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: lightTextPrimary,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: lightBackground,
        cardColor: lightSurface,
        dividerColor: lightBorder,
        hintColor: lightTextMuted,
        textTheme: const TextTheme(
          displayLarge:
              TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w700),
          displayMedium:
              TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w600),
          headlineMedium:
              TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w700),
          headlineSmall:
              TextStyle(color: lightTextPrimary, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(
              color: lightTextPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 18),
          titleMedium: TextStyle(
              color: lightTextPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 15),
          titleSmall: TextStyle(
              color: lightTextPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13.5),
          bodyLarge: TextStyle(color: lightTextPrimary, fontSize: 14.5),
          bodyMedium: TextStyle(color: lightTextSecondary, fontSize: 13),
          bodySmall: TextStyle(color: lightTextMuted, fontSize: 11.5),
          labelLarge: TextStyle(
              color: lightTextPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13),
          labelMedium: TextStyle(color: lightTextSecondary, fontSize: 12),
          labelSmall: TextStyle(color: lightTextMuted, fontSize: 10.5),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: lightSurface,
          foregroundColor: lightTextPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          toolbarHeight: 58,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: lightTextPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        cardTheme: CardThemeData(
          color: lightSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: lightBorder, width: 0.8),
          ),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: lightBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: lightBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: lightBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF00B386), width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: primaryRed),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          hintStyle: const TextStyle(color: lightTextMuted, fontSize: 13),
          labelStyle: const TextStyle(color: lightTextSecondary, fontSize: 13),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00B386),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: lightSurface,
          elevation: 0,
          indicatorColor: const Color(0xFF00B386).withValues(alpha: 0.14),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? const Color(0xFF00B386) : lightTextMuted,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? const Color(0xFF00B386) : lightTextMuted,
              size: 24,
            );
          }),
        ),
        navigationRailTheme: NavigationRailThemeData(
          backgroundColor: lightSurface,
          indicatorColor: const Color(0xFF00B386).withValues(alpha: 0.14),
          selectedIconTheme: const IconThemeData(
            color: Color(0xFF00B386),
            size: 24,
          ),
          unselectedIconTheme: IconThemeData(
            color: lightTextMuted,
            size: 24,
          ),
          selectedLabelTextStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF00B386),
          ),
          unselectedLabelTextStyle: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: lightTextMuted,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: lightSurface,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: lightSurface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: lightBackground,
          selectedColor: const Color(0xFF00B386).withValues(alpha: 0.14),
          labelStyle: const TextStyle(color: lightTextPrimary, fontSize: 12),
          side: const BorderSide(color: lightBorder, width: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

  /// Deep Obsidian Dark Theme - primary trading terminal theme
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: primaryGreen,
          secondary: accentBlue,
          surface: surfaceColor,
          error: primaryRed,
          onPrimary: Color(0xFF042F24),
          onSecondary: Colors.white,
          onSurface: textPrimary,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: backgroundColor,
        cardColor: cardColor,
        dividerColor: borderColor,
        hintColor: textMuted,
        textTheme: const TextTheme(
          displayLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          displayMedium:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          headlineMedium:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          headlineSmall:
              TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(
              color: textPrimary, fontWeight: FontWeight.w700, fontSize: 18),
          titleMedium: TextStyle(
              color: textPrimary, fontWeight: FontWeight.w600, fontSize: 15),
          titleSmall: TextStyle(
              color: textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5),
          bodyLarge: TextStyle(color: textPrimary, fontSize: 14.5),
          bodyMedium: TextStyle(color: textSecondary, fontSize: 13),
          bodySmall: TextStyle(color: textMuted, fontSize: 11.5),
          labelLarge: TextStyle(
              color: textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
          labelMedium: TextStyle(color: textSecondary, fontSize: 12),
          labelSmall: TextStyle(color: textMuted, fontSize: 10.5),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceColor,
          foregroundColor: textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          toolbarHeight: 58,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        cardTheme: CardThemeData(
          color: cardColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: borderColor, width: 0.8),
          ),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borderColor, width: 0.8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borderColor, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: primaryGreen, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: primaryRed),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          hintStyle: const TextStyle(color: textMuted, fontSize: 13),
          labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: const Color(0xFF042F24),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primaryGreen,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            side: const BorderSide(color: borderColor),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surfaceColor,
          elevation: 0,
          indicatorColor: primaryGreen.withValues(alpha: 0.16),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? primaryGreen : textMuted,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? primaryGreen : textMuted,
              size: 24,
            );
          }),
        ),
        navigationRailTheme: NavigationRailThemeData(
          backgroundColor: surfaceColor,
          indicatorColor: primaryGreen.withValues(alpha: 0.16),
          selectedIconTheme: IconThemeData(
            color: primaryGreen,
            size: 24,
          ),
          unselectedIconTheme: IconThemeData(
            color: textMuted,
            size: 24,
          ),
          selectedLabelTextStyle: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: primaryGreen,
          ),
          unselectedLabelTextStyle: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: textMuted,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: cardColor,
          selectedColor: primaryGreen.withValues(alpha: 0.16),
          labelStyle: const TextStyle(color: textPrimary, fontSize: 12),
          side: const BorderSide(color: borderColor, width: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
}
