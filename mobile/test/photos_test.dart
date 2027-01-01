import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/widgets/app_widgets.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/feed/feed_store.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/profile/presentation/settings_pages.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakePhotos fakePhotos() => photos as FakePhotos;

  test('a photo loses its place, size and rotation notes', () {
    final taken = img.Image(width: 400, height: 200)
      ..clear(img.ColorRgb8(200, 80, 40));
    taken.exif.imageIfd['Make'] = 'Phone';
    taken.exif.imageIfd.orientation = 6; // held upright
    taken.exif.gpsIfd.setGpsLocation(latitude: 31.52037, longitude: 74.35875);
    final original = img.encodeJpg(taken);
    expect(img.decodeJpg(original)!.exif.gpsIfd.gpsLatitude, isNotNull);

    final cleaned = cleanPhoto((original, 100));
    final read = img.decodeJpg(cleaned)!;
    expect((read.width, read.height), (50, 100));
    expect(read.exif.isEmpty, isTrue);
    expect(String.fromCharCodes(cleaned), isNot(contains('Exif')));

    expect(
      () => cleanPhoto((Uint8List.fromList([1, 2, 3]), 100)),
      throwsA(isA<UnreadablePhoto>()),
    );
  });

  test('see-through parts become white', () {
    final png = img.encodePng(img.Image(width: 8, height: 8, numChannels: 4));
    final p = img.decodeJpg(cleanPhoto((png, 100)))!.getPixel(4, 4);
    expect(p.r, greaterThan(250));
  });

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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Answers the picker with [count] photos and returns what it was asked for.
  List<int> pick(int count) {
    final asked = <int>[];
    final old = pickPhotos;
    addTearDown(() => pickPhotos = old);
    pickPhotos = (max, {side = 1600}) async {
      asked.add(max);
      return [for (var i = 0; i < count; i++) Uint8List.fromList(tinyPng)];
    };
    return asked;
  }

  testWidgets('a post sends up to four photos, and only once each', (
    tester,
  ) async {
    final asked = pick(2);
    await open(tester, const ComposerPage(type: ComposeType.post));
    await tap(tester, find.text('Add photo'));
    await tap(tester, find.text('Add photo'));
    expect(asked, [4, 2]);
    expect(find.text('Add photo'), findsNothing);
    await tap(tester, find.byTooltip('Remove photo').first);
    expect(find.text('Add photo'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Look');
    await tester.pump();
    fakePhotos().failAfter = 1;
    await tap(tester, find.text('Publish'));
    expect(find.textContaining('Could not connect'), findsOneWidget);
    expect(fakePhotos().uploads, 1);

    await tap(tester, find.text('Publish'));
    expect(fakePhotos().uploads, 3);
    expect((feed as FakeFeed).calls.last, 'publish Look [me/1, me/2, me/3]');
    expect(feedStore.posts.first.media, ['me/1', 'me/2', 'me/3']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('several photos are swiped through, one has no counter', (
    tester,
  ) async {
    await open(
      tester,
      const Scaffold(
        body: NPhotos(paths: ['u1/1', 'u1/2', 'u1/3'], who: 'Ravi P.'),
      ),
    );
    expect(find.text('1/3'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);

    await open(
      tester,
      const Scaffold(
        body: NPhotos(paths: ['u1/1'], who: 'Ravi P.', crop: true),
      ),
    );
    expect(find.byType(NPhoto), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
  });

  testWidgets('an unreadable photo says so', (tester) async {
    pick(0);
    pickPhotos = (max, {side = 1600}) => throw UnreadablePhoto();
    await open(tester, const ComposerPage(type: ComposeType.post));
    await tap(tester, find.text('Add photo'));
    expect(find.textContaining('couldn’t read that photo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the profile picture is replaced, then removed', (tester) async {
    pick(1);
    await open(tester, const EditProfilePage());
    expect(find.byType(NAvatar), findsNothing);
    await tap(tester, find.text('Change photo'));
    expect(store.avatar, 'me/1');
    await tester.pump(const Duration(seconds: 5));

    await tap(tester, find.text('Change photo'));
    await tap(tester, find.text('Choose a photo'));
    expect(store.avatar, 'me/2');
    expect(fakePhotos().removed, ['me/1']);
    await tester.pump(const Duration(seconds: 5));

    // The old picture stays when the change does not get through.
    (profiles as FakeProfiles).failure = Failure.offline;
    await tap(tester, find.text('Change photo'));
    await tap(tester, find.text('Remove photo'));
    expect(store.avatar, 'me/2');
    expect(fakePhotos().removed, ['me/1']);
    await tester.pump(const Duration(seconds: 5));

    await tap(tester, find.text('Change photo'));
    await tap(tester, find.text('Remove photo'));
    expect(store.avatar, null);
    expect(fakePhotos().removed, ['me/1', 'me/2']);
    await tester.pump(const Duration(seconds: 5));
  });
}
