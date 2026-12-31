import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'svg.dart';

String _tree(num x, num y, num s, String c) =>
    '<g transform="translate($x $y) scale($s)">'
    '<path d="M-1.5 0h3v-22h-3z" fill="var(--near)"/>'
    '<path d="M0-58c14 4 18 17 13 27-4 9-22 9-26 0-5-10-1-23 13-27z" fill="var(--$c)"/></g>';

const _homeRow =
    '<g fill="var(--mid)"><path d="M0 240v-78h54v-20h62v98zM150 240V120h70v120zM262 240v-96h58v-18h70v114z"/>'
    '<path d="M128 240V84l7-16 7 16v156zM123 112h24v5h-24z"/><path d="M172 120v-12h20v12zM340 126v-11h18v11z"/></g>'
    '<g fill="var(--near)"><path d="M0 240v-34h390v34z"/>'
    '<path d="M36 240v-62h70v62zM216 240v-80h64v80zM330 240v-54h60v54z"/></g><g fill="var(--lit)">'
    '<path d="M48 190h12v14H48zM76 190h12v14H76zM230 174h11v14h-11zM254 174h11v14h-11zM230 200h11v14h-11zM166 138h9v12h-9zM190 138h9v12h-9zM190 164h9v12h-9zM346 200h12v13h-12zM70 160h9v10h-9zM284 162h9v11h-9z"/></g>';

/// Drawn pictures (390x240, copied from design/prototype/redesign/src/shared.js).
/// The theme recolours them through [AppColors.scene].
enum NScenes { homes, people, rings, dinner, river }

final _markup = <NScenes, String>{
  NScenes.homes:
      '<circle cx="92" cy="66" r="24" fill="var(--sun)"/>'
      '<path d="M0 170c90-44 150-20 220-26s110-32 170-24v120H0z" fill="var(--far)"/>$_homeRow${_tree(196, 232, 1.1, 'far')}${_tree(308, 236, .9, 'far')}',
  NScenes.people:
      '<path d="M0 180c100-30 260-30 390 0v60H0z" fill="var(--far)"/><g transform="translate(110 240) scale(0.9)">'
      '<path d="M-52 0c0-46 20-62 52-62s52 16 52 62z" fill="var(--mid)"/>'
      '<circle cy="-92" r="27" fill="var(--sc2)"/></g><g transform="translate(280 240) scale(0.9)">'
      '<path d="M-52 0c0-46 20-62 52-62s52 16 52 62z" fill="var(--mid)"/>'
      '<circle cy="-92" r="27" fill="var(--sc2)"/></g><g transform="translate(195 240) scale(1.15)">'
      '<path d="M-52 0c0-46 20-62 52-62s52 16 52 62z" fill="var(--near)"/>'
      '<circle cy="-92" r="27" fill="var(--sun)"/></g>',
  NScenes.rings:
      '<path d="M0 0h390v240H0z" fill="var(--far)" opacity=".35"/>'
      '<g stroke="var(--sc2)" stroke-width="9" fill="none" opacity=".75">'
      '<path d="M-10 70 400 130M90-10l40 260M280-10 230 250M-10 190l410-30M170-10l200 260"/></g>'
      '<path d="M-10 214c90-20 130 10 200 0s120-40 210-24v60H-10z" fill="var(--water)"/><g fill="var(--near)">'
      '<circle cx="195" cy="120" r="96" opacity=".14"/><circle cx="195" cy="120" r="62" opacity=".18"/>'
      '<circle cx="195" cy="120" r="30" opacity=".25"/></g>'
      '<circle cx="195" cy="120" r="10" fill="var(--sun)" stroke="#fff" stroke-width="4"/>',
  NScenes.dinner:
      '<g transform="translate(0 -12)" opacity=".7">$_homeRow</g>'
      '<path d="M-6 34C60 84 130 84 196 40c66 44 136 44 200-8" fill="none" stroke="var(--near)" stroke-width="2"/>'
      '<g fill="var(--lit)"><circle cx="30" cy="63" r="5"/><circle cx="64" cy="75" r="5"/>'
      '<circle cx="100" cy="79" r="5"/><circle cx="136" cy="73" r="5"/><circle cx="168" cy="59" r="5"/>'
      '<circle cx="226" cy="61" r="5"/><circle cx="260" cy="74" r="5"/><circle cx="296" cy="78" r="5"/>'
      '<circle cx="332" cy="70" r="5"/><circle cx="362" cy="54" r="5"/></g>'
      '<path d="M30 192h330l24 48H6z" fill="var(--sc2)"/>'
      '<path d="M30 192h330l3 7H27z" fill="var(--sun)" opacity=".5"/><g fill="var(--near)" opacity=".85">'
      '<ellipse cx="70" cy="212" rx="19" ry="6"/><ellipse cx="140" cy="212" rx="19" ry="6"/>'
      '<ellipse cx="210" cy="212" rx="19" ry="6"/><ellipse cx="280" cy="212" rx="19" ry="6"/>'
      '<ellipse cx="336" cy="212" rx="19" ry="6"/></g><g fill="var(--lit)"><path d="M102 204h6v-14h-6z"/>'
      '<path d="M172 204h6v-14h-6z"/><path d="M243 204h6v-14h-6z"/><path d="M307 204h6v-14h-6z"/></g>',
  NScenes.river:
      '<circle cx="286" cy="76" r="30" fill="var(--sun)"/>'
      '<path d="M0 130c60-36 110-30 160-8s120 26 230-22v140H0z" fill="var(--far)"/>'
      '<path d="M0 160c80-26 150-6 210 4s120 0 180-22v98H0z" fill="var(--mid)"/>'
      '<path d="M210 158c-50 14-10 24-60 36s-60 24-70 46h170c0-22 6-34 0-48s-40-16-14-34z" fill="var(--water)"/>'
      '<path d="M0 240v-34c40-6 70 6 76 34zM264 240c0-32 50-44 126-42v42z" fill="var(--near)"/>${_tree(40, 214, 1.1, 'mid')}${_tree(330, 206, 1.3, 'mid')}${_tree(364, 214, .9, 'far')}${_tree(82, 176, .6, 'near')}',
};

