import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/core/share.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/core/widgets/app_widgets.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:neighbourly/features/feed/feed_store.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/messages/presentation/chat_page.dart';
import 'package:neighbourly/features/profile/data/export.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/profile/presentation/settings_pages.dart';
import 'package:neighbourly/main.dart';

import 'fake_auth.dart';
import 'fake_data.dart';

void main() {
  FakeProfiles fake() => profiles as FakeProfiles;

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(NeighbourlyApp(home: home));
    await tester.pumpAndSettle();
  }

  Future<void> flip(WidgetTester tester, String label) async {
    final toggle = find.byWidgetPredicate(
      (w) => w is NToggle && w.label == label,
    );
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets('switches are saved, and the name follows', (tester) async {
    await open(tester, const EditProfilePage());
    expect(find.text('Neighbours see “Amina K.”.'), findsOneWidget);
    await flip(tester, 'Show my full name');
    expect(find.text('Neighbours see “Amina Khan”.'), findsOneWidget);
    expect(
      fake().calls.last,
      startsWith('saveSettings showEvents fullName showRating news.post'),
    );
    await flip(tester, 'Phone');
    expect(
      fake().calls.last,
      startsWith('saveSettings showEvents fullName showRating contactPhone'),
    );
    // They are there again after signing in.
    endSession();
    await startSession();
    expect(store.flags['fullName'], isTrue);
    expect(store.flags['contactPhone'], isTrue);
    expect(store.flags['contactEmail'], isFalse);
  });

  testWidgets('news about posts can be switched off', (tester) async {
    await open(tester, const NotificationSettingsPage());
    await flip(tester, 'Posts');
    expect(fake().calls.last, endsWith('news.help news.event news.order'));
    expect(store.flags['news.post'], isFalse);
  });

  testWidgets('a switch that is not saved goes back', (tester) async {
    await open(tester, const EditProfilePage());
    fake().failure = Failure.offline;
    await flip(tester, 'Show my full name');
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(store.flags['fullName'], isFalse);
    expect(find.text('Neighbours see “Amina K.”.'), findsOneWidget);
    await finish(tester);
  });

  test('nothing is saved before the switches are known', () async {
    endSession();
    expect(store.flags['showEvents'], isNull);
    fake().calls.clear();
    await expectLater(toggleSetting('fullName'), throwsA(Failure.offline));
    expect(fake().calls, isEmpty);
  });

  test('the last of several quick changes wins', () async {
    await Future.wait([
      for (var i = 0; i < 3; i++) toggleSetting('fullName'),
      toggleSetting('showEvents'),
    ]);
    expect(fake().settings['fullName'], isTrue);
    expect(fake().settings['showEvents'], isFalse);
    expect(store.shownName, 'Amina Khan');
  });

  test('what I share carries the name neighbours see', () async {
    await feedStore.publish(store.shownName, 'Hello');
    expect(feedStore.posts.first.who, 'Amina K.');
    await saveProfile(name: 'Amina Malik', bio: '', city: '', hood: '');
    expect(store.shownName, 'Amina M.');
  });

  test(
    'the copy holds the data and the photos, and is not left behind',
    () async {
      late File zip;
      await exportMyData((file) async {
        zip = file;
        final files = ZipDecoder().decodeBytes(file.readAsBytesSync());
        expect(files.map((f) => f.name), ['data.json', 'photos/a.jpg']);
        final data = jsonDecode(utf8.decode(files.first.content));
        expect(data['profile'], {'full_name': 'Amina Khan'});
        expect(files.last.content, tinyPng);
      });
      expect(zip.parent.existsSync(), isFalse);
      await expectLater(
        exportMyData((file) async {
          zip = file;
          throw Failure.offline;
        }),
        throwsA(Failure.offline),
      );
      expect(zip.parent.existsSync(), isFalse);
    },
  );

  testWidgets('asking for a copy', (tester) async {
    final shared = <String>[];
    final old = share;
    addTearDown(() => share = old);
    share = (_, {text, file}) async => shared.add(file!.path);
    await open(tester, const AccountPage());
    Future<void> ask() async {
      await tester.tap(find.text('Download my data'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Get my copy'));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
    }

    fake().failure = Failure.offline;
    await ask();
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(shared, isEmpty);
    await finish(tester);
    await ask();
    expect(shared.single, endsWith('.zip'));
    expect(find.text('Download my data'), findsOneWidget);
  });

  testWidgets('deleting the account', (tester) async {
    await open(tester, const DeleteAccountPage());
    final button = find.text('Delete my account');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(fake().calls, isNot(contains('deleteAccount')));

    // Not reached: the account stays, and it can be tried again.
    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pumpAndSettle();
    (photos as FakePhotos).removeFailure = Failure.offline;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(fake().calls, isNot(contains('deleteAccount')));
    expect(store.profileLoaded, isTrue);
    await finish(tester);

    (auth as FakeAuth).calls.clear();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect((photos as FakePhotos).allRemoved, isTrue);
    expect(fake().calls.last, 'deleteAccount');
    expect((auth as FakeAuth).calls, ['signOut']);
    expect(store.profileLoaded, isFalse);
    expect(find.text('Your account was deleted.'), findsOneWidget);
    expect(find.byType(DeleteAccountPage), findsNothing);
    await finish(tester);
  });

  testWidgets('too many new conversations', (tester) async {
    await open(tester, ChatPage.about(store.neighbours().last));
    (chatData as FakeChats).failure = Failure.tooManyChats;
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'You have contacted 10 new people in 24 hours. Try again later.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextField, 'Hello'), findsOneWidget);
    await finish(tester);
  });
}
