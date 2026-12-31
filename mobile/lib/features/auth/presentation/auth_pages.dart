import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/state/app_state.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/page_shell.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../../shell/presentation/home_shell.dart';

/// Welcome, sign in, sign up, email code and password reset. UI only: no auth
/// call yet, so any valid email and an 8+ character password signs in.

const _easeOut = Cubic(.2, .8, .2, 1);

bool _emailOk(String s) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(s.trim());

/// First letter, dots, then the domain.
String _maskEmail(BuildContext context, String e) {
  final at = e.indexOf('@');
  return at < 1 ? context.l10n.yourEmail : '${e[0]}•••${e.substring(at)}';
}

/// Back to Welcome with nothing left behind it.
void signOut(BuildContext context, String message) {
  homeTab.value = 0;
  toast(context, message);
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const WelcomePage()),
    (_) => false,
  );
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

/// Plays the prototype's welcome sequence: the N mark springs in, the headline
/// types out (42 ms per character, blinking caret), then the two buttons rise
/// in at 1.4 s. Reduce-motion shows the final state.
class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
  static const _typeStep = Duration(milliseconds: 42);
  static const _riseDelay = Duration(milliseconds: 1400);
  static const _spring = Cubic(.34, 1.56, .64, 1);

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
  String get _headline => context.l10n.welcomeHeadline;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _mark.value = 1;
      _rise.value = 1;
      _chars = _headline.characters.length;
      return;
    }
    _mark.forward();
    _caret.repeat();
    _typer = Timer.periodic(_typeStep, (timer) {
      setState(
        () => _chars = math.min(_chars + 1, _headline.characters.length),
      );
      if (_chars == _headline.characters.length) timer.cancel();
    });
    _riseTimer = Timer(_riseDelay, _rise.forward);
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
    final c = context.colors;
    final headline = figtree(28, w: 600, lh: 1.2, ls: -.8, color: c.text);
    return _AuthFrame(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedBuilder(
            animation: _mark,
            child: const _Mark(),
            builder: (_, child) {
              final v = _spring.transform(_mark.value);
              return Transform.rotate(
                angle: -12 * math.pi / 180 * (1 - v),
                child: Transform.scale(
                  scale: .4 + .6 * v,
                  child: Opacity(opacity: _mark.value, child: child),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100.8),
            child: Semantics(
              header: true,
              label: _headline,
              excludeSemantics: true,
              child: AnimatedBuilder(
                animation: _caret,
                builder: (_, _) => Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${_headline.characters.take(_chars)}'),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          width: 2,
                          height: 28,
                          margin: const EdgeInsets.only(left: 3),
                          color: _caret.value < .5
                              ? c.primary
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                  style: headline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.welcomeLead,
            style: figtree(15, lh: 1.5, color: c.muted),
          ),
          const SizedBox(height: 20),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedBuilder(
            animation: _rise,
            builder: (_, child) {
              final v = _easeOut.transform(_rise.value);
              return Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - v)),
                  child: child,
                ),
              );
            },
            child: Column(
              spacing: 10,
              children: [
                NButton(
                  label: context.l10n.createAccount,
                  onPressed: () => openPage<void>(context, const SignUpPage()),
                ),
                NButton.ghost(
                  label: context.l10n.haveAccount,
                  onPressed: () => openPage<void>(context, const SignInPage()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 36),
          Text(
            context.l10n.termsNotice,
            textAlign: TextAlign.center,
            style: figtree(14, color: c.muted),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

/// Glass square with the letter N.
class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) => Glass(
    radius: 22,
    raised: true,
    child: SizedBox.square(
      dimension: 70,
      child: Center(
        child: Text(
          'N',
          style: figtree(34, w: 700, color: context.colors.primary),
        ),
      ),
    ),
  );
}

/// Sky, page padding, and content that fills the screen but scrolls when the
/// keyboard is up. [bottom] sits at the end of the page.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.top, this.bottom});

  final Widget top;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.fromLTRB(
      24,
      topInset(context, 58),
      24,
      bottomInset(context, 28),
    );
    return SkyBackground(
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: padding,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, box.maxHeight - padding.vertical),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [top, ?bottom],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back button, heading, lead and a form with an error line above its action.
class _AuthForm extends StatefulWidget {
  const _AuthForm({
    super.key,
    required this.title,
    required this.lead,
    required this.fields,
    required this.action,
    this.error = '',
    this.errorTop = 0,
    this.after,
    this.footer,
  });

  final String title;

  /// `**bold**` parts are emphasised.
  final String lead;
  final List<Widget> fields;
  final Widget action;
  final String error;

  /// Extra space above the error line.
  final double errorTop;
  final Widget? after;
  final Widget? footer;

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  /// Draws attention to a rejected form.
  void shake() {
    if (!MediaQuery.disableAnimationsOf(context)) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _AuthFrame(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: NIconButton(
              icon: NIcons.left,
              tooltip: context.l10n.back,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(height: 22),
          _Heading(widget.title),
          const SizedBox(height: 10),
          _Lead(widget.lead),
          // 20 px in the design, less what whole-pixel line heights add above.
          const SizedBox(height: 19),
          AnimatedBuilder(
            animation: _shake,
            builder: (_, child) {
              final t = _shake.value;
              return Transform.translate(
                offset: Offset(math.sin(t * math.pi * 4) * 7 * (1 - t), 0),
                child: child,
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...widget.fields,
                Container(
                  constraints: const BoxConstraints(minHeight: 20),
                  margin: EdgeInsets.only(top: widget.errorTop, bottom: 10),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      widget.error,
                      style: figtree(14, color: c.danger),
                    ),
                  ),
                ),
                widget.action,
              ],
            ),
          ),
          ?widget.after,
        ],
      ),
      bottom: widget.footer,
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.align});

  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: align,
      style: figtree(28, w: 600, lh: 1.2, ls: -.8, color: context.colors.text),
    ),
  );
}

