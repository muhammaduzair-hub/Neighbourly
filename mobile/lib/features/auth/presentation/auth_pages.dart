import 'package:flutter/material.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../../shell/presentation/home_shell.dart';

/// Welcome, sign in and sign up (prototype `welcome`, `signin`, `signup`). UI only: no auth call yet.

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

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
              const _Mark(),
              const SizedBox(height: 22),
              Text(
                'Your Neighbourhood. Your Community. Your Opportunities.',
                style: t.textTheme.displaySmall,
              ),
              const SizedBox(height: 10),
              Text(
                'Connect with the people next door, help each other out, and find trusted local services.',
                style: t.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const Spacer(),
              NButton(
                label: 'Create account',
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SignUpPage())),
              ),
              const SizedBox(height: 10),
              NButton(
                label: 'I already have an account',
                ghost: true,
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SignInPage())),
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
        const NField(label: 'Email', hint: 'name@example.com'),
        const SizedBox(height: 16),
        const NField(
          label: 'Password',
          hint: 'At least 8 characters',
          obscure: true,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {},
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 8),
        NButton(
          label: 'Sign in',
          onPressed: () => Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const HomeShell()),
            (_) => false,
          ),
        ),
      ],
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
        const NField(label: 'Your name', hint: 'As neighbours know you'),
        const SizedBox(height: 16),
        const NField(label: 'Email', hint: 'name@example.com'),
        const SizedBox(height: 16),
        const NField(
          label: 'Password',
          hint: 'At least 8 characters',
          obscure: true,
        ),
        const SizedBox(height: 20),
        NButton(
          label: 'Continue',
          onPressed: () => Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const OnboardingPage()),
            (_) => false,
          ),
        ),
      ],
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
    required this.footer,
  });

  final String title;
  final String lead;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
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
            const SizedBox(height: 24),
            footer,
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
