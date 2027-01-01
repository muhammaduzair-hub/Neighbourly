import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/text.dart';
import '../../l10n/l10n.dart';
import '../../features/events/data/event_repository.dart' show EventPerson;
import '../data/failure.dart';
import '../data/photos.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'glass.dart';
import 'scenes.dart';

export '../../l10n/l10n.dart';
export '../theme/app_colors.dart' show AppColors, AppColorsX;
export '../theme/app_theme.dart' show figtree;
export 'app_icons.dart' show NIcon, NIcons;
export 'glass.dart';

/// Shared controls of the Glass Sky design. Colours come from the theme.

/// Round 44 px glass button (header actions, back).
class NIconButton extends StatelessWidget {
  const NIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final NIcons icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Press(
        onTap: onPressed,
        scale: .94,
        radius: 22,
        child: Glass(
          radius: 22,
          raised: true,
          blur: 18,
          child: SizedBox.square(
            dimension: 42,
            child: Center(child: NIcon(icon)),
          ),
        ),
      ),
    );
  }
}

/// Header control that flips light and dark theme.
class NThemeToggle extends StatelessWidget {
  const NThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return NIconButton(
      icon: NIcons.theme,
      tooltip: context.l10n.toggleTheme,
      onPressed: () =>
          _revealTheme(context, dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

/// Prototype `revealTheme`: a circle in the new background grows out of the
/// toggle over 600 ms; the theme switches at 320 ms while it covers the screen.
void _revealTheme(BuildContext context, ThemeMode next) {
  if (MediaQuery.disableAnimationsOf(context)) {
    themeMode.value = next;
    return;
  }
  final box = context.findRenderObject()! as RenderBox;
  final center = box.localToGlobal(box.size.center(Offset.zero));
  // Prototype reveal fills: #121719 for dark, #FAFAF7 for light.
  final color = next == ThemeMode.dark
      ? const Color(0xFF121719)
      : const Color(0xFFFAFAF7);
  OverlayEntry? entry;
  entry = OverlayEntry(
    builder: (_) => _ThemeReveal(
      center: center,
      color: color,
      onSwitch: () => themeMode.value = next,
      onDone: () => entry?.remove(),
    ),
  );
  Overlay.of(context).insert(entry);
}

class _ThemeReveal extends StatefulWidget {
  const _ThemeReveal({
    required this.center,
    required this.color,
    required this.onSwitch,
    required this.onDone,
  });

  final Offset center;
  final Color color;
  final VoidCallback onSwitch;
  final VoidCallback onDone;

  @override
  State<_ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealState extends State<_ThemeReveal>
    with SingleTickerProviderStateMixin {
  static const _ease = Cubic(0.2, 0.8, 0.2, 1);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  Timer? _switch;

  @override
  void initState() {
    super.initState();
    _switch = Timer(const Duration(milliseconds: 320), widget.onSwitch);
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _switch?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: _CirclePainter(
            center: widget.center,
            // 24 px circle scaled to 70x (prototype `.reveal.grow`).
            radius: 12 * (1 + 69 * _ease.transform(_c.value)),
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _CirclePainter extends CustomPainter {
  const _CirclePainter({
    required this.center,
    required this.radius,
    required this.color,
  });

  final Offset center;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(center, radius, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CirclePainter old) =>
      old.center != center || old.radius != radius || old.color != color;
}

/// Frosted card, the base surface of every list and form group.
class NCard extends StatelessWidget {
  const NCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.gap = 14,
    this.blur = 18,
    this.border,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  /// Space below the card.
  final double gap;
  final double blur;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final card = Glass(
      padding: padding,
      edge: AppColors.cardEdge,
      blur: blur,
      border: border,
      child: SizedBox(width: double.infinity, child: child),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: onTap == null ? card : Press(onTap: onTap, child: card),
    );
  }
}

/// Glass chip; [selected] fills it with the primary colour.
class NChip extends StatelessWidget {
  const NChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Press(
        onTap: onTap,
        scale: .97,
        radius: 20,
        child: Glass(
          radius: 999,
          raised: true,
          blur: selected ? 0 : 18,
          fill: selected ? c.primary : null,
          border: selected ? Colors.transparent : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 22),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: figtree(14, color: selected ? c.onPrimary : c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chips on one line that scrolls sideways.
class NChipRow extends StatelessWidget {
  const NChipRow({super.key, required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none, // keeps the shadows whole
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(spacing: 8, children: chips),
  );
}

/// Glass circle with initials.
class NAvatar extends StatelessWidget {
  const NAvatar({
    super.key,
    required this.initials,
    this.photo,
    this.size = 38,
    this.stacked = false,
  });

  final String initials;

  /// Path of the picture. The initials show until it is there.
  final String? photo;
  final double size;

  /// Overlapping participant avatars have a thicker, softer rim.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rim = stacked ? 2.0 : 1.0;
    return Glass(
      radius: size / 2,
      gradient: c.avatar,
      border: stacked ? c.surface : c.line,
      borderWidth: rim,
      child: SizedBox.square(
        dimension: size - rim * 2,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Text(
                initials,
                // The circle does not grow, and the name is next to it.
                textScaler: TextScaler.noScaling,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: figtree(
                  size >= 38
                      ? 14
                      : size >= 34
                      ? 12
                      : 11,
                  w: 700,
                  color: c.text,
                ),
              ),
            ),
            if (photo != null)
              ClipOval(
                child: Image(
                  image: StoredPhoto(photo!),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Overlapping 32 px participant avatars.
class NAvatarStack extends StatelessWidget {
  const NAvatarStack(this.people, {super.key, this.overlap = 8});

  /// Shows the first five.
  final List<EventPerson> people;
  final double overlap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.someParticipants,
    child: SizedBox(
      width: people.isEmpty
          ? 0
          : 32 + (32 - overlap) * (math.min(people.length, 5) - 1),
      height: 32,
      child: Stack(
        children: [
          for (final (i, p) in people.take(5).indexed)
            Positioned(
              left: (32 - overlap) * i,
              child: NAvatar(
                initials: initialsOf(p.name),
                photo: p.avatar,
                size: 32,
                stacked: true,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Small label pill (rating, status, category).
class NPill extends StatelessWidget {
  const NPill(
    this.label, {
    super.key,
    this.fill,
    this.color,
    this.star = false,
  });

  final String label;
  final Color? fill;
  final Color? color;
  final bool star;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: fill ?? c.primarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (star) ...[
            const NIcon(NIcons.star, size: 15.6, filled: true),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            softWrap: false,
            style: figtree(12, w: 600, color: color ?? c.text),
          ),
        ],
      ),
    );
  }
}

enum NButtonKind { primary, ghost, danger }

/// Pill button. Full width unless [expand] is off; [small] is the 44 px variant.
class NButton extends StatelessWidget {
  const NButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = NButtonKind.primary,
    this.small = false,
    this.dense = false,
    this.expand = true,
    this.busy = false,
  });

  const NButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.small = false,
    this.dense = false,
    this.expand = true,
  }) : kind = NButtonKind.ghost,
       busy = false;

  const NButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  }) : kind = NButtonKind.danger,
       small = false,
       dense = false,
       expand = true;

  final String label;
  final VoidCallback? onPressed;
  final NButtonKind kind;
  final bool small;

  /// 14 px label at full height, for button pairs inside cards.
  final bool dense;
  final bool expand;

  /// Shows a spinner next to the label and ignores taps.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onPressed = busy ? null : this.onPressed;
    final primary = kind == NButtonKind.primary;
    final rim = primary ? 0.0 : 1.0;
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: figtree(
        small || dense ? 14 : 15,
        w: 600,
        color: switch (kind) {
          NButtonKind.primary => c.onPrimary,
          NButtonKind.ghost => c.text,
          NButtonKind.danger => c.danger,
        },
      ),
    );
    return Opacity(
      opacity: onPressed == null && !busy ? .45 : 1,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        child: Press(
          onTap: onPressed,
          scale: .97,
          radius: 26,
          child: Glass(
            radius: 99,
            fill: primary ? c.primary : null,
            borderWidth: rim,
            raised: !primary,
            edge: const Color(0x59FFFFFF),
            shadow: const BoxShadow(
              color: Color.fromRGBO(11, 60, 76, .2),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: small ? 16 : (expand ? 18 : 22),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (small ? 44 : 52) - rim * 2,
              ),
              child: Center(
                widthFactor: expand && !small ? null : 1,
                heightFactor: 1,
                child: busy
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [
                          SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: text.style!.color,
                            ),
                          ),
                          Flexible(child: text),
                        ],
                      )
                    : dense
                    // Pairs and threes share a line.
                    ? FittedBox(fit: BoxFit.scaleDown, child: text)
                    : text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text-only action in the primary colour, 44 px tall.
class NLink extends StatelessWidget {
  const NLink(this.label, {super.key, required this.onTap, this.muted = false});

  final String label;
  final VoidCallback? onTap;

  /// Secondary actions: regular weight, muted colour.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: figtree(
                14,
                w: muted ? 400 : 600,
                color: muted ? c.muted : c.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// On/off switch, 48x28 in a touch area of 48x44.
class NToggle extends StatelessWidget {
  const NToggle({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 48,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: Duration(milliseconds: still ? 0 : 200),
              height: 28,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value ? c.primary : c.field,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedAlign(
                duration: Duration(milliseconds: still ? 0 : 250),
                curve: const Cubic(.2, .8, .2, 1),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: 22),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label on the left, [NToggle] on the right, hairline below.
class NSwitchRow extends StatelessWidget {
  const NSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.note,
    this.detail,
    this.divider = true,
    this.vertical = 14,
    this.bold = false,
    this.size = 15,
  });

  final String label;

  /// Small second line.
  final String? note;

  /// Small text before the toggle.
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool divider;
  final double vertical;
  final bool bold;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mini = figtree(12, color: c.muted, tabular: true);
    return Container(
      // As high as the drawn switch needs; its touch area reaches into the
      // space above and below.
      constraints: BoxConstraints(minHeight: 28 + 2 * vertical),
      decoration: divider ? hairlineBelow(c.field) : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 12,
        children: [
          Flexible(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: vertical),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: figtree(size, w: bold ? 600 : 400, color: c.text),
                  ),
                  if (note != null)
                    Text(note!, style: mini.copyWith(height: 19 / 12)),
                ],
              ),
            ),
          ),
          if (detail != null) Text(detail!, style: mini),
          NToggle(value: value, onChanged: onChanged, label: label),
        ],
      ),
    );
  }
}

/// `border-bottom: .5px`: one device pixel on high-density screens.
BoxDecoration hairlineBelow(Color color, [double width = .5]) => BoxDecoration(
  border: Border(
    bottom: BorderSide(color: color, width: width),
  ),
);

/// Segmented control with a pill that slides under the selected option.
class NSegControl extends StatelessWidget {
  const NSegControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.gap = 14,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = options.length;
    return Glass(
      margin: EdgeInsets.only(bottom: gap),
      padding: const EdgeInsets.all(4),
      radius: 99,
      raised: true,
      child: SizedBox(
        height: 44,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 420,
              ),
              curve: const Cubic(.34, 1.56, .64, 1),
              alignment: Alignment(n == 1 ? 0 : selected / (n - 1) * 2 - 1, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                child: Glass(
                  radius: 99,
                  borderWidth: 0,
                  fill: c.segIndicator,
                  shadow: const BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, .12),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == selected,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => onChanged(i),
                        // Large text grows until the tab is full.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              options[i],
                              style: figtree(
                                14,
                                w: 600,
                                color: i == selected ? c.text : c.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small bold label above a form control.
class NLabel extends StatelessWidget {
  const NLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: figtree(13, w: 600, color: context.colors.muted)),
  );
}

/// Small explanatory line; [count] is right-aligned on the same line.
class NHint extends StatelessWidget {
  const NHint(this.text, {super.key, this.count, this.top = 6});

  final String text;
  final String? count;
  final double top;

  @override
  Widget build(BuildContext context) {
    final style = figtree(12, lh: 1.4, color: context.colors.muted);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(text, style: style)),
          if (count != null) Text(count!, style: style),
        ],
      ),
    );
  }
}

/// Labelled form row with 16 px below it.
class NFormRow extends StatelessWidget {
  const NFormRow({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [NLabel(label), child, if (hint != null) NHint(hint!)],
    ),
  );
}

/// Keeps a text within what the database takes. It counts code points, and
/// Flutter's own limit counts a whole emoji as one.
class _MaxLength extends TextInputFormatter {
  const _MaxLength(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    // As Flutter does: some keyboards must finish a word before it is cut.
    if (newValue.composing.isValid &&
        !newValue.composing.isCollapsed &&
        LengthLimitingTextInputFormatter.getDefaultMaxLengthEnforcement() ==
            MaxLengthEnforcement.truncateAfterCompositionEnds) {
      return newValue;
    }
    // Typing into a full text must not push out its end.
    if (oldValue.text.runes.length == max && oldValue.selection.isCollapsed) {
      return oldValue;
    }
    var left = max;
    final text = newValue.text.characters
        .takeWhile((c) => (left -= c.runes.length) >= 0)
        .toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: newValue.selection.end.clamp(0, text.length),
      ),
    );
  }
}

/// Labelled text field.
class NField extends StatefulWidget {
  const NField({
    super.key,
    required this.label,
    this.hint,
    this.help,
    this.maxLength,
    this.showCount = false,
    this.obscure = false,
    this.enabled = true,
    this.controller,
    this.multiline = false,
    this.action,
    this.keyboardType,
    this.onChanged,
    this.below,
  });

  final String label;

  /// Placeholder inside the field.
  final String? hint;

  /// Explanatory line under the field.
  final String? help;
  final int? maxLength;
  final bool showCount;
  final bool obscure;
  final bool enabled;
  final TextEditingController? controller;
  final bool multiline;

  /// Keyboard return key: `next` moves focus to the following field,
  /// `done` dismisses the keyboard on the last field.
  final TextInputAction? action;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  /// Extra content under the field (the password meter).
  final Widget? below;

  @override
  State<NField> createState() => _NFieldState();
}

class _NFieldState extends State<NField> {
  /// Password fields start hidden; "Show" reveals the text.
  late bool _hidden = widget.obscure;
  TextEditingController? _own;
  TextEditingController get _text =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  /// In the field and not over it, so the text ends before it.
  Widget _showButton(AppColors c) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => setState(() => _hidden = !_hidden),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            widthFactor: 1,
            child: Text(
              _hidden ? context.l10n.show : context.l10n.hide,
              semanticsLabel: _hidden
                  ? context.l10n.showPassword
                  : context.l10n.hidePassword,
              style: figtree(13, w: 600, color: c.primary),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget field = TextField(
      controller: _text,
      enabled: widget.enabled,
      obscureText: _hidden,
      keyboardType: widget.multiline
          ? TextInputType.multiline
          : widget.keyboardType,
      textInputAction: widget.action,
      maxLines: widget.multiline ? null : 1,
      expands: widget.multiline,
      textAlignVertical: widget.multiline ? TextAlignVertical.top : null,
      // The counter is drawn by the hint line instead.
      maxLength: widget.maxLength,
      inputFormatters: [
        if (widget.maxLength != null) _MaxLength(widget.maxLength!),
      ],
      buildCounter: (
        _, {
        required currentLength,
        required isFocused,
        maxLength,
      }) => null,
      style: figtree(15, color: c.text),
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintMaxLines: widget.multiline ? 3 : 1,
        suffixIcon: widget.obscure ? _showButton(c) : null,
        suffixIconConstraints: const BoxConstraints(),
      ),
    );
    if (widget.multiline) field = SizedBox(height: 110, child: field);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NLabel(widget.label),
          field,
          if (widget.multiline) const SizedBox(height: 4),
          if (widget.showCount)
            ValueListenableBuilder(
              valueListenable: _text,
              builder: (_, v, _) {
                final hint = NHint(
                  widget.help ?? '',
                  count: '${v.text.runes.length}/${widget.maxLength}',
                );
                // On its own the count shares a line with the next label, while
                // both fit.
                final large = MediaQuery.textScalerOf(context).scale(10) > 12;
                return widget.help != null || large
                    ? hint
                    : SizedBox(
                        height: 0,
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: double.infinity,
                          child: hint,
                        ),
                      );
              },
            )
          else if (widget.help != null)
            NHint(widget.help!),
          ?widget.below,
        ],
      ),
    );
  }
}