/// Fills its parent with a scene over the sky gradient.
class NScene extends StatelessWidget {
  const NScene(this.scene, {super.key});

  final NScenes scene;

  @override
  Widget build(BuildContext context) {
    final vars = context.colors.scene;
    return CustomPaint(
      size: Size.infinite,
      painter: _GradientPainter(vars['sc1']!, vars['sc2']!),
      foregroundPainter: _painter(_markup[scene]!, vars),
    );
  }
}

SvgPainter _painter(String markup, Map<String, Color> vars) =>
    SvgPainter(markup, viewBox: const Size(390, 240), vars: vars, slice: true);

/// The town behind every tab: the homes scene without its sun or sky, at 80 %.
class NTown extends StatelessWidget {
  const NTown({super.key});

  static final _town = _markup[NScenes.homes]!.replaceFirst(
    RegExp('<circle[^>]*>'),
    '',
  );

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Opacity(
      opacity: .8,
      child: CustomPaint(
        size: const Size(double.infinity, 330),
        painter: _painter(_town, context.colors.scene),
      ),
    ),
  );
}

/// Scene sky: the design's gradient spans y -200..240 of the 390x240 drawing.
class _GradientPainter extends CustomPainter {
  const _GradientPainter(this.top, this.bottom);

  final Color top;
  final Color bottom;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 390 > size.height / 240
        ? size.width / 390
        : size.height / 240;
    final full = Rect.fromLTRB(
      0,
      size.height - 440 * s,
      size.width,
      size.height,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(full),
    );
  }

  @override
  bool shouldRepaint(_GradientPainter old) =>
      old.top != top || old.bottom != bottom;
}
