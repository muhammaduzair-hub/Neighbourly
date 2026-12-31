import 'package:flutter/material.dart';

/// Colour tokens of the Glass Sky design
/// (design/prototype/redesign/src/glass-sky.css on top of glass.css).
/// Widgets read them with `context.colors`, never hard-coded hex values.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._({
    required this.sky,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.danger,
    required this.surface,
    required this.solid,
    required this.toastText,
    required this.line,
    required this.field,
    required this.warnBg,
    required this.warnText,
    required this.edge,
    required this.shadow,
    required this.shadowBlur,
    required this.shadowY,
    required this.panEdge,
    required this.segIndicator,
    required this.avatar,
    required this.scene,
  });

  /// Background gradient, stops 0, .46/.52 and 1.
  final LinearGradient sky;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color danger;

  /// Translucent glass fill.
  final Color surface;

  /// Opaque glass, used for sheets, the tab bar and high-contrast mode.
  final Color solid;
  final Color toastText;

  /// Glass borders.
  final Color line;

  /// Input borders, row dividers and switched-off toggles.
  final Color field;
  final Color warnBg;
  final Color warnText;

  /// `--edge`: lit top edge plus a soft drop shadow on raised controls.
  final Color edge;
  final Color shadow;
  final double shadowBlur;
  final double shadowY;

  /// Lit top edge of the home panels.
  final Color panEdge;
  final Color segIndicator;
  final LinearGradient avatar;

  /// CSS variables used inside the drawn scenes.
  final Map<String, Color> scene;

  static const star = Color(0xFFD97706);
  static const meterWeak = Color(0xFFB42318);
  static const meterStrong = Color(0xFF15803D);

  /// Lit top edge of cards, chats and notifications (same in both themes).
  static const cardEdge = Color(0x66FFFFFF);
  static const scrim = Color(0x5206222C);

  static const light = AppColors._(
    sky: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFA9D0EA), Color(0xFFD6E7F0), Color(0xFFF7E2C9)],
      stops: [0, .46, 1],
    ),
    text: Color(0xFF0B2540),
    muted: Color(0xFF38536D),
    primary: Color(0xFF0D4F86),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color.fromRGBO(13, 79, 134, .13),
    danger: Color(0xFFB42318),
    surface: Color.fromRGBO(255, 255, 255, .56),
    solid: Color(0xFFE9F2F8),
    toastText: Color(0xFFCFE3F1),
    line: Color.fromRGBO(255, 255, 255, .72),
    field: Color.fromRGBO(11, 37, 64, .4),
    warnBg: Color(0xFFFEF3C7),
    warnText: Color(0xFF78350F),
    edge: Color.fromRGBO(255, 255, 255, .9),
    shadow: Color.fromRGBO(14, 60, 76, .12),
    shadowBlur: 30,
    shadowY: 10,
    panEdge: Color.fromRGBO(255, 255, 255, .5),
    segIndicator: Color.fromRGBO(255, 255, 255, .8),
    avatar: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.fromRGBO(255, 255, 255, .75),
        Color.fromRGBO(255, 255, 255, .25),
      ],
    ),
    scene: {
      'sc1': Color(0xFFA9D0EA),
      'sc2': Color(0xFFF7E2C9),
      'sun': Color(0xFFFFF0C4),
      'far': Color(0xFFA9C4D2),
      'mid': Color(0xFF6E93AB),
      'near': Color(0xFF355C78),
      'water': Color(0xFFCFE3EC),
      'lit': Color(0xFFFFE4A0),
    },
  );

  static const dark = AppColors._(
    sky: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF081227), Color(0xFF152B54), Color(0xFF3A3F63)],
      stops: [0, .52, 1],
    ),
    text: Color(0xFFF2F6FC),
    muted: Color(0xFFB9C7DC),
    primary: Color(0xFFFFD27A),
    onPrimary: Color(0xFF2B1D00),
    primarySoft: Color.fromRGBO(255, 210, 122, .17),
    danger: Color(0xFFFFB4A8),
    surface: Color.fromRGBO(150, 180, 230, .14),
    solid: Color(0xFF1B2B4B),
    toastText: Color(0xFF0A1730),
    line: Color.fromRGBO(200, 220, 250, .2),
    field: Color.fromRGBO(200, 220, 250, .4),
    warnBg: Color(0xFF3B2F12),
    warnText: Color(0xFFFDE68A),
    edge: Color.fromRGBO(255, 255, 255, .2),
    shadow: Color.fromRGBO(0, 0, 0, .28),
    shadowBlur: 34,
    shadowY: 14,
    panEdge: Color.fromRGBO(255, 255, 255, .14),
    segIndicator: Color.fromRGBO(255, 255, 255, .2),
    avatar: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.fromRGBO(255, 255, 255, .3),
        Color.fromRGBO(255, 255, 255, .08),
      ],
    ),
    scene: {
      'sc1': Color(0xFF0C1A38),
      'sc2': Color(0xFF3A3F63),
      'sun': Color(0xFFFFE9B8),
      'far': Color(0xFF2A3C63),
      'mid': Color(0xFF1C2B4D),
      'near': Color(0xFF0C1731),
      'water': Color(0xFF3D5480),
      'lit': Color(0xFFFFD27A),
    },
  );

  @override
  AppColors copyWith() => this;

  // The theme switches behind the circular reveal, so there is nothing to blend.
  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < .5 ? this : other;
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
