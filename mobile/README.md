# neighbourly

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Languages

All UI text is in `lib/l10n/app_en.arb` and is read with `context.l10n.<key>`.
To add a language, for example Urdu:

1. Copy `lib/l10n/app_en.arb` to `lib/l10n/app_ur.arb`, set `"@@locale": "ur"`
   and translate the values. Keep the `{placeholders}` and leave out the `@key`
   entries. A missing text is shown in English.
2. Add `ur` to `CFBundleLocalizations` in `ios/Runner/Info.plist`.
3. Run `flutter gen-l10n` (`flutter run` and `flutter build` do it too).

The app follows the phone's language and falls back to English.
