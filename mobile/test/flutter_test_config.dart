import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/messages/data/activity_repository.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';

import 'fake_auth.dart';
import 'fake_data.dart';

/// Loads the app font, so text has its real size in every test, and keeps
/// tests off the network.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = File('assets/fonts/Figtree.ttf').readAsBytesSync();
  await (FontLoader(
    'Figtree',
  )..addFont(Future.value(ByteData.sublistView(font)))).load();
  auth = FakeAuth();
  // Every test starts signed in as Amina, with posts, help requests, events
  // and services nearby.
  setUp(() async {
    profiles = FakeProfiles();
    feed = FakeFeed();
    photos = FakePhotos();
    helpData = FakeHelp();
    serviceData = FakeServices();
    orderData = FakeOrders();
    eventData = FakeEvents();
    chatData = FakeChats();
    activityData = FakeActivity();
    await startSession();
  });
  tearDown(endSession);
  await testMain();
}
