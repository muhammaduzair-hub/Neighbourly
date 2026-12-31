import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app font, so text has its real size in every test.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = File('assets/fonts/Figtree.ttf').readAsBytesSync();
  await (FontLoader(
    'Figtree',
  )..addFont(Future.value(ByteData.sublistView(font)))).load();
  await testMain();
}