class _Lead extends StatelessWidget {
  const _Lead(this.text, {this.align});

  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text.rich(
    boldParts(text),
    textAlign: align,
    style: figtree(15, lh: 1.5, color: context.colors.muted),
  );
}

/// Note that explains the mock sign-in. Remove once auth is wired in.
class _Demo extends StatelessWidget {
  const _Demo(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 12,
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Text.rich(
      boldParts(text),
      style: figtree(12, lh: 1.4, color: context.colors.muted),
    ),
  );
}

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _form = GlobalKey<_AuthFormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final error = !_emailOk(_email.text)
        ? context.l10n.invalidEmailExample
        : _password.text.length < 8
        ? context.l10n.passwordTooShort
        : _email.text.toLowerCase().contains('nobody')
        ? context.l10n.noAccount
        : '';
    setState(() => _error = error);
    if (error.isNotEmpty) {
      _form.currentState?.shake();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) =>
            DonePage(message: context.l10n.youreIn, next: const HomeShell()),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _AuthForm(
      key: _form,
      title: context.l10n.welcomeBack,
      lead: context.l10n.signInLead,
      error: _error,
      errorTop: 4,
      fields: [
        NField(
          label: context.l10n.email,
          hint: context.l10n.emailHint,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
        ),
        NField(
          label: context.l10n.password,
          hint: context.l10n.passwordMinHint,
          controller: _password,
          obscure: true,
          action: TextInputAction.done,
        ),
        // Tucked 6 px up under the password field.
        SizedBox(
          height: 38,
          child: OverflowBox(
            alignment: Alignment.bottomRight,
            minWidth: 0,
            minHeight: 44,
            maxHeight: 44,
            child: NLink(
              context.l10n.forgotPassword,
              onTap: () => openPage<void>(context, const ForgotPage()),
            ),
          ),
        ),
      ],
      action: NButton(label: context.l10n.signIn, onPressed: _submit),
      after: const _Demo(
        'Prototype: any valid email and an 8+ character password signs in. Use an email containing “nobody” to see the error state.',
      ),
      footer: Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 14),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.l10n.newHere,
              style: figtree(14, color: context.colors.muted),
            ),
            NLink(
              context.l10n.createAnAccount,
              onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const SignUpPage()),
              ),
            ),
          ],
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
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _terms = false;

  @override
  void initState() {
    super.initState();
    for (final t in [_name, _email, _password]) {
      t.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final t in [_name, _email, _password]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _ready =>
      _name.text.trim().isNotEmpty &&
      _emailOk(_email.text) &&
      NPasswordMeter.score(_password.text) >= 2 &&
      _terms;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _AuthForm(
      title: context.l10n.createYourAccount,
      lead: context.l10n.signUpLead,
      fields: [
        NField(
          label: context.l10n.yourName,
          hint: context.l10n.yourNameHint,
          controller: _name,
          maxLength: 60,
          action: TextInputAction.next,
        ),
        NField(
          label: context.l10n.email,
          hint: context.l10n.emailHint,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          action: TextInputAction.next,
        ),
        NField(
          label: context.l10n.password,
          hint: context.l10n.passwordNewHint,
          controller: _password,
          obscure: true,
          action: TextInputAction.done,
          below: NPasswordMeter(password: _password.text),
        ),
        Semantics(
          checked: _terms,
          enabled: true,
          child: InkWell(
            onTap: () => setState(() => _terms = !_terms),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.fromLTRB(4, 2, 3, 0),
                  decoration: BoxDecoration(
                    color: _terms ? c.primary : Colors.white,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: _terms ? c.primary : const Color(0xFF767676),
                    ),
                  ),
                  child: _terms
                      ? NIcon(NIcons.check, size: 16, color: c.onPrimary)
                      : null,
                ),
                Expanded(
                  child: Text(
                    context.l10n.agreeTerms,
                    style: figtree(14, lh: 1.4, color: c.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      action: NButton(
        label: context.l10n.createAccount,
        onPressed: _ready
            ? () => openPage<void>(context, OtpPage(email: _email.text.trim()))
            : null,
      ),
    );
  }
}

/// Email verification: checks itself on the last digit, shake and error on a
/// wrong code, resend after 30 s.
///
/// The six boxes are drawn over one invisible field. A field per box would lose
/// digits typed quickly, while the keyboard moves from one to the next.
class OtpPage extends StatefulWidget {
  const OtpPage({super.key, required this.email});

  final String email;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> with SingleTickerProviderStateMixin {
  static const _length = 6;
  // Prototype code. Replace with a server check once auth is wired in.
  static const _demoCode = '123456';
  static const _resendSeconds = 30;

  final _form = GlobalKey<_AuthFormState>();
  final _code = TextEditingController();
  final _node = FocusNode();
  late final AnimationController _caret = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  Timer? _ticker;
  int _secondsLeft = _resendSeconds;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _node.addListener(() => setState(() {}));
    _startTicker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _caret.reset() : _caret.repeat();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _caret.dispose();
    _code.dispose();
    _node.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _secondsLeft = _resendSeconds;
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  void _onChanged(String code) {
    setState(() => _error = '');
    if (code.length == _length) _verify();
  }

  void _verify() {
    if (_code.text != _demoCode) {
      // Empty boxes, ready for another try.
      _code.clear();
      _node.requestFocus();
      setState(() => _error = context.l10n.wrongCode);
      _form.currentState?.shake();
      return;
    }
    _node.unfocus();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => DonePage(
          message: context.l10n.emailVerified,
          next: const OnboardingPage(),
        ),
      ),
      (_) => false,
    );
  }

  void _resend() {
    _code.clear();
    _node.requestFocus();
    setState(() => _error = '');
    _startTicker();
    toast(context, context.l10n.newCodeSent(_maskEmail(context, widget.email)));
  }

  Widget _box(int i) {
    final c = context.colors;
    final code = _code.text;
    final active = _node.hasFocus && i == math.min(code.length, _length - 1);
    final filled = i < code.length;
    // The active box lifts 2 px.
    return AnimatedSlide(
      offset: Offset(0, active ? -2 / 58 : 0),
      duration: const Duration(milliseconds: 200),
      curve: _easeOut,
      child: Container(
        width: 46,
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active || filled ? c.primary : c.field,
            width: active ? 2 : 1,
          ),
        ),
        child: filled
            ? Text(code[i], style: figtree(22, w: 700, color: c.text))
            : active
            ? AnimatedBuilder(
                animation: _caret,
                builder: (_, _) => Container(
                  width: 2,
                  height: 28,
                  color: _caret.value < .5 ? c.primary : Colors.transparent,
                ),
              )
            : null,
      ),
    );
  }

  /// Takes the typing, pasting and autofill for all boxes.
  Widget _input() => Semantics(
    label: context.l10n.sixDigitCode,
    child: TextField(
      controller: _code,
      focusNode: _node,
      autofocus: true,
      expands: true,
      maxLines: null,
      showCursor: false,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_length),
      ],
      style: figtree(22, color: Colors.transparent),
      decoration: const InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
      // Typing always continues after the last digit.
      onTap: () =>
          _code.selection = TextSelection.collapsed(offset: _code.text.length),
      onChanged: _onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return _AuthForm(
      key: _form,
      title: context.l10n.checkYourEmail,
      lead: context.l10n.enterCodeSentTo(_maskEmail(context, widget.email)),
      error: _error,
      errorTop: 6,
      fields: [
        const SizedBox(height: 14),
        Stack(
          children: [
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  // Boxes narrow on small phones.
                  for (var i = 0; i < _length; i++) Flexible(child: _box(i)),
                ],
              ),
            ),
            Positioned.fill(child: _input()),
          ],
        ),
      ],
      action: NButton(
        label: context.l10n.verify,
        onPressed: _code.text.length == _length ? _verify : null,
      ),
      after: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 58,
            child: Center(
              child: _secondsLeft > 0
                  ? _Lead(context.l10n.resendIn(_secondsLeft))
                  : NLink(context.l10n.resendCode, onTap: _resend),
            ),
          ),
          const _Demo('Prototype code: **$_demoCode**'),
        ],
      ),
    );
  }
}

