import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_pages.dart';
import 'l10n/l10n.dart';

void main() {
  runApp(const NeighbourlyApp());
}

class NeighbourlyApp extends StatelessWidget {
  const NeighbourlyApp({super.key, this.home = const WelcomePage()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (_, mode, _) => MaterialApp(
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
        home: home,
      ),
    );
  }
}