/// Field-shaped button for values picked elsewhere (category, date).
class NPickField extends StatelessWidget {
  const NPickField({
    super.key,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
  });

  final String? value;
  final String placeholder;
  final NIcons icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      onTap: onTap,
      radius: 12,
      child: Glass(
        radius: 12,
        border: c.field,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: figtree(15, color: c.text),
                ),
              ),
              icon == NIcons.right
                  ? RotatedBox(quarterTurns: 1, child: NIcon(icon, size: 16))
                  : NIcon(icon, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashed "add a photo" button.
class NPhotoAdd extends StatelessWidget {
  const NPhotoAdd({
    super.key,
    required this.label,
    this.icon = NIcons.camera,
    this.onTap,
    this.busy = false,
  });

  final String label;
  final NIcons icon;

  /// Says that photos come later when null.
  final VoidCallback? onTap;

  /// Shows a spinner and ignores taps.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press(
      onTap: busy
          ? null
          : onTap ?? () => toast(context, context.l10n.photoPickerSoon),
      radius: 12,
      child: Glass(
        radius: 12,
        dashed: true,
        border: c.field,
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              SizedBox.square(
                dimension: 19.5,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.primary,
                ),
              )
            else
              NIcon(icon, size: 19.5, color: c.primary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label, style: figtree(15, w: 600, color: c.primary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bordered choice buttons that wrap (visibility, pricing, price filter).
class NSegPick extends StatelessWidget {
  const NSegPick({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.labelOf,
  });

  final List<String> options;
  final String? selected;

  /// Text shown for an option; the option itself when null.
  final String Function(String option)? labelOf;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        // `flex: 1; min-width: 120px`: as many equal columns as fit, and a
        // short last row stretches.
        final perRow = ((box.maxWidth + 8) / 128).floor().clamp(
          1,
          options.length,
        );
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < options.length; i++)
              SizedBox(
                width: () {
                  final rowStart = i ~/ perRow * perRow;
                  final n = (options.length - rowStart).clamp(1, perRow);
                  return (box.maxWidth - 8 * (n - 1)) / n - .01;
                }(),
                child: Semantics(
                  selected: options[i] == selected,
                  button: true,
                  child: Press(
                    onTap: () => onChanged(options[i]),
                    radius: 12,
                    child: Glass(
                      radius: 12,
                      fill: options[i] == selected ? c.primarySoft : null,
                      border: options[i] == selected ? c.primary : c.field,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                      child: Center(
                        heightFactor: 1,
                        child: Text(
                          labelOf?.call(options[i]) ?? options[i],
                          style: figtree(
                            14,
                            w: 600,
                            color: options[i] == selected ? c.primary : c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// What is still missing before a form can be sent; filled when [ok].
class NNeed extends StatelessWidget {
  const NNeed(this.text, {super.key, this.ok = false, this.top = 4});

  final String text;
  final bool ok;
  final double top;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Glass(
        margin: EdgeInsets.only(top: top),
        radius: 12,
        fill: ok ? c.primary : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            text,
            style: figtree(13, color: ok ? c.onPrimary : c.text),
          ),
        ),
      ),
    );
  }
}

/// Status message inside a page. `**bold**` parts are emphasised.
class NAlert extends StatelessWidget {
  const NAlert(this.text, {super.key, this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      margin: const EdgeInsets.only(bottom: 12),
      radius: 12,
      fill: warn ? c.warnBg : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: SizedBox(
        width: double.infinity,
        child: Text.rich(
          boldParts(text),
          style: figtree(14, color: warn ? c.warnText : c.text),
        ),
      ),
    );
  }
}

TextSpan boldParts(String text) => TextSpan(
  children: [
    for (final (i, part) in text.split('**').indexed)
      TextSpan(
        text: part,
        style: i.isOdd
            ? const TextStyle(
                fontWeight: FontWeight.w700,
                fontVariations: [FontVariation('wght', 700)],
              )
            : null,
      ),
  ],
);

/// "**Name** text" row with a hairline below.
class NComment extends StatelessWidget {
  const NComment({
    super.key,
    required this.who,
    required this.text,
    this.onDelete,
  });

  final String who;
  final String text;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: hairlineBelow(c.field),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: who,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontVariations: [FontVariation('wght', 600)],
                    ),
                  ),
                  TextSpan(text: ' $text'),
                ],
              ),
              style: figtree(14, lh: 1.4, color: c.text),
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: context.l10n.deleteComment,
              icon: NIcon(NIcons.trash, size: 18, color: c.muted),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

/// Pill text field with a send button (comments, chat).
class NInlineInput extends StatefulWidget {
  const NInlineInput({
    super.key,
    required this.hint,
    required this.button,
    required this.onSend,
    this.disableWhenEmpty = false,
    this.maxLength = 300,
    this.vertical = 13,
    this.buttonPadding = 16,
  });

  final String hint;
  final String button;

  /// The text comes back into the field when this throws a [Failure].
  final FutureOr<void> Function(String text) onSend;
  final bool disableWhenEmpty;
  final int maxLength;
  final double vertical;
  final double buttonPadding;

  @override
  State<NInlineInput> createState() => _NInlineInputState();
}

class _NInlineInputState extends State<NInlineInput> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final v = _text.text.clean;
    if (v.isEmpty) return;
    _text.clear();
    try {
      await widget.onSend(v);
    } on Failure {
      if (mounted) _text.text = '$v ${_text.text}'.trim();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(99),
      borderSide: BorderSide(color: color, width: width),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        Expanded(
          child: TextField(
            controller: _text,
            maxLength: widget.maxLength,
            inputFormatters: [_MaxLength(widget.maxLength)],
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              maxLength,
            }) => null,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            style: figtree(15, color: c.text),
            decoration: InputDecoration(
              hintText: widget.hint,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 15,
                vertical: widget.vertical,
              ),
              enabledBorder: border(c.field, 1),
              focusedBorder: border(c.primary, 2),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, v, _) {
            final off = widget.disableWhenEmpty && v.text.clean.isEmpty;
            return Opacity(
              opacity: off ? .4 : 1,
              child: Press(
                onTap: off ? null : _send,
                scale: .97,
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.buttonPadding,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    widget.button,
                    style: figtree(13.3333, w: 600, color: c.onPrimary),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Avatar, name and one meta line.
class NPersonRow extends StatelessWidget {
  const NPersonRow({
    super.key,
    required this.initials,
    required this.name,
    required this.meta,
    this.photo,
    this.avatarSize = 38,
    this.trailing,
  });

  final String initials;
  final String name;
  final String meta;
  final String? photo;
  final double avatarSize;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => NBeside(
    align: CrossAxisAlignment.center,
    end: trailing,
    child: Row(
      spacing: 10,
      children: [
        NAvatar(initials: initials, photo: photo, size: avatarSize),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [NName(name), if (meta.isNotEmpty) NMeta(meta)],
          ),
        ),
      ],
    ),
  );
}

/// Whether text is so large for this phone that things no longer fit next to
/// each other. The smallest phone at normal size still counts as wide.
bool tightText(BuildContext context) =>
    MediaQuery.sizeOf(context).width <
    MediaQuery.textScalerOf(context).scale(10) * 26;

/// [child] with [end] next to it, or below it with [tightText].
class NBeside extends StatelessWidget {
  const NBeside({
    super.key,
    required this.child,
    required this.end,
    this.align = CrossAxisAlignment.start,
  });

  final Widget child;
  final Widget? end;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => tightText(context) && end != null
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [child, end!],
        )
      : Row(
          crossAxisAlignment: align,
          spacing: 10,
          children: [
            Expanded(child: child),
            ?end,
          ],
        );
}

/// 15 px semibold text (names, card titles).
class NName extends StatelessWidget {
  const NName(this.text, {super.key, this.size = 15});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: figtree(size, w: 600, color: context.colors.text));
}

/// 13 px muted text with tabular figures.
class NMeta extends StatelessWidget {
  const NMeta(this.text, {super.key, this.align, this.ellipsis = false});

  final String text;
  final TextAlign? align;
  final bool ellipsis;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    maxLines: ellipsis ? 1 : null,
    overflow: ellipsis ? TextOverflow.ellipsis : null,
    style: figtree(13, color: context.colors.muted, tabular: true),
  );
}

/// Icon and text on one line, as in the event details.
class NIconLine extends StatelessWidget {
  const NIconLine(this.icon, this.text, {super.key, this.strong = false});

  final NIcons icon;
  final String text;

  /// Name-sized text; otherwise meta-sized.
  final bool strong;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      NIcon(
        icon,
        size: strong ? 19.5 : 16.9,
        color: strong ? null : context.colors.muted,
      ),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: strong ? 1.3 : .8),
          child: strong ? NName(' $text') : NMeta(' $text'),
        ),
      ),
    ],
  );
}

