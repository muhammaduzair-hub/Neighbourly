import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material themes built from [AppColors] in the Luxury: Noir style.
/// Serif headings, 2 px card corners, square buttons, uppercase tracked labels.
abstract final class AppTheme {
  /// Georgia ships on iOS; Android falls back to the system serif.
  static const serif = 'Georgia';

  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.danger,
      onError: c.bg,
      surface: c.surface,
      onSurface: c.text,
      outline: c.fieldBorder,
      outlineVariant: c.line,
      primaryContainer: c.primarySoft,
      onPrimaryContainer: c.text,
      secondaryContainer: c.primarySoft,
      onSecondaryContainer: c.text,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      dividerColor: c.line,
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontFamily: serif,
          fontSize: 28,
          height: 1.2,
          letterSpacing: -0.5,
          fontWeight: FontWeight.w400,
          color: c.text,
        ),
        headlineMedium: TextStyle(
          fontFamily: serif,
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.w400,
          color: c.text,
        ),
        titleMedium: TextStyle(
          fontFamily: serif,
          fontSize: 19,
          height: 1.3,
          fontWeight: FontWeight.w400,
          color: c.text,
        ),
        bodyMedium: TextStyle(fontSize: 15, height: 1.5, color: c.text),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: c.text,
        ),
        bodySmall: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
        labelSmall: TextStyle(
          fontSize: 10.5,
          height: 1.3,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w500,
          color: c.muted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: serif,
          fontSize: 24,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.5,
          color: c.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(2),
          side: BorderSide(color: c.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: TextStyle(color: c.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? c.accent : c.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w400,
            color: s.contains(WidgetState.selected) ? c.accent : c.muted,
          ),
        ),
      ),
    );
  }
}
