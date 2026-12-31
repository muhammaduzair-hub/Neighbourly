import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Draws the small SVG subset the design's icons and scenes use: `path`,
/// `circle`, `ellipse`, `rect` and nested `g` with fill, stroke, opacity and
/// `translate`/`scale`. Colours are `#rgb`, `none`, `currentColor` or
/// `var(--name)` looked up in [vars].
class SvgPainter extends CustomPainter {
  const SvgPainter(
    this.markup, {
    required this.viewBox,
    this.color = const Color(0xFF000000),
    this.vars = const {},
    this.fill = 'none',
    this.stroke = 'none',
    this.strokeWidth = 1,
    this.slice = false,
  });

  final String markup;
  final Size viewBox;
  final Color color;
  final Map<String, Color> vars;

  /// Defaults inherited by every shape.
  final String fill;
  final String stroke;
  final double strokeWidth;

  /// `preserveAspectRatio="xMidYMax slice"`; otherwise the box is stretched to fit.
  final bool slice;

  static final _cache = <String, List<_Op>>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (slice) {
      final s = math.max(
        size.width / viewBox.width,
        size.height / viewBox.height,
      );
      canvas.clipRect(Offset.zero & size);
      canvas.translate(
        (size.width - viewBox.width * s) / 2,
        size.height - viewBox.height * s,
      );
      canvas.scale(s);
    } else {
      canvas.scale(size.width / viewBox.width, size.height / viewBox.height);
    }
    _run(canvas, _cache[markup] ??= _parse(markup));
    canvas.restore();
  }

  void _run(Canvas canvas, List<_Op> ops) {
    final stack = <_Style>[_Style(fill, stroke, strokeWidth)];
    for (final op in ops) {
      if (op.close) {
        stack.removeLast();
        canvas.restore();
        continue;
      }
      final a = op.attrs;
      final opacity = double.parse(a['opacity'] ?? '1');
      final style = _Style(
        a['fill'] ?? stack.last.fill,
        a['stroke'] ?? stack.last.stroke,
        double.parse(a['stroke-width'] ?? '${stack.last.width}'),
      );
      if (op.path == null) {
        if (opacity < 1) {
          canvas.saveLayer(
            null,
            Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
          );
        } else {
          canvas.save();
        }
        _transform(canvas, a['transform']);
        stack.add(style);
        continue;
      }
      canvas.save();
      _transform(canvas, a['transform']);
      final f = _color(style.fill), s = _color(style.stroke);
      if (f != null) {
        canvas.drawPath(
          op.path!,
          Paint()..color = f.withValues(alpha: f.a * opacity),
        );
      }
      if (s != null) {
        canvas.drawPath(
          op.path!,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = style.width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = s.withValues(alpha: s.a * opacity),
        );
      }
      canvas.restore();
    }
  }

  Color? _color(String v) {
    if (v == 'none') return null;
    if (v == 'currentColor') return color;
    if (v == '#fff') return const Color(0xFFFFFFFF);
    return vars[v.substring(6, v.length - 1)]!; // var(--name)
  }

  static void _transform(Canvas canvas, String? t) {
    if (t == null) return;
    for (final m in RegExp(r'(\w+)\(([^)]*)\)').allMatches(t)) {
      final n = _numbers(m[2]!);
      m[1] == 'translate' ? canvas.translate(n[0], n[1]) : canvas.scale(n[0]);
    }
  }

  static List<_Op> _parse(String markup) => [
    for (final m in RegExp(r'<(/?)(\w+)([^>]*?)/?>').allMatches(markup))
      if (m[1] == '/')
        const _Op.close()
      else
        _op(m[2]!, {
          for (final a in RegExp(r'([\w-]+)="([^"]*)"').allMatches(m[3]!))
            a[1]!: a[2]!,
        }),
  ];

  static _Op _op(String tag, Map<String, String> a) {
    double n(String k) => double.parse(a[k] ?? '0');
    Path oval(double rx, double ry) => Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(n('cx'), n('cy')),
          width: rx * 2,
          height: ry * 2,
        ),
      );
    return _Op(a, switch (tag) {
      'path' => svgPath(a['d']!),
      'circle' => oval(n('r'), n('r')),
      'ellipse' => oval(n('rx'), n('ry')),
      'rect' =>
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')),
            Radius.circular(n('rx')),
          ),
        ),
      _ => null, // g
    });
  }

  static List<double> _numbers(String s) => [
    for (final m in RegExp(r'-?(?:\d+\.?\d*|\.\d+)').allMatches(s))
      double.parse(m[0]!),
  ];

  @override
  bool shouldRepaint(SvgPainter old) =>
      old.markup != markup || old.color != color || old.vars != vars;
}

class _Style {
  const _Style(this.fill, this.stroke, this.width);
  final String fill;
  final String stroke;
  final double width;
}

class _Op {
  const _Op(this.attrs, this.path) : close = false;
  const _Op.close() : attrs = const {}, path = null, close = true;
  final Map<String, String> attrs;
  final Path? path;
  final bool close;
}

/// Parses SVG path data (M L H V C S A Z, absolute and relative).
Path svgPath(String d) {
  final p = Path();
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0; // current point, subpath start
  var cx = 0.0, cy = 0.0; // last control point, for S
  for (final m in RegExp('([a-zA-Z])([^a-zA-Z]*)').allMatches(d)) {
    var cmd = m[1]!;
    final rel = cmd == cmd.toLowerCase();
    final n = SvgPainter._numbers(m[2]!);
    var i = 0;
    double ax(double v) => rel ? x + v : v;
    double ay(double v) => rel ? y + v : v;
    do {
      switch (cmd.toUpperCase()) {
        case 'M':
          final nx = ax(n[i]), ny = ay(n[i + 1]);
          p.moveTo(nx, ny);
          x = sx = nx;
          y = sy = ny;
          i += 2;
          cmd = rel ? 'l' : 'L'; // further pairs are lines
        case 'L':
          final nx = ax(n[i]), ny = ay(n[i + 1]);
          p.lineTo(nx, ny);
          x = nx;
          y = ny;
          i += 2;
        case 'H':
          x = ax(n[i++]);
          p.lineTo(x, y);
        case 'V':
          y = ay(n[i++]);
          p.lineTo(x, y);
        case 'C' || 'S':
          final smooth = cmd.toUpperCase() == 'S';
          final x1 = smooth ? 2 * x - cx : ax(n[i]);
          final y1 = smooth ? 2 * y - cy : ay(n[i + 1]);
          if (!smooth) i += 2;
          final x2 = ax(n[i]), y2 = ay(n[i + 1]);
          final nx = ax(n[i + 2]), ny = ay(n[i + 3]);
          p.cubicTo(x1, y1, x2, y2, nx, ny);
          cx = x2;
          cy = y2;
          x = nx;
          y = ny;
          i += 4;
          continue;
        case 'A':
          final nx = ax(n[i + 5]), ny = ay(n[i + 6]);
          p.arcToPoint(
            Offset(nx, ny),
            radius: Radius.elliptical(n[i], n[i + 1]),
            rotation: n[i + 2],
            largeArc: n[i + 3] == 1,
            clockwise: n[i + 4] == 1,
          );
          x = nx;
          y = ny;
          i += 7;
        case 'Z':
          p.close();
          x = sx;
          y = sy;
      }
      cx = x;
      cy = y;
    } while (i < n.length);
  }
  return p;
}
