import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A frosted pane, laid out like a CSS box: [padding] sits inside the 1 px
/// border. Shadows are only drawn outside the pane, so they never show through
/// the translucent fill.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 20,
    this.corners,
    this.fill,
    this.gradient,
    this.border,
    this.borderWidth = 1,
    this.dashed = false,
    this.edge,
    this.shadow,
    this.raised = false,
    this.blur = 0,
    this.saturation = 1.5,
  });

  final Widget? child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  /// Overrides [radius] for panes with uneven corners.
  final BorderRadius? corners;
  final Color? fill;
  final Gradient? gradient;
  final Color? border;
  final double borderWidth;
  final bool dashed;

  /// Colour of the 1 px lit line along the inner top edge.
  final Color? edge;

  /// Drop shadow. `blurRadius` is the CSS blur (sigma = half of it).
  final BoxShadow? shadow;

  /// Raised controls (icon buttons, chips, ghost buttons): the theme's `--edge`.
  final bool raised;

  /// CSS `backdrop-filter: blur()` radius; 0 draws no backdrop.
  final double blur;
  final double saturation;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Stand-in for `prefers-reduced-transparency`: solid panes, no blur.
    final solid = blur > 0 && MediaQuery.highContrastOf(context);
    final shape = corners ?? BorderRadius.circular(radius);
    final face = CustomPaint(
      painter: _FacePainter(
        shape: shape,
        fill: gradient != null ? null : (solid ? c.solid : fill ?? c.surface),
        gradient: gradient,
        border: border ?? c.line,
        borderWidth: borderWidth,
        dashed: dashed,
        edge: raised ? c.edge : edge,
      ),
      child: Padding(
        padding: padding + EdgeInsets.all(borderWidth),
        child: child,
      ),
    );
    final cast = raised
        ? BoxShadow(
            color: c.shadow,
            blurRadius: c.shadowBlur,
            offset: Offset(0, c.shadowY),
          )
        : shadow;
    return Padding(
      padding: margin,
      child: CustomPaint(
        painter: cast == null ? null : _ShadowPainter(shape, cast),
        child: blur > 0 && !solid
            ? ClipPath(
                clipper: _ShapeClipper(shape),
                child: BackdropFilter.grouped(
                  filter: frost(blur, saturation),
                  child: face,
                ),
              )
            : face,
      ),
    );
  }
}

/// CSS `blur(<radius>) saturate(<amount>)`.
ui.ImageFilter frost(double blur, double saturation) {
  // Luminance weights from the CSS filter-effects `saturate()` matrix.
  final s = saturation, i = 1 - s;
  return ui.ImageFilter.compose(
    outer: ColorFilter.matrix([
      .213 * i + s, .715 * i, .072 * i, 0, 0, //
      .213 * i, .715 * i + s, .072 * i, 0, 0, //
      .213 * i, .715 * i, .072 * i + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ]),
    inner: ui.ImageFilter.blur(
      sigmaX: blur,
      sigmaY: blur,
      tileMode: TileMode.mirror,
    ),
  );
}

/// Radii larger than half the box become a pill, as in CSS.
RRect _rrect(BorderRadius r, Rect rect) {
  final max = math.min(rect.width, rect.height) / 2;
  Radius cap(Radius x) => Radius.circular(math.min(x.x, max));
  return RRect.fromRectAndCorners(
    rect,
    topLeft: cap(r.topLeft),
    topRight: cap(r.topRight),
    bottomLeft: cap(r.bottomLeft),
    bottomRight: cap(r.bottomRight),
  );
}

class _ShapeClipper extends CustomClipper<Path> {
  const _ShapeClipper(this.shape);
  final BorderRadius shape;

  @override
  Path getClip(Size size) =>
      Path()..addRRect(_rrect(shape, Offset.zero & size));

  @override
  bool shouldReclip(_ShapeClipper old) => old.shape != shape;
}

class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.shape, this.shadow);
  final BorderRadius shape;
  final BoxShadow shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final box = _rrect(shape, Offset.zero & size);
    final reach = shadow.blurRadius * 2 + shadow.offset.distance;
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(reach))
        ..addRRect(box),
    );
    canvas.drawRRect(
      box.shift(shadow.offset),
      Paint()
        ..color = shadow.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blurRadius / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.shape != shape || old.shadow != shadow;
}

class _FacePainter extends CustomPainter {
  const _FacePainter({
    required this.shape,
    required this.fill,
    required this.gradient,
    required this.border,
    required this.borderWidth,
    required this.dashed,
    required this.edge,
  });

  final BorderRadius shape;
  final Color? fill;
  final Gradient? gradient;
  final Color border;
  final double borderWidth;
  final bool dashed;
  final Color? edge;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = _rrect(shape, rect);
    final inner = outer.deflate(borderWidth);
    final body = Paint();
    if (gradient != null) {
      body.shader = gradient!.createShader(rect);
    } else {
      body.color = fill!;
    }
    canvas.drawRRect(outer, body);
    if (edge != null) {
      // inset 0 1px 0: the padding box minus itself moved down by 1 px.
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(inner),
          Path()..addRRect(inner.shift(const Offset(0, 1))),
        ),
        Paint()..color = edge!,
      );
    }
    if (borderWidth == 0) return;
    if (!dashed) {
      canvas.drawDRRect(outer, inner, Paint()..color = border);
      return;
    }
    final line = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    final path = Path()..addRRect(outer.deflate(borderWidth / 2));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 5.5) {
        canvas.drawPath(m.extractPath(d, d + 3), line);
      }
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.shape != shape ||
      old.fill != fill ||
      old.gradient != gradient ||
      old.border != border ||
      old.borderWidth != borderWidth ||
      old.dashed != dashed ||
      old.edge != edge;
}

/// Tap target that shrinks slightly while held, as the design's cards and buttons do.
class Press extends StatefulWidget {
  const Press({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = .985,
    this.radius = 20,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final double radius;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      curve: const Cubic(.2, .8, .2, 1),
      child: Semantics(
        button: true,
        enabled: widget.onTap != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _down = v),
          child: widget.child,
        ),
      ),
    );
  }
}
