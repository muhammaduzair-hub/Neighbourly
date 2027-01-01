import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/data/failure.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/state/session.dart';
import 'package:neighbourly/core/widgets/app_widgets.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/explore/data/service_repository.dart';
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/presentation/service_page.dart';
import 'package:neighbourly/features/orders/data/order_repository.dart';
import 'package:neighbourly/features/orders/order_store.dart';
import 'package:neighbourly/features/orders/presentation/order_page.dart';
import 'package:neighbourly/features/orders/presentation/orders_page.dart';
import 'package:neighbourly/features/profile/data/profile_repository.dart';
import 'package:neighbourly/features/provider/presentation/provider_page.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

import 'fake_data.dart';

void main() {
  FakeServices services() => serviceData as FakeServices;
  FakeOrders orders() => orderData as FakeOrders;

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2600);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(NeighbourlyApp(key: UniqueKey(), home: home));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  /// Lets toasts finish.
  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  /// Shows an order in this state.
  Future<void> show(WidgetTester tester, ServiceOrder o) async {
    orders().set(o);
    await orderStore.load();
    await open(tester, OrderPage(id: o.id));
  }

  testWidgets('Explore lists what others offer, and filters it', (
    tester,
  ) async {
    homeTab.value = 1;
    exploreSegment.value = 0;
    addTearDown(() => homeTab.value = 0);
    await open(tester, const HomeShell());
    expect(find.text('Electrician: fuse boards'), findsOneWidget);
    expect(find.text('Quote on request'), findsOneWidget);
    expect(find.text('Piano'), findsNothing); // hidden
    // Two of others; nobody requests their own.
    expect(find.text('Request'), findsNWidgets(2));

    store.update(() => store.ratedOnly = true);
    addTearDown(() => store.update(() => store.ratedOnly = false));
    await tester.pumpAndSettle();
    expect(find.text('Deep cleaning'), findsNothing);
    expect(find.text('Electrician: fuse boards'), findsOneWidget);
  });

  testWidgets('requesting a service, again after a failure', (tester) async {
    await open(tester, ServicePage(service: nearbyStore.services.first));
    expect(find.textContaining('under an hour'), findsOneWidget);
    await press(tester, 'Request this service');
    await tap(tester, find.byType(NPickField));
    await press(tester, 'OK');
    await press(tester, 'Afternoon');
    await tester.enterText(find.byType(TextField), 'It trips');
    orders().failure = Failure.offline;
    await press(tester, 'Send request');
    expect(find.text('It trips'), findsOneWidget);
    await finish(tester);
    await press(tester, 'Send request');
    expect(orders().calls.last, 'request s1 afternoon It trips|null');
    expect(orderStore.openCount(selling: false), 2);
    await finish(tester);
  });

  testWidgets('a customer accepts, books and reviews', (tester) async {
    await open(tester, const OrdersPage());
    await press(tester, 'Electrician: fuse boards');
    expect(find.textContaining('Parts, labour'), findsOneWidget);
    await press(tester, 'Review quote');
    await press(tester, 'Accept Rs 4,500');
    expect(orders().calls.last, 'accept o1 4500 null null');
    await finish(tester);

    await press(tester, 'Pick a date');
    await tap(tester, find.byType(NPickField));
    await tap(tester, find.byTooltip('Next month'));
    await press(tester, '15');
    await press(tester, 'OK');
    await press(tester, '10:00 am');
    await press(tester, 'Confirm booking');
    expect(orders().calls.last, 'schedule o1 null null 10');
    expect(find.text('Confirm completed'), findsNothing); // not due yet
    await finish(tester);

    await show(
      tester,
      FakeOrders.order(
        'o1',
        OrderStatus.scheduled,
        amount: 4500,
        scheduledAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );
    await press(tester, 'Confirm completed');
    await finish(tester);
    await press(tester, 'Leave a review');
    await tap(tester, find.bySemanticsLabel('4 stars'));
    await tester.enterText(find.byType(TextField), 'Quick, tidy and friendly.');
    await tester.pump();
    await press(tester, 'Yes');
    await press(tester, 'Publish review');
    expect(orders().calls.last, 'review o1 4 Quick, tidy and friendly. true');
    expect(find.text('Quick, tidy and friendly.'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('declining a quote says why', (tester) async {
    await open(tester, const OrderPage(id: 'o1'));
    await press(tester, 'Review quote');
    await press(tester, 'Decline');
    await tester.enterText(find.byType(TextField), 'Too much');
    await press(tester, 'Decline quote');
    expect(find.text('You declined. Reason: “Too much”.'), findsOneWidget);
    expect(find.text('Request again'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('an old quote cannot be accepted', (tester) async {
    await show(
      tester,
      FakeOrders.order(
        'o1',
        OrderStatus.quoted,
        amount: 4500,
        quoteUntil: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    expect(find.textContaining('has expired'), findsOneWidget);
    expect(find.text('Review quote'), findsNothing);
  });

  testWidgets('a provider quotes, and sees when the other was faster', (
    tester,
  ) async {
    await open(tester, const ProviderPage(orders: true));
    await press(tester, 'Maths tutor');
    await press(tester, 'Send quote');
    final send = find.widgetWithText(NButton, 'Send quote').last;
    expect(tester.widget<NButton>(send).onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, '-5');
    await tester.pump();
    expect(tester.widget<NButton>(send).onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, '1,200');
    await tester.enterText(find.byType(TextField).last, 'Books');
    await tester.pump();
    await tap(tester, send);
    expect(orders().calls.last, 'quote o2 1200 Books null');
    expect(find.textContaining('Waiting for Ravi'), findsOneWidget);
    await finish(tester);

    orders()
      ..set(
        FakeOrders.order('o2', OrderStatus.accepted, selling: true, amount: 1),
      )
      ..failure = Failure.changed;
    await press(tester, 'Withdraw quote');
    await press(tester, 'Cancel request');
    expect(find.textContaining('changed in the meantime'), findsOneWidget);
    expect(find.text('Withdraw quote'), findsNothing);
    await finish(tester);
  });

  testWidgets('a provider answers a review once', (tester) async {
    await open(tester, ServicePage(service: nearbyStore.myServices.first));
    expect(find.text('Request this service'), findsNothing);
    expect(find.text('Reply'), findsOneWidget); // the other has an answer
    await press(tester, 'Reply');
    await tester.enterText(find.byType(TextField), 'Thank you!');
    await tester.pump();
    await press(tester, 'Post reply');
    expect(orders().calls.last, 'reply o8 Thank you!');
    await finish(tester);
  });

  testWidgets('offering, changing, copying and deleting a service', (
    tester,
  ) async {
    await open(tester, const ComposerPage(type: ComposeType.listing));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Tap repair');
    await tap(tester, find.byType(NPickField));
    await press(tester, 'Plumber');
    await tester.enterText(fields.at(1), '1200');
    await tester.enterText(fields.at(2), '25');
    await tester.enterText(fields.at(3), 'Taps and leaks');
    await tester.pump();
    expect(find.textContaining('service radius (1 to 20 km)'), findsOneWidget);
    await tester.enterText(fields.at(2), '8');
    await tester.pump();
    await press(tester, 'Publish');
    expect(
      services().calls,
      contains('save null|Tap repair|Plumber|Taps and leaks|1200|8|[]|true'),
    );
    await finish(tester);

    await open(tester, const ProviderPage());
    expect(find.text('Tap repair'), findsOneWidget);
    await tap(tester, find.text('Edit').first);
    expect(find.text('Add photo'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Taps');
    await tester.pump();
    await press(tester, 'Save');
    expect(services().calls, contains(startsWith('save new|Taps|Plumber|')));
    expect(find.text('Taps'), findsOneWidget);
    await finish(tester);

    await tap(tester, find.text('Duplicate').first);
    expect(
      services().calls,
      contains(matches(r'save null\|Taps \(copy\).*false$')),
    );
    await finish(tester);
    await tap(tester, find.text('Delete').first);
    await press(tester, 'Delete service');
    expect(services().calls, contains('delete new'));
    await finish(tester);
  });

  testWidgets('work days are saved together', (tester) async {
    await open(tester, const AvailabilityPage());
    await tap(tester, find.byType(NToggle).first);
    await press(tester, 'Save availability');
    expect(
      (profiles as FakeProfiles).calls.last,
      'saveWorkDays {2, 3, 4, 5, 6}',
    );
    await finish(tester);
  });

  test('an account with an agreed order keeps its photos', () async {
    orders().set(FakeOrders.order('o1', OrderStatus.accepted, amount: 1));
    await expectLater(deleteAccount(), throwsA(Failure.openOrders));
    expect((profiles as FakeProfiles).calls, isNot(contains('deleteAccount')));
  });

  test('steps that count as open and as agreed', () {
    expect(OrderStatus.values.where((s) => s.open), [
      OrderStatus.requested,
      OrderStatus.quoted,
      OrderStatus.accepted,
      OrderStatus.scheduled,
      OrderStatus.inProgress,
    ]);
    expect(OrderStatus.values.where((s) => s.agreed), [
      OrderStatus.accepted,
      OrderStatus.scheduled,
      OrderStatus.inProgress,
    ]);
  });
}
