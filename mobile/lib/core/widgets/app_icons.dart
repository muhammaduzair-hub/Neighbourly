import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'svg.dart';

/// Line icons of the design (24x24 viewBox, copied from
/// design/prototype/redesign/src/shared.js).
enum NIcons {
  pin(
    '<path d="M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0C18.5 15.4 12 21 12 21z"/><circle cx="12" cy="10" r="2.3"/>',
  ),
  search('<circle cx="11" cy="11" r="6.5"/><path d="m16 16 4.5 4.5"/>'),
  chat(
    '<path d="M20.5 11.5a8 8 0 0 1-11.7 7.1L4 20l1.4-4.5a8 8 0 1 1 15.1-4z"/>',
  ),
  bell(
    '<path d="M6 10a6 6 0 1 1 12 0c0 5 2 6.5 2 6.5H4S6 15 6 10z"/><path d="M10 20a2.2 2.2 0 0 0 4 0"/>',
  ),
  belloff(
    '<path d="M6 10a6 6 0 0 1 9.5-4.9M18 10c0 5 2 6.5 2 6.5H9M10 20a2.2 2.2 0 0 0 4 0M4 4l16 16"/>',
  ),
  cal(
    '<rect x="4" y="5.5" width="16" height="15" rx="2.5"/><path d="M4 10h16M8.5 3v4M15.5 3v4"/>',
  ),
  block('<circle cx="12" cy="12" r="8.5"/><path d="m6 6 12 12"/>'),
  tools('<path d="M3.5 9h17v10.5h-17zM8.5 9V5.5h7V9M3.5 13.5h17M12 12v3"/>'),
  wrench(
    '<path d="M14.5 6.5a4.5 4.5 0 0 1 5.8-1.2l-3 3 1 2.4 2.4 1 .2-.2a4.5 4.5 0 0 1-6.4 3.7L8 21.7 4.3 18l6.5-6.5a4.5 4.5 0 0 1 3.7-5z" transform="translate(-.5 -1.5)"/>',
  ),
  camera(
    '<path d="M4 8h3.5L9 5.5h6L16.5 8H20v11H4z"/><circle cx="12" cy="13" r="3.5"/>',
  ),
  x('<path d="m6 6 12 12M18 6 6 18"/>'),
  flag('<path d="M6 21V4h11l-2 4 2 4H6"/>'),
  dots('<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3"/>'),
  receipt('<path d="M6 3.5h12V21l-3-2-3 2-3-2-3 2zM9.5 8.5h5M9.5 12.5h5"/>'),
  hands(
    '<path d="M12 20s-7.5-4.5-7.5-10A4 4 0 0 1 12 7.5 4 4 0 0 1 19.5 10c0 5.5-7.5 10-7.5 10z"/><path d="M8.5 12.5 11 15l4.5-4.5"/>',
  ),
  face(
    '<circle cx="12" cy="12" r="8.5"/><path d="M8.5 14.5a4.5 4.5 0 0 0 7 0M9 10h.01M15 10h.01"/>',
  ),
  trash('<path d="M4.5 7h15M9 7V4.5h6V7M6.5 7l1 13h9l1-13"/>'),
  folder('<path d="M3.5 6h6l2 2.5h9V19h-17z"/>'),
  link(
    '<path d="M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
  ),
  save('<path d="M6.5 4h11v16.5L12 16.5l-5.5 4z"/>'),
  wave('<path d="M20 12a8 8 0 1 1-2.5-5.8M20 4v4.5h-4.5"/>'),
  house('<path d="M4 10.5 12 4l8 6.5V20H4zM10 20v-5h4v5"/>'),
  down('<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>'),
  pen('<path d="m4.5 19.5 1-4L16 5l3 3L8.5 18.5zM14 7l3 3"/>'),
  theme(
    '<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16z" fill="currentColor"/>',
  ),
  out('<path d="M14 4.5H5v15h9M10 12h10.5M17 8.5l3.5 3.5-3.5 3.5"/>'),
  share('<path d="M12 15V3.5M8 7l4-3.5L16 7M6 11H4.5v9.5h15V11H18"/>'),
  left('<path d="m14.5 5-7 7 7 7"/>'),
  right('<path d="m9.5 5 7 7-7 7"/>'),
  check('<path d="m5 12.5 4.5 4.5L19 7.5"/>'),
  heart(
    '<path d="M12 20s-7.5-4.7-7.5-10.3A4.2 4.2 0 0 1 12 7.3a4.2 4.2 0 0 1 7.5 2.4C19.5 15.3 12 20 12 20z"/>',
  ),
  plus('<path d="M12 5v14M5 12h14"/>'),
  star(
    '<path d="m12 3.5 2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.9l-5.2 2.8 1-5.9L3.5 9.7l5.9-.8z"/>',
  ),
  bolt('<path d="M13 3 5.5 13.5H11L10 21l8-11h-5.5z"/>'),
  book(
    '<path d="M12 6.5C10 5 7 4.5 4 5v13.5c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5zM12 6.5V20"/>',
  ),
  chef(
    '<path d="M7 13.5a4 4 0 1 1 1.5-7.3 4 4 0 0 1 7 0A4 4 0 1 1 17 13.5V20H7zM7 16.5h10"/>',
  ),
  drop('<path d="M12 3.5s6 6.3 6 10.7a6 6 0 0 1-12 0C6 9.8 12 3.5 12 3.5z"/>'),
  broom('<path d="M14.5 9.5 20 4M9 9l6 6-4.5 5.5L3.5 13.5zM7 14l3 3"/>'),
  sofa('<path d="M5 11V7.5h14V11M3.5 11h3v4h11v-4h3v7h-17zM6 18v2M18 18v2"/>'),
  paw(
    '<path d="M12 12c3 0 5 3 5 5s-2 2.5-5 2.5S7 19 7 17s2-5 5-5zM6 9.5v1M10 6v1.5M14 6v1.5M18 9.5v1" stroke-width="2.2"/>',
  );

