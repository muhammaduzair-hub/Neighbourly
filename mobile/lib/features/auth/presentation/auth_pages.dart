import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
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

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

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
        NField(
          label: 'Email',
          hint: 'name@example.com',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        NField(
          label: 'Password',
          hint: 'At least 8 characters',
          obscure: true,
          controller: _password,
          action: TextInputAction.done,
        ),
        NPasswordMeter(password: _password.text),
      ],
      action: NButton(
        label: 'Continue',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => OtpPage(email: _email.text))),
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

/// Email verification (prototype `verify`): six digit boxes, auto-advance,
/// backspace moves back, shake and error on a wrong code, resend after 30 s.
class OtpPage extends StatefulWidget {
  const OtpPage({super.key, required this.email});

  final String email;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> with TickerProviderStateMixin {
  static const _length = 6;
  // Prototype code. Replace with a server check once auth is wired in.
  static const _demoCode = '123456';
  static const _resendSeconds = 30;

  final _controllers = List.generate(_length, (_) => TextEditingController());
  final _nodes = List.generate(_length, (_) => FocusNode());
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Timer? _ticker;
  int _secondsLeft = _resendSeconds;
  String? _error;

  String get _code => _controllers.map((c) => c.text).join();
  bool get _complete => _code.length == _length;

  @override
  void initState() {
    super.initState();
    for (final n in _nodes) {
      n.addListener(() => setState(() {}));
    }
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    _shake.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _secondsLeft = _resendSeconds;
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  void _onChanged(int i, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      // Paste or autofill: spread the code across the boxes.
      for (var k = 0; k < _length; k++) {
        _controllers[k].text = k < digits.length ? digits[k] : '';
      }
      final last = math.min(digits.length, _length) - 1;
      if (last < _length - 1) {
        _nodes[last + 1].requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
    } else if (digits.isEmpty) {
      _controllers[i].text = '';
      if (i > 0) _nodes[i - 1].requestFocus();
    } else {
      _controllers[i].text = digits;
      if (i < _length - 1) {
        _nodes[i + 1].requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
    }
    setState(() => _error = null);
  }

  void _verify() {
    if (_code == _demoCode) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const VerifiedPage()),
        (_) => false,
      );
      return;
    }
    setState(() => _error = 'That code is not right. Check it and try again.');
    _shake.forward(from: 0);
  }

  void _resend() {
    for (final c in _controllers) {
      c.clear();
    }
    _nodes.first.requestFocus();
    setState(() => _error = null);
    _startTicker();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('New code sent.')));
  }

  /// Prototype mask: first letter, dots, then the domain.
  String _maskEmail(String e) {
    if (e.isEmpty) return 'your email address';
    final at = e.indexOf('@');
    if (at < 1) return e;
    return '${e[0]}•••${e.substring(at)}';
  }

  /// Damped shake, same shape as the prototype's `shake` keyframes.
  double _shakeOffset(double t) => math.sin(t * math.pi * 4) * 7 * (1 - t);

  Widget _box(int i) {
    final t = Theme.of(context);
    final focused = _nodes[i].hasFocus;
    // Prototype `.otp input:focus`: lift 2 px and strengthen the outline.
    return AnimatedSlide(
      offset: Offset(0, focused ? -0.035 : 0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: SizedBox(
        width: 46,
        height: 58,
        child: TextField(
          controller: _controllers[i],
          focusNode: _nodes[i],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          autofillHints: i == 0 ? const [AutofillHints.oneTimeCode] : null,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: t.textTheme.titleMedium?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: focused ? t.colorScheme.primary : t.colorScheme.outline,
                width: focused ? 2 : 1,
              ),
            ),
          ),
          onChanged: (v) => _onChanged(i, v),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.color;
    return _AuthScaffold(
      title: 'Check your email',
      lead: 'Enter the 6-digit code sent to ${_maskEmail(widget.email)}.',
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(_shakeOffset(_shake.value), 0),
            child: child,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _box(i),
              ],
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB42318), fontSize: 14),
            ),
          ),
      ],
      action: NButton(label: 'Verify', onPressed: _complete ? _verify : null),
      footer: Center(
        child: _secondsLeft > 0
            ? Text(
                'Resend in $_secondsLeft s',
                style: t.textTheme.bodySmall?.copyWith(color: muted),
              )
            : TextButton(onPressed: _resend, child: const Text('Resend code')),
      ),
    );
  }
}

/// Success step (prototype `done`): the ring draws, the tick draws after it,
/// the title and lead rise in, then the screen fades into onboarding.
class VerifiedPage extends StatefulWidget {
  const VerifiedPage({super.key, this.message = 'Email verified'});

  final String message;

  @override
  State<VerifiedPage> createState() => _VerifiedPageState();
}

class _VerifiedPageState extends State<VerifiedPage>
    with TickerProviderStateMixin {
  static const _ease = Cubic(0.2, 0.8, 0.2, 1);
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final AnimationController _check = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final AnimationController _text = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  Timer? _tick;
  Timer? _next;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ring.value = 1;
      _check.value = 1;
      _text.value = 1;
    } else {
      _ring.forward();
      _text.forward();
      // Prototype: the tick starts 600 ms in.
      _tick = Timer(const Duration(milliseconds: 600), _check.forward);
    }
    // Prototype: 1.4 s on the done screen, then the auth layer fades out.
    _next = Timer(const Duration(milliseconds: 1400), _goOnboarding);
  }

  void _goOnboarding() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const OnboardingPage(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    _next?.cancel();
    _ring.dispose();
    _check.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.color;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(96, 96),
                  painter: _RingPainter(
                    ring: CurvedAnimation(parent: _ring, curve: _ease),
                    check: CurvedAnimation(parent: _check, curve: _ease),
                    color: t.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 22),
                AnimatedBuilder(
                  animation: _text,
                  builder: (_, child) {
                    final v = _ease.transform(_text.value);
                    return Opacity(
                      opacity: v,
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - v)),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: t.textTheme.displaySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Taking you to your neighbourhood…',
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyMedium?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the success ring and tick, each traced along its path by its animation.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.ring, required this.check, required this.color})
    : super(repaint: Listenable.merge([ring, check]));

  final Animation<double> ring;
  final Animation<double> check;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96);
    final circle = Path()
      ..addOval(Rect.fromCircle(center: const Offset(48, 48), radius: 41));
    final tick = Path()
      ..moveTo(30, 50)
      ..lineTo(43, 62)
      ..lineTo(66, 38);
    _trace(
      canvas,
      circle,
      ring.value,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = color,
    );
    _trace(
      canvas,
      tick,
      check.value,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  void _trace(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.ring != ring || old.check != check;
}