/// Asks for the email that gets a reset link.
class ForgotPage extends StatefulWidget {
  const ForgotPage({super.key});

  @override
  State<ForgotPage> createState() => _ForgotPageState();
}

class _ForgotPageState extends State<ForgotPage> {
  final _form = GlobalKey<_AuthFormState>();
  final _email = TextEditingController();
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_emailOk(_email.text)) {
      setState(() => _error = context.l10n.invalidEmail);
      _form.currentState?.shake();
      return;
    }
    setState(() => _error = '');
    openPage<void>(context, ForgotSentPage(email: _email.text.trim()));
  }

  @override
  Widget build(BuildContext context) => _AuthForm(
    key: _form,
    title: context.l10n.resetYourPassword,
    lead: context.l10n.resetLead,
    error: _error,
    fields: [
      NField(
        label: context.l10n.email,
        hint: context.l10n.emailHint,
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        action: TextInputAction.done,
      ),
    ],
    action: NButton(label: context.l10n.sendResetLink, onPressed: _submit),
  );
}

class ForgotSentPage extends StatelessWidget {
  const ForgotSentPage({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) => _DoneFrame(
    title: context.l10n.checkYourInbox,
    lead: context.l10n.resetLinkSent(_maskEmail(context, email)),
    actions: [
      const SizedBox(height: 32),
      NButton(
        label: 'Open reset link (demo)',
        expand: false,
        onPressed: () => openPage<void>(context, const ResetPage()),
      ),
      const SizedBox(height: 10),
      NButton.ghost(
        label: context.l10n.backToSignIn,
        expand: false,
        onPressed: () => _toSignIn(context),
      ),
    ],
  );
}

/// Sign in on top of Welcome, whatever was open before.
void _toSignIn(BuildContext context) => Navigator.of(context)
    .pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const SignInPage()),
      (r) => r.isFirst,
    );