/// 15 px body copy.
class NBody extends StatelessWidget {
  const NBody(this.text, {super.key, this.plain = false});

  final String text;

  /// Shows ** as typed, for text written by people.
  final bool plain;

  @override
  Widget build(BuildContext context) => Text.rich(
    plain ? TextSpan(text: text) : boldParts(text),
    style: figtree(15, lh: 1.45, color: context.colors.text),
  );
}

class NPicture extends StatelessWidget {
  const NPicture({
    super.key,
    required this.scene,
    required this.height,
    this.child,
  });

  final NScenes scene;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: ColoredBox(
            color: context.colors.scene['sc1']!,
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: Stack(
                  fit: StackFit.expand,
                  children: [NScene(scene), ?child],
                ),
              ),
            ),
          ),
        ),
        const IgnorePointer(
          child: Glass(
            radius: 28,
            fill: Colors.transparent,
            child: SizedBox.expand(),
          ),
        ),
      ],
    ),
  );
}

/// A photo someone shared. Cut to fill its box when [fit] is cover.
class NPhoto extends StatelessWidget {
  const NPhoto({
    super.key,
    required this.path,
    required this.label,
    this.fit = BoxFit.cover,
    this.radius = 12,
  });

  final String path;
  final String label;
  final BoxFit fit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: context.colors.primarySoft,
      child: const SizedBox(
        width: double.infinity,
        height: 160,
        child: Center(child: NIcon(NIcons.camera, size: 24)),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image(
        image: StoredPhoto(path),
        fit: fit,
        semanticLabel: label,
        frameBuilder: (_, child, frame, now) =>
            frame == null && !now ? empty : child,
        errorBuilder: (_, _, _) => empty,
      ),
    );
  }
}

