import 'package:flutter/material.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/scenes.dart';
import '../../shell/presentation/home_shell.dart';

/// Four-step welcome tour. Ends on Home, or back where it was replayed from.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.step = 0});

  final int step;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _steps = [
    (
      NScenes.homes,
      'Your neighbourhood, connected.',
      'Share, help and meet the people who live closest to you. Your address is never shown.',
      'Get started',
    ),
    (
      NScenes.people,
      'Tell neighbours who you are.',
      'A first name and a short bio help people trust a helper or an event host.',
      'Continue',
    ),
    (
      NScenes.rings,
      'Set your radius.',
      'Choose how far you want to see posts, help requests, services and events. You can change it any time in Profile.',
      'Continue',
    ),
    (
      NScenes.dinner,
      'Stay in the loop.',
      'Choose what you want to hear about. You can change this later in Profile.',
      'Finish',
    ),
  ];

  late int _index = widget.step;
  final _name = TextEditingController(text: 'Amina');
  final _bio = TextEditingController();
  final _city = TextEditingController(text: 'Lahore');
  final _hood = TextEditingController();
  final _allowed = <String>{};

  @override
  void dispose() {
    for (final t in [_name, _bio, _city, _hood]) {
      t.dispose();
    }
    super.dispose();
  }

  void _finish() {
    toast(context, 'Welcome to Neighbourly. Your feed is ready.');
    final nav = Navigator.of(context);
    nav.canPop()
        ? nav.pop()
        : nav.pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const HomeShell()),
          );
  }

  void _next() =>
      _index == _steps.length - 1 ? _finish() : setState(() => _index++);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (scene, title, text, action) = _steps[_index];
    return SkyBackground(
      child: Scaffold(
        body: Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            topInset(context),
            22,
            bottomInset(context, 28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Step ${_index + 1} of ${_steps.length}',
                child: Row(
                  spacing: 6,
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= _index ? c.primary : c.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Duration(
                    milliseconds: MediaQuery.disableAnimationsOf(context)
                        ? 0
                        : 250,
                  ),
                  layoutBuilder: (child, old) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...old, ?child],
                  ),
                  child: SingleChildScrollView(
                    key: ValueKey(_index),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExcludeSemantics(
                          child: NPicture(scene: scene, height: 236),
                        ),
                        const SizedBox(height: 22),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: figtree(26, w: 600, ls: -.8, color: c.text),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(text, style: figtree(16, lh: 1.5, color: c.muted)),
                        const SizedBox(height: 16),
                        ...switch (_index) {
                          1 => _profile(),
                          2 => [_radius()],
                          3 => _permissions(),
                          _ => const [],
                        },
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              NButton(label: action, onPressed: _next),
              if (_index > 0) ...[
                const SizedBox(height: 10),
                NLink('Skip for now', muted: true, onTap: _finish),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _profile() => [
    const NPhotoAdd(label: 'Add a photo (optional)'),
    const SizedBox(height: 14),
    NField(
      label: 'Display name',
      help: 'Shown to neighbours. Your surname is optional.',
      controller: _name,
      action: TextInputAction.next,
    ),
    NField(
      label: 'Short bio (optional)',
      hint: 'Dog walker, gardener, weekend cricket',
      controller: _bio,
      maxLength: 160,
      multiline: true,
    ),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Expanded(
          child: NField(
            label: 'City',
            controller: _city,
            action: TextInputAction.next,
          ),
        ),
        Expanded(
          child: NField(
            label: 'Neighbourhood',
            hint: 'e.g. Maple Park',
            controller: _hood,
            action: TextInputAction.done,
          ),
        ),
      ],
    ),
  ];

  Widget _radius() => ValueListenableBuilder<int>(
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

  List<Widget> _permissions() => [
    for (final (icon, title, note) in const [
      (
        NIcons.bell,
        'Notifications',
        'Replies, RSVP reminders, booking updates',
      ),
      (
        NIcons.pin,
        'Approximate area',
        'Used for nearby discovery only. Never your exact home.',
      ),
    ])
      Glass(
        raised: true,
        blur: 18,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: NIcon(icon, size: 23.4),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [NName(title), NMeta(note)],
              ),
            ),
            NChip(
              label: _allowed.contains(title) ? 'Allowed' : 'Allow',
              selected: _allowed.contains(title),
              onTap: () => setState(() => _allowed.add(title)),
            ),
          ],
        ),
      ),
  ];
}
