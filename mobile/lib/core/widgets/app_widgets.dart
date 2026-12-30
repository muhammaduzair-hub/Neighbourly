import 'dart:async';

import 'package:flutter/material.dart';

import '../state/app_state.dart';

/// Shared presentation widgets in the Luxury: Noir style. Colours come from the theme.

/// Screen title with a gold dot, as in the prototype header ("Home ·").
class NTitle extends StatelessWidget {
  const NTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: title),
          TextSpan(
            text: ' ·',
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

/// Round 40 px icon button with hairline border (header buttons, back).
class NIconButton extends StatelessWidget {
  const NIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.colorScheme.surface,
            border: Border.all(color: t.dividerColor),
          ),
          child: Icon(icon, size: 20, color: t.colorScheme.onSurface),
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
      icon: Icons.contrast,
      tooltip: 'Toggle light and dark theme',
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

/// Square chip with uppercase tracked label. Selected = inverted (ink fill).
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
    final t = Theme.of(context);
    final fill = selected ? t.colorScheme.onSurface : Colors.transparent;
    final fg = selected ? t.scaffoldBackgroundColor : t.colorScheme.onSurface;
    final border = selected ? t.colorScheme.onSurface : t.dividerColor;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border),
        ),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Circle avatar with gold-to-ink gradient and initials.
class NAvatar extends StatelessWidget {
  const NAvatar({super.key, required this.initials, this.size = 38});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [s.primary, s.secondary],
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: s.onPrimary,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.37,
        ),
      ),
    );
  }
}

/// Small uppercase pill (post type, labels). [solid] gives the accent fill, used for unread counts.
class NBadge extends StatelessWidget {
  const NBadge({super.key, required this.label, this.solid = false});

  final String label;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? s.secondary : s.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
          color: solid ? s.onSecondary : s.primary,
        ),
      ),
    );
  }
}

/// Full-width 54 px button, uppercase. [ghost] = outlined, otherwise solid ink (gold in dark).
class NButton extends StatelessWidget {
  const NButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.ghost = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const shape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    const size = Size.fromHeight(54);
    final text = Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 14,
        letterSpacing: 2,
        fontWeight: FontWeight.w600,
      ),
    );
    return SizedBox(
      width: double.infinity,
      child: ghost
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                shape: shape,
                foregroundColor: s.onSurface,
                side: BorderSide(color: s.onSurface),
              ),
              child: text,
            )
          : FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(minimumSize: size, shape: shape),
              child: text,
            ),
    );
  }
}

/// Uppercase label above a text field.
class NField extends StatefulWidget {
  const NField({
    super.key,
    required this.label,
    this.hint,
    this.obscure = false,
    this.controller,
    this.maxLines = 1,
    this.action,
    this.keyboardType,
  });

  final String label;
  final String? hint;
  final bool obscure;
  final TextEditingController? controller;
  final int maxLines;

  /// Keyboard return key: `next` moves focus to the following field,
  /// `done` dismisses the keyboard on the last field.
  final TextInputAction? action;
  final TextInputType? keyboardType;

  @override
  State<NField> createState() => _NFieldState();
}

class _NFieldState extends State<NField> {
  /// Password fields start hidden; the eye icon reveals the text.
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: t.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.action,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// Segmented control: hairline track, raised surface on the selected segment.
class NSegControl extends StatelessWidget {
  const NSegControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: t.dividerColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: i == selected
                        ? t.colorScheme.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: i == selected
                        ? const [
                            BoxShadow(
                              color: Color(0x1F000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    options[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: i == selected
                          ? t.colorScheme.onSurface
                          : t.colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Photo placeholder: primary-soft to accent gradient, as in the prototype `.media`.
class NMedia extends StatelessWidget {
  const NMedia({super.key, this.height = 150});

  final double height;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [s.primaryContainer, s.secondary],
        ),
      ),
    );
  }
}

/// Empty state: one line and an optional ghost action.
class NEmptyState extends StatelessWidget {
  const NEmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: t.textTheme.bodySmall,
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            NButton(label: actionLabel!, ghost: true, onPressed: onAction),
          ],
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
  static int score(String p) {
    var s = 0;
    if (p.length >= 8) s++;
    if (RegExp('[a-z]').hasMatch(p) && RegExp('[A-Z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p) || RegExp('[^A-Za-z0-9]').hasMatch(p)) s++;
    if (p.length >= 12) s++;
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.color;
    final (filled, color, label) = switch (password.isEmpty
        ? -1
        : score(password)) {
      -1 => (0, t.dividerColor, 'Use 8+ characters with letters and a number.'),
      <= 1 => (
        1,
        const Color(0xFFB42318),
        'Weak. Add length and a mix of letters and numbers.',
      ),
      2 => (2, const Color(0xFFD97706), 'Moderate. Good. Longer is stronger.'),
      _ => (3, const Color(0xFF15803D), 'Strong password.'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: i < filled ? color : t.dividerColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: t.textTheme.bodySmall?.copyWith(fontSize: 12, color: muted),
          ),
        ],
      ),
    );
  }
}
