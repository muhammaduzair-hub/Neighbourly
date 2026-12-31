import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Figtree text style measured the way the design's CSS measures it.
///
/// [lh] is the CSS `line-height` factor. Without it the line is
/// `line-height: normal`: browsers round the font's ascent (.95 em) and
/// descent (.25 em) to device pixels, half a pixel here, so 13 px text sits on
/// a 16 px line. Flutter then rounds every line to a whole pixel.
TextStyle figtree(
  double size, {
  int w = 400,
  double? lh,
  double ls = 0,
  Color? color,
  bool tabular = false,
}) {
  return TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    fontWeight: FontWeight.values[w ~/ 100 - 1],
    fontVariations: [FontVariation('wght', w.toDouble())],
    height: lh ?? ((size * 1.9 - .01).round() + (size * .5).round()) / 2 / size,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: ls,
    color: color,
    decoration: TextDecoration.none,
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  );
}

/// Material themes built from [AppColors] in the Glass Sky style.
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness b) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          gapPadding: 0,
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      brightness: b,
      fontFamily: 'Figtree',
      extensions: [c],
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: b,
        primary: c.primary,
        onPrimary: c.onPrimary,
        error: c.danger,
        surface: c.solid,
        onSurface: c.text,
        onSurfaceVariant: c.muted,
        outline: c.field,
        outlineVariant: c.line,
      ),
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textTheme: TextTheme(bodyMedium: figtree(15, color: c.text)),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: .25),
        selectionHandleColor: c.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: c.surface,
        hintStyle: figtree(15, color: c.muted),
        // CSS padding 12/14 plus the 1 px border.
        contentPadding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
        border: border(c.field),
        enabledBorder: border(c.field),
        disabledBorder: border(c.field),
        focusedBorder: border(c.primary, 2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: c.text,
        contentTextStyle: figtree(14, color: c.toastText),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