  const NIcons(this.markup);
  final String markup;
}

/// Tab bar icons. `class="fillable"` shapes get a light tint when selected.
enum NTabIcons {
  home(
    '<path fill="var(--tint)" d="M4 10.2 12 4l8 6.2V19a1.5 1.5 0 0 1-1.5 1.5H15v-5.5h-6V20.5H5.5A1.5 1.5 0 0 1 4 19z"/>',
  ),
  explore(
    '<circle cx="12" cy="12" r="8.5" fill="var(--tint)"/><path d="m15.2 8.8-1.9 4.5-4.5 1.9 1.9-4.5z"/>',
  ),
  create(
    '<rect x="3.5" y="3.5" width="17" height="17" rx="5.5"/><path d="M12 8.2v7.6M8.2 12h7.6"/>',
  ),
  messages(
    '<path fill="var(--tint)" d="M5 4.5h14A1.5 1.5 0 0 1 20.5 6v9.5A1.5 1.5 0 0 1 19 17H10l-4.5 3.5V17H5A1.5 1.5 0 0 1 3.5 15.5V6A1.5 1.5 0 0 1 5 4.5z"/>',
  ),
  profile(
    '<circle cx="12" cy="8.2" r="4" fill="var(--tint)"/><path d="M4.5 20.5c.9-3.6 3.9-5.7 7.5-5.7s6.6 2.1 7.5 5.7"/>',
  );

  const NTabIcons(this.markup);
  final String markup;
}

class NIcon extends StatelessWidget {
  const NIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color,
    this.filled = false,
  });

  final NIcons icon;
  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: SvgPainter(
      icon.markup,
      viewBox: const Size.square(24),
      color: color ?? context.colors.text,
      fill: filled ? 'currentColor' : 'none',
      stroke: filled ? 'none' : 'currentColor',
      strokeWidth: 1.7,
    ),
  );
}

class NTabIcon extends StatelessWidget {
  const NTabIcon(
    this.icon, {
    super.key,
    required this.color,
    required this.selected,
  });

  final NTabIcons icon;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(24),
    painter: SvgPainter(
      icon.markup,
      viewBox: const Size.square(24),
      color: color,
      vars: {'tint': color.withValues(alpha: selected ? .16 : 0)},
      stroke: 'currentColor',
      strokeWidth: 2,
    ),
  );
}