/// New password, typed twice.
class ResetPage extends StatefulWidget {
  const ResetPage({super.key});

  @override
  State<ResetPage> createState() => _ResetPageState();
}

class _ResetPageState extends State<ResetPage> {
  final _password = TextEditingController();
  final _again = TextEditingController();

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
    _again.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final match = _again.text == _password.text;
    final ready = NPasswordMeter.score(_password.text) >= 2 && match;
    return _AuthForm(
      title: context.l10n.chooseNewPassword,
      lead: context.l10n.chooseNewPasswordLead,
      error: _again.text.isNotEmpty && !match
          ? context.l10n.passwordsDiffer
          : '',
      fields: [
        NField(
          label: context.l10n.newPassword,
          hint: context.l10n.passwordNewHint,
          controller: _password,
          obscure: true,
          action: TextInputAction.next,
          below: NPasswordMeter(password: _password.text),
        ),
        NField(
          label: context.l10n.confirmNewPassword,
          hint: context.l10n.typeItAgain,
          controller: _again,
          obscure: true,
          action: TextInputAction.done,
        ),
      ],
      action: NButton(
        label: context.l10n.saveNewPassword,
        onPressed: ready
            ? () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (context) => DonePage(
                    message: context.l10n.passwordUpdated,
                    next: const SignInPage(),
                    toastText: context.l10n.signInWithNewPassword,
                  ),
                ),
                (r) => r.isFirst,
              )
            : null,
      ),
      after: const _Demo(
        'Prototype: this screen opens from the reset link. Passwords must match and be moderate or stronger.',
      ),
    );
  }
}

