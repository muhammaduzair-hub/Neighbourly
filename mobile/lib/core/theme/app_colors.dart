import 'package:flutter/material.dart';

/// Colour tokens from design/prototype/variants/luxury-noir.html (Noir light and dark).
/// Widgets read colours from the theme, never hard-coded hex values.
class AppColors {
  const AppColors._({
    required this.bg,
    required this.surface,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.warnBg,
    required this.warnText,
    required this.danger,
    required this.line,
    required this.fieldBorder,
    required this.star,
  });

  final Color bg;
  final Color surface;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color warning;
  final Color warnBg;
  final Color warnText;
  final Color danger;
  final Color line;
  final Color fieldBorder;
  final Color star;

  /// Ivory paper, ink text, deep gold accent.
  static const light = AppColors._(
    bg: Color(0xFFFAF7F0),
    surface: Color(0xFFFFFDF8),
    text: Color(0xFF141414),
    muted: Color(0xFF6F675A),
    primary: Color(0xFF111111),
    onPrimary: Color(0xFFFAF7F0),
    primarySoft: Color(0xFFF1EBDD),
    accent: Color(0xFFA8842C),
    onAccent: Color(0xFF141414),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    warnBg: Color(0xFFFEF3C7),
    warnText: Color(0xFF78350F),
    danger: Color(0xFFB42318),
    line: Color(0xFFE2D9C6),
    fieldBorder: Color(0xFF6F675A),
    star: Color(0xFFD97706),
  );

  /// Black, ivory text, gold primary.
  static const dark = AppColors._(
    bg: Color(0xFF0A0A0A),
    surface: Color(0xFF131313),
    text: Color(0xFFF4EFE3),
    muted: Color(0xFF9C9585),
    primary: Color(0xFFC9A227),
    onPrimary: Color(0xFF0A0A0A),
    primarySoft: Color(0xFF1E1A10),
    accent: Color(0xFFE8D08A),
    onAccent: Color(0xFF0A0A0A),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    warnBg: Color(0xFF3B2F12),
    warnText: Color(0xFFFDE68A),
    danger: Color(0xFFFDA29B),
    line: Color(0xFF2A2620),
    fieldBorder: Color(0xFF6E7F7C),
    star: Color(0xFFFBBF24),
  );
}
