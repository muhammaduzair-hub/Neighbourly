import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/data/backend.dart';
import 'core/state/app_state.dart';
import 'core/state/session.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_widgets.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_pages.dart';
import 'features/shell/presentation/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initBackend();
  if (auth.signedIn) unawaited(startSession());
  runApp(
    NeighbourlyApp(
      home: auth.signedIn ? const HomeShell() : const WelcomePage(),
    ),
  );
}

class NeighbourlyApp extends StatefulWidget {
  const NeighbourlyApp({super.key, this.home = const WelcomePage()});

  final Widget home;

  @override
  State<NeighbourlyApp> createState() => _NeighbourlyAppState();
}

class _NeighbourlyAppState extends State<NeighbourlyApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final StreamSubscription<void> _sessionEnded;

  @override
  void initState() {
    super.initState();
    _sessionEnded = auth.sessionEnded.listen((_) => _onSessionEnded());
  }

  @override
  void dispose() {
    _sessionEnded.cancel();
    super.dispose();
  }

  Future<void> _onSessionEnded() async {
    // This can happen before the first frame.
    if (_navigator.currentState == null) {
      await WidgetsBinding.instance.endOfFrame;
    }
    final nav = _navigator.currentState;
    if (nav == null || !nav.mounted) return;
    toWelcome(nav);
    toast(nav.context, nav.context.l10n.sessionEnded);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (_, mode, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'Neighbourly',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        // Not AppLocalizations.localizationsDelegates: that list uses the
        // material_ui package, while the app is built on flutter/material.dart.
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        // No app bar sets the status bar style, so match it to the sky here.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: child!,
        ),
        home: widget.home,
      ),
    );
  }
}
