import 'dart:async';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/area.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/data/photos.dart';
import 'package:neighbourly/core/data/text.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/core/widgets/app_widgets.dart';
import 'package:neighbourly/features/auth/data/auth_repository.dart';
import 'package:neighbourly/features/auth/presentation/auth_pages.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/events/data/event_repository.dart';
import 'package:neighbourly/features/events/presentation/event_page.dart';
import 'package:neighbourly/features/explore/data/help_repository.dart';
import 'package:neighbourly/features/explore/presentation/help_page.dart';
import 'package:neighbourly/features/orders/order_store.dart';
import 'package:neighbourly/features/orders/presentation/order_page.dart';
import 'package:neighbourly/features/provider/presentation/provider_page.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthApiException, AuthSessionMissingException, PostgrestException;
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/explore/presentation/service_page.dart';
import 'package:neighbourly/features/feed/data/feed_repository.dart';
import 'package:neighbourly/features/feed/feed_store.dart';
import 'package:neighbourly/features/feed/presentation/feed_page.dart';
import 'package:neighbourly/features/feed/presentation/post_page.dart';
import 'package:neighbourly/features/messages/data/chat_repository.dart';
import 'package:neighbourly/features/messages/presentation/chat_page.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/onboarding/presentation/onboarding_page.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/profile/presentation/settings_pages.dart';
import 'package:neighbourly/main.dart';

import 'fake_auth.dart';
import 'fake_data.dart';

/// Publishing waits for [hold].
class SlowFeed extends FakeFeed {
  final hold = Completer<void>();

  @override
  Future<Post> publish(
    String who,
    String text, [
    List<String> media = const [],
    String? key,
  ]) async {
    await hold.future;
    return super.publish(who, text, media, key);
  }
}

/// A server that keeps posts. Pages wait for [hold], with what was there when
/// they were asked for.
class KeptFeed extends FakeFeed {
  Completer<void>? hold;

  @override
  Future<List<Post>> page({Post? after}) async {
    final list = await super.page(after: after);
    await hold?.future;
    return list;
  }

  @override
  Future<Post> publish(
    String who,
    String text, [
    List<String> media = const [],
    String? key,
  ]) async {
    final post = await super.publish(who, text, media, key);
    posts.insert(0, post);
    return post;
  }
}

/// Lists wait for [hold] or fail; changes work.
class FlakyServices extends FakeServices {
  Completer<void>? hold;
  bool offline = false;

  @override
  Future<List<Service>> nearby() async {
    if (offline) throw Failure.offline;
    final list = await super.nearby();
    await hold?.future;
    return list;
  }
}

/// Changes work, but what became of them cannot be loaded.
class WriteOnlyEvents extends FakeEvents {
  @override
  Future<NearbyEvent?> one(String id) => throw Failure.offline;
}

class WriteOnlyHelp extends FakeHelp {
  bool offline = false;

  @override
  Future<HelpRequest?> one(String id) =>
      offline ? throw Failure.offline : super.one(id);
}

class SlowProfiles extends FakeProfiles {
  final hold = Completer<void>();

  @override
  Future<Profile> load() async {
    await hold.future;
    return super.load();
  }
}

/// Saves take until [hold].
class SlowSaves extends FakeProfiles {
  final hold = Completer<void>();

  @override
  Future<String> save({
    required String name,
    required String bio,
    required String city,
    required String hood,
  }) async {
    await hold.future;
    return super.save(name: name, bio: bio, city: city, hood: hood);
  }

  @override
  Future<void> saveWorkDays(Set<int> days) => hold.future;
  @override
  Future<void> saveAvatar(String? path) => hold.future;
  @override
  Future<void> block(String id) => hold.future;
  @override
  Future<void> mute(String id, {int? hours}) => hold.future;
}