/// All photos of an item: one as it is, more side by side to swipe through,
/// with a counter and dots. With [crop] they fill a 4:3 frame, for lists.
class NPhotos extends StatefulWidget {
  const NPhotos({
    super.key,
    required this.paths,
    required this.who,
    this.crop = false,
  });

  final List<String> paths;
  final String who;
  final bool crop;

  @override
  State<NPhotos> createState() => _NPhotosState();
}

class _NPhotosState extends State<NPhotos> {
  int _page = 0;

  Widget _photo(String path, {double radius = 12}) => NPhoto(
    path: path,
    label: context.l10n.photoBy(widget.who.split(' ').first),
    fit: widget.crop ? BoxFit.cover : BoxFit.contain,
    radius: radius,
  );

  /// The whole photo. A blurred copy fills what its shape leaves of the frame.
  Widget _whole(String path) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: 24,
            sigmaY: 24,
            tileMode: TileMode.mirror,
          ),
          child: NPhoto(path: path, label: '', radius: 0),
        ),
      ),
      _photo(path, radius: 0),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final paths = widget.paths;
    final count = paths.length;
    if (count == 1) {
      final photo = _photo(paths.single);
      return widget.crop
          ? AspectRatio(aspectRatio: 4 / 3, child: photo)
          : photo;
    }
    return Column(
      children: [
        AspectRatio(
          aspectRatio: widget.crop ? 4 / 3 : 4 / 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                PageView(
                  allowImplicitScrolling: true, // loads the next one early
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final path in paths)
                      widget.crop ? _photo(path, radius: 0) : _whole(path),
                  ],
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xB3000000),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          '${_page + 1}/$count',
                          semanticsLabel: context.l10n.photoOf(
                            _page + 1,
                            count,
                          ),
                          style: figtree(
                            13,
                            w: 600,
                            color: Colors.white,
                            tabular: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 5,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == _page ? c.primary : c.field,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Waiting for data from the server.
class NLoading extends StatelessWidget {
  const NLoading({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: context.colors.primary,
          semanticsLabel: context.l10n.loading,
        ),
      ),
    ),
  );
}

