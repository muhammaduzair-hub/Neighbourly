import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../shell/presentation/home_shell.dart';

/// Four-step onboarding (prototype `ONB`, `renderOnb`): progress bars, hero, step content.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

enum _Kind { intro, profile, radius, notifications }

class _Step {
  const _Step({
    required this.hero,
    required this.title,
    required this.body,
    required this.cta,
    required this.kind,
    this.skip = true,
  });

  final String hero;
  final String title;
  final String body;
  final String cta;
  final _Kind kind;
  final bool skip;
}

const _steps = [
  _Step(
    hero: '🏘️',
    title: 'Your neighbourhood, connected.',
    body: 'Share, help and meet the people who live closest to you. Your address is never shown.',
    cta: 'Get started',
    kind: _Kind.intro,
    skip: false,
  ),
  _Step(
    hero: '🙂',
    title: 'Tell neighbours who you are.',
    body: 'A first name and a short bio help people trust a helper or an event host.',
    cta: 'Continue',
    kind: _Kind.profile,
  ),
  _Step(
    hero: '📍',
    title: 'Set your radius.',
    body: 'Choose how far you want to see posts, help requests, services and events. You can change it any time in Profile.',
    cta: 'Continue',
    kind: _Kind.radius,
  ),
  _Step(
    hero: '🔔',
    title: 'Stay in the loop.',
    body: 'Choose what you want to hear about. You can change this later in Profile.',
    cta: 'Finish',
    kind: _Kind.notifications,
  ),
];

// Grayscale filter for the hero (prototype `.onb .hero{filter:grayscale(1)}`).
const _grayscale = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
]);

class _OnboardingPageState extends State<OnboardingPage> {
  int _index = 0;
  final _name = TextEditingController(text: 'Amina');
  final _bio = TextEditingController();
  final _city = TextEditingController(text: 'Lahore');
  final _hood = TextEditingController();
  bool _notifAllowed = false;
  bool _locAllowed = false;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _city.dispose();
    _hood.dispose();
    super.dispose();
  }

  void _finish() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeShell()),
      (_) => false,
    );
  }

  void _next() {
    if (_index < _steps.length - 1) {
      setState(() => _index++);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final step = _steps[_index];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
          child: Column(
            children: [
              Row(
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: i <= _index
                              ? t.colorScheme.primary
                              : t.dividerColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: SingleChildScrollView(
                    key: ValueKey(_index),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Hero(emoji: step.hero),
                        const SizedBox(height: 22),
                        Text(
                          step.title,
                          style: t.textTheme.displaySmall?.copyWith(
                            fontSize: 26,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          step.body,
                          style: t.textTheme.bodyMedium?.copyWith(
                            color: t.textTheme.bodySmall?.color,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _stepBody(step.kind),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              NButton(label: step.cta, onPressed: _next),
              if (step.skip)
                TextButton(
                  onPressed: _finish,
                  child: const Text('Skip for now'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepBody(_Kind kind) {
    switch (kind) {
      case _Kind.intro:
        return const SizedBox.shrink();
      case _Kind.profile:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NButton(
              label: 'Add a photo (optional)',
              ghost: true,
              onPressed: () {},
            ),
            const SizedBox(height: 14),
            NField(
              label: 'Display name',
              hint: 'Shown to neighbours',
              controller: _name,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            NField(
              label: 'Short bio (optional)',
              hint: 'Dog walker, gardener, weekend cricket',
              controller: _bio,
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            NField(
              label: 'City',
              controller: _city,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            NField(
              label: 'Neighbourhood',
              hint: 'Maple Park',
              controller: _hood,
              action: TextInputAction.done,
            ),
          ],
        );
      case _Kind.radius:
        return ValueListenableBuilder<int>(
          valueListenable: radiusKm,
          builder: (_, km, _) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in const [1, 2, 5, 10, 20])
                NChip(
                  label: '$k km',
                  selected: k == km,
                  onTap: () => radiusKm.value = k,
                ),
            ],
          ),
        );
      case _Kind.notifications:
        return Column(
          children: [
            _PermRow(
              icon: Icons.notifications_none,
              title: 'Notifications',
              meta: 'Replies, RSVP reminders, booking updates',
              allowed: _notifAllowed,
              onTap: () => setState(() => _notifAllowed = !_notifAllowed),
            ),
            const SizedBox(height: 10),
            _PermRow(
              icon: Icons.place_outlined,
              title: 'Approximate area',
              meta: 'Used for nearby discovery only. Never your exact home.',
              allowed: _locAllowed,
              onTap: () => setState(() => _locAllowed = !_locAllowed),
            ),
          ],
        );
    }
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ColorFiltered(
      colorFilter: _grayscale,
      child: Container(
        height: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [s.primaryContainer, s.secondary],
          ),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 56)),
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.icon,
    required this.title,
    required this.meta,
    required this.allowed,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String meta;
  final bool allowed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.colorScheme.surface,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: t.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: t.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: t.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.textTheme.labelLarge),
                Text(meta, style: t.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          NChip(
            label: allowed ? 'Allowed' : 'Allow',
            selected: allowed,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
