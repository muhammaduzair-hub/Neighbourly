import 'package:flutter/material.dart';

import '../../../core/data/text.dart';
import '../../../core/data/failure.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/session.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../../core/widgets/scenes.dart';
import '../../../core/widgets/sheets.dart';
import '../../shell/presentation/home_shell.dart';

/// Four-step welcome tour. Ends on Home, or back where it was replayed from.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.step = 0});

  final int step;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _scenes = [
    NScenes.homes,
    NScenes.people,
    NScenes.rings,
    NScenes.dinner,
  ];

  /// Title, text and button of the current step.
  (String, String, String) get _step => switch (_index) {
    0 => (
      context.l10n.tourConnectedTitle,
      context.l10n.tourConnectedText,
      context.l10n.getStarted,
    ),
    1 => (
      context.l10n.tourProfileTitle,
      context.l10n.tourProfileText,
      context.l10n.continueLabel,
    ),
    2 => (
      context.l10n.tourRadiusTitle,
      context.l10n.tourRadiusText,
      context.l10n.continueLabel,
    ),
    _ => (
      context.l10n.tourNotifyTitle,
      context.l10n.tourNotifyText,
      context.l10n.finish,
    ),
  };

  late int _index = widget.step;
  final _name = TextEditingController(text: store.name);
  final _bio = TextEditingController(text: store.bio);
  final _city = TextEditingController(text: store.city);
  final _hood = TextEditingController(text: store.hood);
  bool _notify = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final t in [_name, _bio, _city, _hood]) {
      t.dispose();
    }
    super.dispose();
  }

  void _finish() {
    toast(context, context.l10n.welcomeToast);
    final nav = Navigator.of(context);
    nav.canPop()
        ? nav.pop()
        : nav.pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const HomeShell()),
          );
  }

  Future<void> _next() async {
    if (_index == 1 && !await _saveProfile()) return;
    if (!mounted) return;
    _index == _scenes.length - 1 ? _finish() : setState(() => _index++);
  }

  Future<bool> _saveProfile() async {
    // Right after sign-up the profile may still be loading. An empty field
    // keeps what is saved, so nothing is erased by a form that opened first.
    String or(TextEditingController t, String saved) =>
        t.text.clean.isEmpty ? saved : t.text.clean;
    setState(() => _busy = true);
    try {
      await saveProfile(
        name: or(_name, store.name),
        bio: or(_bio, store.bio),
        city: or(_city, store.city),
        hood: or(_hood, store.hood),
      );
      return true;
    } on Failure catch (f) {
      if (mounted) toast(context, context.l10n.failure(f));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, text, action) = _step;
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
                label: context.l10n.stepOf(_index + 1, _scenes.length),
                child: Row(
                  spacing: 6,
                  children: [
                    for (var i = 0; i < _scenes.length; i++)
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
                          child: NPicture(scene: _scenes[_index], height: 236),
                        ),
                        const SizedBox(height: 22),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            textScaler: MediaQuery.textScalerOf(context)
                                .clamp(maxScaleFactor: 1.5),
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
              NButton(label: action, busy: _busy, onPressed: _next),
              if (_index > 0) ...[
                const SizedBox(height: 10),
                NLink(context.l10n.skipForNow, muted: true, onTap: _finish),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _profile() => [
    NAvatarEdit(label: context.l10n.addPhotoOptional),
    const SizedBox(height: 14),
    NField(
      label: context.l10n.displayName,
      help: context.l10n.displayNameHelp,
      controller: _name,
      maxLength: 40,
      action: TextInputAction.next,
    ),
    NField(
      label: context.l10n.shortBioOptional,
      hint: context.l10n.bioHint,
      controller: _bio,
      maxLength: 160,
      multiline: true,
    ),
    EvenRow(
      [
        NField(
          label: context.l10n.city,
          controller: _city,
          maxLength: 120,
          action: TextInputAction.next,
        ),
        NField(
          label: context.l10n.neighbourhood,
          hint: context.l10n.neighbourhoodHint,
          controller: _hood,
          maxLength: 120,
          action: TextInputAction.done,
        ),
      ],
      gapBelow: 0,
      top: true,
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
            label: context.l10n.km(k),
            selected: k == km,
            onTap: () => radiusKm.value = k,
          ),
      ],
    ),
  );

  List<Widget> _permissions() => [
    for (final (icon, title, note, allowed, allow) in [
      (
        NIcons.bell,
        context.l10n.notifications,
        context.l10n.notificationsNote,
        _notify,
        () => setState(() => _notify = true),
      ),
      (
        NIcons.pin,
        context.l10n.approximateArea,
        context.l10n.approximateAreaNote,
        store.hasArea,
        () async {
          await shareArea(context);
          if (mounted) setState(() {});
        },
      ),
    ])
      Glass(
        raised: true,
        blur: 18,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        child: NBeside(
          align: CrossAxisAlignment.center,
          end: NChip(
            label: allowed ? context.l10n.allowed : context.l10n.allow,
            selected: allowed,
            onTap: allow,
          ),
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
            ],
          ),
        ),
      ),
  ];
}