/// Empty state: one line and an optional action.
class NEmptyState extends StatelessWidget {
  const NEmptyState({super.key, required this.message, this.note, this.action});

  final String message;
  final String? note;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 48, 16, action == null ? 48 : 32),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: figtree(16, color: c.muted),
          ),
          if (note != null) ...[
            const SizedBox(height: 16),
            Text(
              note!,
              textAlign: TextAlign.center,
              style: figtree(12, lh: 1.4, color: c.muted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 28), action!],
        ],
      ),
    );
  }
}

/// Password strength meter (prototype `pwScore` and `.meter`): three bars and a hint.
class NPasswordMeter extends StatelessWidget {
  const NPasswordMeter({super.key, required this.password});

  final String password;

  /// Same rules as the prototype: 8+ chars, mixed case, digit or symbol, 12+ chars.
  /// At most 1 for what the server refuses, see supabase/config.jsonc.
  static int score(String p) {
    var s = 0;
    if (p.length >= 8) s++;
    if (RegExp('[a-z]').hasMatch(p) && RegExp('[A-Z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p) || RegExp('[^A-Za-z0-9]').hasMatch(p)) s++;
    if (p.length >= 12) s++;
    final accepted =
        p.length >= 8 &&
        p.contains(RegExp('[A-Za-z]')) &&
        p.contains(RegExp('[0-9]'));
    return accepted ? s : math.min(s, 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (filled, color, label) = switch (password.isEmpty
        ? -1
        : score(password)) {
      -1 => (1, AppColors.meterWeak, context.l10n.passwordHint),
      <= 1 => (1, AppColors.meterWeak, context.l10n.passwordWeak),
      2 => (2, AppColors.star, context.l10n.passwordModerate),
      _ => (3, AppColors.meterStrong, context.l10n.passwordStrong),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 6,
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: i < filled ? color : c.line,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(label, style: figtree(12, color: c.muted)),
        ],
      ),
    );
  }
}

/// Short confirmation above the tab bar.
void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 2400),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
}