/// Success step: the ring draws, the tick draws after it, then the screen
/// fades into [next] after 1.4 s.
class DonePage extends StatefulWidget {
  const DonePage({
    super.key,
    required this.message,
    required this.next,
    this.toastText,
  });

  final String message;
  final Widget next;
  final String? toastText;

  @override
  State<DonePage> createState() => _DonePageState();
}

class _DonePageState extends State<DonePage> {
  late final Timer _next = Timer(const Duration(milliseconds: 1400), () {
    if (widget.toastText != null) toast(context, widget.toastText!);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  });

  @override
  void initState() {
    super.initState();
    _next; // starts the countdown
  }

  @override
  void dispose() {
    _next.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _DoneFrame(title: widget.message, lead: context.l10n.takingYouHome);
}

/// Centred ring and tick with a title, a lead and optional buttons.
class _DoneFrame extends StatefulWidget {
  const _DoneFrame({
    required this.title,
    required this.lead,
    this.actions = const [],
  });

  final String title;
  final String lead;
  final List<Widget> actions;

  @override
  State<_DoneFrame> createState() => _DoneFrameState();
}

class _DoneFrameState extends State<_DoneFrame>
    with SingleTickerProviderStateMixin {
  // One second: ring 0-700 ms, tick 600-1000 ms, text rises 0-380 ms.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _started = false;

  Animation<double> _part(double from, double to) => CurvedAnimation(
    parent: _c,
    curve: Interval(from, to, curve: _easeOut),
  );
  late final _ring = _part(0, .7);
  late final _tick = _part(.6, 1);
  late final _text = _part(0, .38);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.disableAnimationsOf(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SkyBackground(
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              topInset(context, 58) + 36,
              24,
              bottomInset(context, 28),
            ),
            child: Column(
              children: [
                CustomPaint(
                  size: const Size.square(96),
                  painter: _RingPainter(
                    ring: _ring,
                    check: _tick,
                    color: context.colors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedBuilder(
                  animation: _text,
                  builder: (_, child) => Opacity(
                    opacity: _text.value,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - _text.value)),
                      child: child,
                    ),
                  ),
                  child: Column(
                    children: [
                      _Heading(widget.title, align: TextAlign.center),
                      const SizedBox(height: 10),
                      _Lead(widget.lead, align: TextAlign.center),
                      if (widget.actions.isEmpty) const SizedBox(height: 20),
                      ...widget.actions,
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
    _trace(canvas, circle, ring.value, 4);
    _trace(canvas, tick, check.value, 5);
  }

  void _trace(Canvas canvas, Path path, double t, double width) {
    if (t <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = width == 5 ? StrokeCap.round : StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.ring != ring || old.check != check;
}