/// What negative testing found, see docs/BUG_REPORT.md.
void main() {
  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2600);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(NeighbourlyApp(home: const Scaffold()));
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => home)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  test('initials never cut an emoji in half', () {
    expect(initialsOf('😀 Ali'), '😀A');
    expect(initialsOf('Ali 🌻'), 'A🌻');
    expect(initialsOf('👩‍👧 mia'), '👩‍👧M');
    expect(initialsOf('amina khan'), 'AK');
  });

  test('an answer the app cannot read is an error, not a crash', () {
    expect(
      guard(
        () async => List<String>.from([
          ['a.jpg'],
        ]),
      ),
      throwsA(Failure.other),
    );
  });

  testWidgets('a form cannot be left while it is publishing', (tester) async {
    final slow = feed = SlowFeed();
    await open(tester, const ComposerPage(type: ComposeType.post));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await tester.tap(find.text('Publish'));
    await tester.pump();

    await tester.tap(find.byTooltip('Close'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Discard draft'), findsNothing);
    expect(find.textContaining('Still sending'), findsOneWidget);
    await tester.binding.handlePopRoute(); // the back button of the phone
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ComposerPage), findsOneWidget);

    slow.hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ComposerPage), findsNothing);
    await finish(tester);
  });

  testWidgets('trying a post again is the same post, a changed one is not', (
    tester,
  ) async {
    final fake = feed as FakeFeed;
    await open(tester, const ComposerPage(type: ComposeType.post));
    Future<void> publish(String text, {required bool works}) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      fake.failure = works ? null : Failure.offline;
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      await finish(tester);
    }

    await publish('Hello', works: false);
    await publish('Hello', works: false);
    await publish('Hello you', works: true);
    final [first, second, third] = fake.keys;
    expect(first, isNotNull);
    expect(second, first);
    expect(third, isNot(first));
  });

  test('a post that was there already is shown once', () async {
    await feedStore.publish('Amina', 'Hello', const [], 'same');
    await feedStore.publish('Amina', 'Hello', const [], 'same');
    expect(feedStore.posts.where((p) => p.text == 'Hello').length, 1);
  });

  testWidgets('comments keep their id until they got through', (tester) async {
    final fake = feed as FakeFeed;
    await open(tester, PostPage(post: feedStore.posts.first));
    Future<void> send({required bool works}) async {
      await tester.enterText(find.byType(TextField), 'Yes');
      await tester.pump();
      fake.failure = works ? null : Failure.offline;
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      await finish(tester);
    }

    await send(works: false);
    await send(works: true);
    await send(works: true); // saying the same twice is allowed
    final [first, second, third] = fake.keys;
    expect(first, isNotNull);
    expect(second, first);
    expect(third, isNot(first));
  });

  testWidgets('so do messages to everyone going', (tester) async {
    final fake = eventData as FakeEvents;
    await open(tester, OrganiserPage(event: nearbyStore.eventById('e3')!));
    await tester.enterText(find.byType(TextField).last, 'Bring a pen');
    for (final works in [false, true]) {
      fake.failure = works ? null : Failure.offline;
      await tester.tap(find.text('Post to discussion'));
      await tester.pumpAndSettle();
      await finish(tester);
    }
    expect(fake.keys.first, isNotNull);
    expect(fake.keys.toSet().length, 1);
  });

  testWidgets('a message that is waiting goes with its account', (
    tester,
  ) async {
    final chats = chatData as FakeChats..hold = Completer();
    await open(tester, const ChatPage(personId: 'uh1', name: 'Ravi Patel'));
    for (final text in ['one', 'two']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.tap(find.text('Send'));
      await tester.pump();
    }
    await tester.pumpWidget(const SizedBox());
    endSession();
    profiles = FakeProfiles();
    await startSession(); // somebody else
    chats.calls.clear();
    chats.hold!.complete();
    await tester.pump(const Duration(seconds: 1));
    expect(chats.calls.where((c) => c.contains('two')), isEmpty);
  });

  group('a switch whose save fails', () {
    late FakeProfiles fake;
    setUp(() => fake = profiles as FakeProfiles);

    test('ends where it was after tapping it on and off', () async {
      final was = store.flags['fullName'] ?? false;
      fake.failure = Failure.offline; // only the first save
      await Future.wait([
        for (var i = 0; i < 2; i++)
          toggleSetting('fullName').catchError((_) {}),
      ]);
      expect(store.flags['fullName'], was);
      expect(fake.settings['fullName'], was);
    });

    test('does not take others with it', () async {
      final was = store.flags['fullName'] ?? false;
      final events = store.flags['showEvents'] ?? false;
      fake.failure = Failure.offline;
      await Future.wait([
        toggleSetting('fullName').catchError((_) {}),
        toggleSetting('showEvents'),
      ]);
      expect(store.flags['fullName'], was);
      expect(fake.settings['fullName'], was);
      expect(store.flags['showEvents'], !events);
      expect(fake.settings['showEvents'], !events);
    });
  });

  testWidgets('a service is only requested at the price on screen', (
    tester,
  ) async {
    final fake = serviceData as FakeServices;
    final service = nearbyStore.services.firstWhere((s) => s.price != null);
    await open(tester, ServiceRequestPage(service: service));
    await tester.tap(find.byType(NPickField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Morning'));
    await tester.pump();

    fake.rows[fake.rows.indexWhere((s) => s.id == service.id)] = Service(
      id: service.id,
      providerId: service.providerId,
      who: service.who,
      km: service.km,
      title: service.title,
      category: service.category,
      text: service.text,
      price: 9999,
      radiusKm: service.radiusKm,
      workDays: service.workDays,
    );
    final orders = orderData as FakeOrders..failure = Failure.changed;
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(orders.calls.last, contains('|${service.price}'));
    expect(find.textContaining('9,999'), findsWidgets);
    expect(find.textContaining('price has changed'), findsOneWidget);
    expect(find.byType(ServiceRequestPage), findsOneWidget);
    await finish(tester);

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(orders.calls, contains(contains('|9999')));
    expect(find.byType(ServiceRequestPage), findsNothing);
    await finish(tester);
  });

  testWidgets('the code page confirms the name and password just typed', (
    tester,
  ) async {
    final fake = auth = FakeAuth();
    await open(tester, const SignUpPage());
    await tester.enterText(find.byType(TextField).at(0), 'Vera Victim');
    await tester.enterText(find.byType(TextField).at(1), 'v@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'Maple2026x');
    await tester.tap(find.textContaining('I agree'));
    await tester.pump();
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, FakeAuth.code);
    await tester.pump(const Duration(seconds: 1));
    expect(fake.calls.last, 'verifyCode v@example.com|Vera Victim|Maple2026x');
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  group('a refresh that started earlier keeps', () {
    late KeptFeed server;
    setUp(() => server = feed = KeptFeed());

    /// Makes [change] while a refresh is under way.
    Future<void> during(Future<void> Function() change) async {
      server.hold = Completer();
      final refresh = feedStore.load();
      await pumpEventQueue();
      await change();
      server.hold!.complete();
      await refresh;
      expect(feedStore.loading, isFalse);
    }

    test('a new post', () async {
      await during(() => feedStore.publish('Amina', 'Hello', const [], 'n'));
      expect(feedStore.posts.where((p) => p.text == 'Hello').length, 1);
    });

    test('a deleted post away', () async {
      await during(() async {
        server.posts.removeWhere((p) => p.id == 'p2');
        await feedStore.delete(feedStore.posts.firstWhere((p) => p.id == 'p2'));
      });
      expect(feedStore.posts.map((p) => p.id), ['p3', 'p1']);
    });

    test('a blocked neighbour away', () async {
      await during(() async {
        server.posts.removeWhere((p) => p.authorId == 'u2');
        await blockPerson('u2', 'Nadia Sol');
      });
      expect(feedStore.posts.map((p) => p.authorId), ['u3', 'u1']);
    });

    test('a like, also when the answer comes first', () async {
      final post = feedStore.posts.first;
      final like = feedStore.toggleLike(post);
      // The refresh brings a copy from before the like.
      feedStore.posts = [
        Post(
          id: post.id,
          authorId: post.authorId,
          who: post.who,
          text: post.text,
          at: post.at,
          likes: 12,
        ),
      ];
      await like;
      expect(
        (feedStore.posts.single.liked, feedStore.posts.single.likes),
        (true, 13),
      );
    });

    test('a deleted service away', () async {
      final services = serviceData = FlakyServices()..hold = Completer();
      final refresh = nearbyStore.load();
      await pumpEventQueue();
      await services.delete('s3');
      final answer = services.hold!;
      services.hold = null;
      await nearbyStore.syncServices();
      answer.complete();
      await refresh;
      expect(nearbyStore.serviceById('s3'), isNull);
      expect(nearbyStore.loading, isFalse);
    });
  });

  testWidgets('the photo counter belongs to its post', (tester) async {
    Post post(String id, int photos) => Post(
      id: id,
      authorId: 'u',
      who: 'Ravi Patel',
      text: id,
      at: DateTime.now(),
      media: [for (var i = 0; i < photos; i++) '$id/$i'],
    );
    (feed as FakeFeed).posts
      ..clear()
      ..addAll([post('four', 4), post('two', 2)]);
    await feedStore.load();
    await open(tester, const HomeShell());
    for (var i = 0; i < 3; i++) {
      await tester.fling(
        find.byType(PageView).first,
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('4/4'), findsOneWidget);
    await feedStore.delete(feedStore.posts.first);
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
  });

  group('a change that worked says so when only the reload fails:', () {
    testWidgets('organiser tools', (tester) async {
      final events = eventData = WriteOnlyEvents();
      await open(tester, OrganiserPage(event: nearbyStore.eventById('e3')!));
      await tester.enterText(find.byType(TextField).last, 'Bring a pen');
      await tester.tap(find.text('Post to discussion'));
      await tester.pumpAndSettle();
      expect(events.calls.last, 'addComment e3 Bring a pen');
      expect(find.textContaining('Could not connect'), findsNothing);
      expect(find.text('Bring a pen'), findsNothing);
      await finish(tester);
    });

    testWidgets('going to an event', (tester) async {
      eventData = WriteOnlyEvents();
      await open(tester, WaitlistPage(event: nearbyStore.eventById('e1')!));
      await tester.tap(find.byType(NButton));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Could not connect'), findsNothing);
      await finish(tester);
    });

    testWidgets('copying a service', (tester) async {
      serviceData = FlakyServices()..offline = true;
      await open(tester, const ProviderPage());
      await tester.tap(find.text('Duplicate').first);
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Could not connect'), findsNothing);
      expect(find.textContaining('Copy created'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('working days', (tester) async {
      serviceData = FlakyServices()..offline = true;
      await open(tester, const AvailabilityPage());
      await tester.tap(find.text('Save availability'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Could not connect'), findsNothing);
      await finish(tester);
    });

    testWidgets('resolving a request', (tester) async {
      final help = helpData = WriteOnlyHelp();
      await open(tester, HelpPage(help: nearbyStore.helpById('h3')!));
      help.offline = true;
      await tester.tap(find.text('Mark resolved'));
      await tester.pump(const Duration(seconds: 1));
      expect(help.calls, contains('resolve h3'));
      expect(find.textContaining('resolved'), findsWidgets);
      await finish(tester);
    });
  });

  test('saving twice quickly saves once', () async {
    final post = feedStore.posts.first;
    final done = await Future.wait([
      feedStore.toggleSaved(post),
      feedStore.toggleSaved(post),
    ]);
    expect(done, [true, false]);
    expect(post.saved, isTrue);
    expect(
      (feed as FakeFeed).calls.where((c) => c.startsWith('save ')).length,
      1,
    );
  });

  test('filters go with their account', () {
    store
      ..serviceCats.add('Plumber')
      ..servicePrice = 'Quote'
      ..ratedOnly = true
      ..helpCats.add('Moving help')
      ..helpNewestFirst = false;
    endSession();
    expect(
      (store.serviceCats, store.servicePrice, store.ratedOnly).toString(),
      '({}, Any, false)',
    );
    expect((store.helpCats.isEmpty, store.helpNewestFirst), (true, true));
  });

  testWidgets('a radius chosen while the profile loads stays', (tester) async {
    endSession();
    final slow = profiles = SlowProfiles();
    slow.failure = Failure.offline; // and the first try fails
    final first = startSession();
    radiusKm.value = 10;
    slow.hold.complete();
    expect(await first, isFalse);
    await refreshFeed();
    expect(radiusKm.value, 10);
    await tester.pump(const Duration(seconds: 1));
    expect(slow.calls, contains('saveRadius 10'));
    expect(radiusKm.value, 10);
  });

  testWidgets('a code sent a moment ago can still be entered', (tester) async {
    final fake = auth = FakeAuth();
    await open(tester, const ForgotPage());
    Future<void> send(String email) async {
      await tester.enterText(find.byType(TextField), email);
      await tester.tap(find.text('Send code'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await send('v@example.com');
    expect(find.byType(OtpPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    fake.failure = AuthFailure.tooManyAttempts;
    await send('v@example.com');
    expect(find.byType(OtpPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Too many'), findsNothing);

    // Somebody else got no code.
    fake.failure = AuthFailure.tooManyAttempts;
    await send('other@example.com');
    expect(find.byType(OtpPage), findsNothing);
    expect(find.textContaining('Too many'), findsOneWidget);
  });

  testWidgets('also the one of a sign-up', (tester) async {
    final fake = auth = FakeAuth();
    await open(tester, const SignUpPage());
    await tester.enterText(find.byType(TextField).at(0), 'Vera');
    await tester.enterText(find.byType(TextField).at(1), 'w@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'Maple2026x');
    await tester.tap(find.textContaining('I agree'));
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Create account').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(OtpPage), findsOneWidget);
      await tester.tap(find.byTooltip('Back').last);
      await tester.pump(const Duration(seconds: 1));
      fake.failure = AuthFailure.tooManyAttempts;
    }
  });

  testWidgets('text is counted the way the database does', (tester) async {
    final text = TextEditingController();
    addTearDown(text.dispose);
    await open(
      tester,
      Scaffold(
        body: Column(
          children: [
            NField(
              label: 'Text',
              controller: text,
              maxLength: 500,
              showCount: true,
            ),
            NInlineInput(
              hint: 'x',
              button: 'Send',
              maxLength: 300,
              onSend: (_) {},
            ),
          ],
        ),
      ),
    );
    Future<String> type(int field, String s) async {
      final box = find.byType(TextField).at(field);
      await tester.enterText(box, s);
      await tester.pump();
      return tester.widget<TextField>(box).controller!.text;
    }

    await type(0, '😀' * 300);
    expect(find.text('300/500'), findsOneWidget);
    const family = '👨‍👩‍👧‍👦'; // 7 of what the database counts
    expect(await type(0, family * 200), family * 71);
    expect(find.text('497/500'), findsOneWidget);
    expect(await type(1, family * 200), family * 42);
    expect(await type(0, 'a' * 600), 'a' * 500);
    // Typing in the middle of a full text does not push out its end.
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: 'b${'a' * 500}',
        selection: const TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(text.text, 'a' * 500);
  });

  group('a booked order', () {
    Future<void> show(WidgetTester tester, ServiceOrder order) async {
      (orderData as FakeOrders).set(order);
      await orderStore.load();
      await open(tester, OrderPage(id: order.id));
    }

    ServiceOrder booked(int hours) => FakeOrders.order(
      'o2',
      OrderStatus.scheduled,
      selling: true,
      amount: 900,
      scheduledAt: DateTime.now().add(Duration(hours: hours)),
    );

    testWidgets('is not started days ahead', (tester) async {
      await show(tester, booked(48));
      expect(find.text('Start work'), findsNothing);
      expect(find.textContaining('12 hours'), findsOneWidget);
      expect(find.text('Cancel booking'), findsOneWidget);
    });

    testWidgets('but on the day', (tester) async {
      await show(tester, booked(11));
      expect(find.text('Start work'), findsOneWidget);
    });

    testWidgets('is for a day the provider works', (tester) async {
      await show(
        tester,
        FakeOrders.order(
          'o1',
          OrderStatus.accepted,
          amount: 900,
          workDays: {DateTime.monday},
        ),
      );
      await tester.tap(find.text('Pick a date'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(NPickField));
      await tester.pumpAndSettle();
      final open = tester
          .widget<CalendarDatePicker>(find.byType(CalendarDatePicker))
          .selectableDayPredicate!;
      expect(open(DateTime(2027, 1, 4)), isTrue);
      expect(open(DateTime(2027, 1, 5)), isFalse);
    });
  });

  test('blocking someone brings the new places at events', () async {
    final calls = (eventData as FakeEvents).calls..clear();
    await blockPerson('u2', 'Nadia Sol');
    await pumpEventQueue();
    expect(calls, contains('nearby'));
  });

  test('a suspended account is told why', () {
    expect(
      guard<void>(
        () async => throw const PostgrestException(message: '', code: 'NB403'),
      ),
      throwsA(Failure.suspended),
    );
  });

  test('text that nobody can see is no text', () {
    for (final blank in ['', ' \n', '\u{A0}', '\u{200B}', '\u{3164}\u{2800}']) {
      expect(blank.clean, '', reason: blank.runes.toString());
    }
    for (final (text, clean) in [
      (' a ', 'a'),
      ('👩‍👧', '👩‍👧'),
      ('.', '.'),
    ]) {
      expect(text.clean, clean);
    }
  });

  testWidgets('a post or comment needs text that can be seen', (tester) async {
    bool ready() =>
        tester
            .widget<NButton>(find.widgetWithText(NButton, 'Publish'))
            .onPressed !=
        null;
    await open(tester, const ComposerPage(type: ComposeType.post));
    await tester.enterText(find.byType(TextField), '\u{200B}\u{3164}');
    await tester.pump();
    expect(ready(), isFalse);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    expect(ready(), isTrue);

    await open(tester, PostPage(post: feedStore.posts.first));
    await tester.enterText(find.byType(TextField), '\u{2800}');
    await tester.tap(find.text('Post').last);
    await tester.pumpAndSettle();
    expect(
      (feed as FakeFeed).calls.where((c) => c.startsWith('addComment')),
      isEmpty,
    );
  });

  test('a like given in Saved posts shows on Home', () async {
    final saved = (await feed.saved()).single;
    final home = feedStore.posts.firstWhere((p) => p.id == saved.id);
    await feedStore.toggleLike(saved);
    expect((home.liked, home.likes), (true, 13));
  });

  group('the next person does not see what was saved before:', () {
    for (final (what, save) in <(String, Future<void> Function())>[
      (
        'profile',
        () => saveProfile(name: 'Old', bio: 'Old', city: 'Old', hood: 'Old'),
      ),
      ('days', () => saveWorkDays({1})),
      ('picture', () => saveAvatar(Uint8List(0))),
      ('blocked', () => blockPerson('u2', 'Nadia Sol')),
      ('muted', () => mutePerson('u2', 'Nadia Sol')),
    ]) {
      test(what, () async {
        final slow = profiles = SlowSaves();
        final saving = save();
        await pumpEventQueue();
        endSession();
        slow.hold.complete();
        await saving;
        expect(
          (store.name, store.bio, store.city, store.hood, store.avatar),
          ('', '', '', '', null),
        );
        expect([...store.workDays, ...store.blocked.keys], isEmpty);
        expect(store.muted, isEmpty);
      });
    }

    test('area', () async {
      final found = Completer<Area>();
      final before = readArea;
      addTearDown(() => readArea = before);
      readArea = () => found.future;
      final saving = useCurrentArea();
      endSession();
      found.complete((lat: 1.0, lng: 1.0));
      await saving;
      expect(store.hasArea, isFalse);
      expect(
        (profiles as FakeProfiles).calls,
        isNot(contains(startsWith('saveArea'))),
      );
    });
  });

  testWidgets('help is not asked for a time that has passed', (tester) async {
    await open(tester, const ComposerPage(type: ComposeType.help));
    expect(find.textContaining('time in the future'), findsNothing);
    await tester.tap(find.byType(NPickField).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // today
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final boxes = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(boxes.at(0), '12');
    await tester.enterText(boxes.at(1), '00');
    await tester.tap(find.text('AM'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('time in the future'), findsOneWidget);
  });

  testWidgets('a form that was only opened has nothing to discard', (
    tester,
  ) async {
    final post = feedStore.posts.first;
    final service = nearbyStore.services.firstWhere((s) => s.mine);
    for (final page in [
      ComposerPage(type: ComposeType.post, post: post),
      ComposerPage(type: ComposeType.listing, service: service),
    ]) {
      await open(tester, page);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this draft?'), findsNothing);
      expect(find.byType(ComposerPage), findsNothing);
    }
    await open(tester, ComposerPage(type: ComposeType.post, post: post));
    await tester.enterText(find.byType(TextField), 'Something else');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this draft?'), findsOneWidget);
  });

  testWidgets('an email has to look like one', (tester) async {
    final fake = auth as FakeAuth..calls.clear();
    await open(tester, const ForgotPage());
    for (final bad in ['a@b..com', 'a..b@c.com', '.a@b.com', 'a@.b.com']) {
      await tester.enterText(find.byType(TextField), bad);
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(fake.calls, isEmpty, reason: bad);
    }
    for (final good in ['a.b+c@mail.example.com', 'o_o@x-y.pk']) {
      fake.failure = AuthFailure.noAccount;
      await tester.enterText(find.byType(TextField), good);
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(fake.calls.last, 'sendResetCode $good');
    }
  });

  testWidgets('a place limit is a whole number', (tester) async {
    await open(tester, const ComposerPage(type: ComposeType.event));
    final limit = find.descendant(
      of: find.widgetWithText(NField, 'Participant limit'),
      matching: find.byType(TextField),
    );
    for (final (text, ok) in [('2.5', false), ('NaN', false), ('12', true)]) {
      await tester.enterText(limit, text);
      await tester.pump();
      expect(
        find.textContaining('limit (2 to 1000)'),
        ok ? findsNothing : findsOneWidget,
        reason: text,
      );
    }
  });

  testWidgets('city and neighbourhood end where the database does', (
    tester,
  ) async {
    for (final page in [
      const EditProfilePage(),
      const OnboardingPage(step: 1),
    ]) {
      await open(tester, page);
      for (final label in ['City', 'Neighbourhood']) {
        final field = find.descendant(
          of: find.widgetWithText(NField, label),
          matching: find.byType(TextField),
        );
        await tester.enterText(field, 'a' * 130);
        expect(tester.widget<TextField>(field).controller!.text, 'a' * 120);
      }
    }
  });

  testWidgets('a new password that comes too late leads to a new code', (
    tester,
  ) async {
    final fake = auth as FakeAuth;
    await open(tester, const ForgotPage());
    await tester.enterText(find.byType(TextField), 'late@example.com');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), FakeAuth.code);
    await tester.pumpAndSettle();
    for (final i in [0, 1]) {
      await tester.enterText(find.byType(TextField).at(i), 'Maple2026x');
    }
    await tester.pump();
    fake.failure = AuthFailure.sessionOver;
    await tester.tap(find.text('Save new password'));
    await tester.pumpAndSettle();
    expect(find.textContaining('took too long'), findsOneWidget);
    await tester.tap(find.text('Get a new code'));
    await tester.pumpAndSettle();
    expect(find.byType(ResetPage), findsNothing);
    expect(find.text('late@example.com'), findsOneWidget);
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.byType(OtpPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('a session that is over is told from other errors', () {
    for (final e in [
      AuthSessionMissingException(),
      const AuthApiException('', statusCode: '403', code: 'bad_jwt'),
      const AuthApiException('', statusCode: '403', code: 'session_not_found'),
    ]) {
      expect(AuthFailure.from(e), AuthFailure.sessionOver);
    }
  });

  test('a reported photo goes after the account', () async {
    final fake = photos = FakePhotos()..kept = true;
    await deleteAccount();
    expect((profiles as FakeProfiles).calls.last, 'deleteAccount');
    expect(fake.allRemoved, isTrue);
  });

  group('for everyone:', () {
    testWidgets('switches and tabs are 44 px high', (tester) async {
      await open(tester, const ProviderPage());
      for (final type in [NToggle, NSegControl]) {
        final touch = find.descendant(
          of: find.byType(type),
          matching: find.byType(InkWell),
        );
        for (final e in touch.evaluate()) {
          expect(e.size!.height, greaterThanOrEqualTo(44), reason: '$type');
        }
      }
      await open(tester, const ComposerPage(type: ComposeType.listing));
      for (final text in ['Fixed price', 'Quote on request']) {
        final button = find.ancestor(
          of: find.text(text),
          matching: find.byType(Press),
        );
        expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      }
    });

    testWidgets('a hidden service is readable in the dark', (tester) async {
      themeMode.value = ThemeMode.dark;
      addTearDown(() => themeMode.value = ThemeMode.light);
      await open(tester, const ProviderPage());
      // At the bottom of a phone, where the sky is lightest.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Hidden from Explore').hitTestable(), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('Like says whether it is on', (tester) async {
      await open(tester, const Scaffold(body: FeedPage()));
      final like = find.bySemanticsLabel(RegExp('^Like')).first;
      expect(
        tester.getSemantics(like),
        isSemantics(hasToggledState: true, isToggled: false),
      );
      await tester.tap(like);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(like),
        isSemantics(hasToggledState: true, isToggled: true),
      );
    });
  });

  testWidgets('a password needs letters and a number', (tester) async {
    for (final (password, ok) in [
      ('12345678', false),
      ('123456789012', false),
      ('Abcdefgh', false),
      ('Maple!!!', false),
      ('Maple1', false),
      ('maple2026', true),
    ]) {
      expect(NPasswordMeter.score(password) >= 2, ok, reason: password);
    }
    await open(tester, const ResetPage());
    for (final i in [0, 1]) {
      await tester.enterText(find.byType(TextField).at(i), '12345678');
    }
    await tester.pump();
    final save = find.widgetWithText(NButton, 'Save new password');
    expect(tester.widget<NButton>(save).onPressed, isNull);
  });
}
