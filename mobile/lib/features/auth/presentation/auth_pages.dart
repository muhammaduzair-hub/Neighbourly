import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../../shell/presentation/home_shell.dart';

/// Welcome, sign in and sign up (prototype `welcome`, `signin`, `signup`). UI only: no auth call yet.

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

/// Plays the prototype's welcome sequence (design/prototype/variants/luxury-noir.html):
/// the N mark springs in, the headline types out (42 ms per character, blinking
/// caret), then the two buttons rise in at 1.4 s. Reduce-motion shows the final state.
class _WelcomePageState extends State<WelcomePage> with TickerProviderStateMixin {
  static const _headline =
      'Your Neighbourhood. Your Community. Your Opportunities.';
  static const _typeStep = Duration(milliseconds: 42);
  static const _riseDelay = Duration(milliseconds: 1400);
  static const _spring = Cubic(0.34, 1.56, 0.64, 1);
  static const _easeOut = Cubic(0.2, 0.8, 0.2, 1);

  late final AnimationController _mark = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final AnimationController _caret = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  Timer? _typer;
  Timer? _riseTimer;
  int _chars = 0;
  bool _reduced = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _mark.value = 1;
      _rise.value = 1;
      _chars = _headline.length;
      return;
    }
    _mark.forward();
    _caret.repeat();
    _typer = Timer.periodic(_typeStep, (timer) {
      if (!mounted) return;
      setState(() => _chars = math.min(_chars + 1, _headline.length));
      if (_chars == _headline.length) timer.cancel();
    });
    _riseTimer = Timer(_riseDelay, () {
      if (mounted) _rise.forward();
    });
  }

  @override
  void dispose() {
    _typer?.cancel();
    _riseTimer?.cancel();
    _mark.dispose();
    _rise.dispose();
    _caret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.color;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              AnimatedBuilder(
                animation: _mark,
                child: const _Mark(),
                builder: (_, child) {
                  final c = _spring.transform(_mark.value);
                  return Transform.rotate(
                    angle: -12 * math.pi / 180 * (1 - c),
                    child: Transform.scale(
                      scale: 0.4 + 0.6 * c,
                      child: Opacity(
                        opacity: _mark.value.clamp(0.0, 1.0),
                        child: child,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              AnimatedBuilder(
                animation: _caret,
                builder: (_, _) {
                  final caretOn = !_reduced && _caret.value < 0.5;
                  return Text.rich(
                    TextSpan(
                      style: t.textTheme.displaySmall,
                      children: [
                        TextSpan(text: _headline.substring(0, _chars)),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Opacity(
                            opacity: caretOn ? 1 : 0,
                            child: Container(
                              width: 2,
                              height: 30,
                              margin: const EdgeInsets.only(left: 3),
                              color: t.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Connect with the people next door, help each other out, and find trusted local services.',
                style: t.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _rise,
                builder: (_, child) {
                  final c = _easeOut.transform(_rise.value);
                  return Opacity(
                    opacity: c,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - c)),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NButton(
                      label: 'Create account',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignUpPage()),
                      ),
                    ),
                    const SizedBox(height: 10),
                    NButton(
                      label: 'I already have an account',
                      ghost: true,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignInPage()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'By continuing you agree to the Terms and Privacy Policy.',
                  textAlign: TextAlign.center,
                  style: t.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square 72 px "N" mark with the Noir gradient.
class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [s.primary, s.secondary],
        ),
      ),
      child: Text(
        'N',
        style: TextStyle(
          fontFamily: 'Georgia',
          fontSize: 34,
          fontWeight: FontWeight.w700,
          color: s.onPrimary,
        ),
      ),
    );
  }
}

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Welcome back',
      lead: 'Sign in with the email you used to join.',
      children: [
        const NField(
          label: 'Email',
          hint: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        const NField(
          label: 'Password',
          hint: 'At least 8 characters',
          obscure: true,
          action: TextInputAction.done,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {},
            child: const Text('Forgot password?'),
          ),
        ),
      ],
      action: NButton(
        label: 'Sign in',
        onPressed: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (_) => false,
        ),
      ),
      footer: _FooterLink(
        prefix: 'New here? ',
        action: 'Create an account',
        onTap: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SignUpPage()),
        ),
      ),
    );
  }
}

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Create your account',
      lead:
          'One account works for everything: posts, help, events and services.',
      children: [
        const NField(
          label: 'Your name',
          hint: 'As neighbours know you',
          action: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        const NField(
          label: 'Email',
          hint: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        const NField(
          label: 'Password',
          hint: 'At least 8 characters',
          obscure: true,
          action: TextInputAction.done,
        ),
      ],
      action: NButton(
        label: 'Continue',
        onPressed: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const OnboardingPage()),
          (_) => false,
        ),
      ),
      footer: _FooterLink(
        prefix: 'Already a member? ',
        action: 'Sign in',
        onTap: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SignInPage()),
        ),
      ),
    );
  }
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.title,
    required this.lead,
    required this.children,
    required this.action,
    required this.footer,
  });

  final String title;
  final String lead;
  final List<Widget> children;
  final Widget action;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    // Fields scroll; the action and footer stay pinned above the keyboard.
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: NIconButton(
                      icon: Icons.chevron_left,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(title, style: t.textTheme.displaySmall),
                  const SizedBox(height: 10),
                  Text(
                    lead,
                    style: t.textTheme.bodyMedium?.copyWith(
                      color: t.textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [action, const SizedBox(height: 16), footer],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.prefix,
    required this.action,
    required this.onTap,
  });

  final String prefix;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(prefix, style: t.textTheme.bodySmall),
          TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
  }
}
