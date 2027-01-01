import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/core/state/app_state.dart';
import 'package:neighbourly/core/widgets/sheets.dart';
import 'package:neighbourly/features/auth/presentation/auth_pages.dart';
import 'package:neighbourly/features/create/presentation/composer_page.dart';
import 'package:neighbourly/features/create/presentation/create_sheet.dart';
import 'package:neighbourly/features/events/presentation/event_page.dart';
import 'package:neighbourly/features/explore/nearby_store.dart';
import 'package:neighbourly/features/explore/presentation/help_page.dart';
import 'package:neighbourly/features/explore/presentation/search_page.dart';
import 'package:neighbourly/features/explore/presentation/service_page.dart';
import 'package:neighbourly/features/feed/feed_store.dart';
import 'package:neighbourly/features/feed/presentation/post_page.dart';
import 'package:neighbourly/features/messages/presentation/chat_page.dart';
import 'package:neighbourly/features/onboarding/presentation/onboarding_page.dart';
import 'package:neighbourly/features/orders/order_store.dart';
import 'package:neighbourly/features/orders/presentation/order_page.dart';
import 'package:neighbourly/features/orders/presentation/orders_page.dart';
import 'package:neighbourly/features/orders/presentation/review_page.dart';
import 'package:neighbourly/features/profile/presentation/settings_pages.dart';
import 'package:neighbourly/features/provider/presentation/provider_page.dart';
import 'package:neighbourly/features/shell/presentation/home_shell.dart';
import 'package:neighbourly/main.dart';

/// Lays out every screen at the design's 390x844, on a small phone, and with
/// larger text, in both themes. Any overflow or exception fails the test.
///
/// With `--dart-define=OUT=<dir>` it also writes a PNG and the position of
/// every text and box, to compare with measurements of the HTML design.
const _out = String.fromEnvironment('OUT');

Widget _tab(int tab, [int segment = 0]) {
  homeTab.value = tab;
  exploreSegment.value = segment;
  return const HomeShell();
}

final _screens = <String, Widget Function()>{
  'home': () => _tab(0),
  'home-posts': () => _tab(0),
  'explore': () => _tab(1),
  'explore-help': () => _tab(1, 1),
  'explore-events': () => _tab(1, 2),
  'explore-people': () => _tab(1, 3),
  'messages': () => _tab(3),
  'messages-notifs': () => _tab(3),
  'profile': () => _tab(4),
  'radius': () => _tab(0),
  'create': () => _tab(0),
  'auth': WelcomePage.new,
  'auth-signin': SignInPage.new,
  'auth-signup': SignUpPage.new,
  'auth-verify': () => const OtpPage(email: '', password: ''),
  'auth-forgot': ForgotPage.new,
  'auth-resetCode': () => const OtpPage(email: ''),
  'auth-reset': ResetPage.new,
  for (var i = 0; i < 4; i++) 'onb-$i': () => OnboardingPage(step: i),
  'event-0': () => EventPage(event: nearbyStore.events[0]),
  'event-1': () => EventPage(event: nearbyStore.events[1]),
  'org': () => OrganiserPage(event: nearbyStore.events[2]),
  'event-own': () => EventPage(event: nearbyStore.events[2]),
  'wait': () => WaitlistPage(event: nearbyStore.events[1]),
  'help-1': () => HelpPage(help: nearbyStore.help[0]),
  'help-3': () => HelpPage(help: nearbyStore.help[2]),
  'post-2': () => PostPage(post: feedStore.posts[1]),
  'prov-0': () => ServicePage(service: nearbyStore.services[0]),
  'provown': () => ServicePage(service: nearbyStore.myServices[0]),
  'svcreq-0': () => ServiceRequestPage(service: nearbyStore.services[0]),
  'search': SearchPage.new,
  'filters': FiltersPage.new,
  for (final t in ComposeType.values)
    'compose-${t.name}': () => ComposerPage(type: t),
  'orders': OrdersPage.new,
  'order': () => const OrderPage(id: 'o1'),
  'order-got': () => const OrderPage(id: 'o2'),
  'review': () => ReviewPage(order: orderStore.items[0]),
  'provider': ProviderPage.new,
  'provider-requests': () => const ProviderPage(orders: true),
  'avail': AvailabilityPage.new,
  'notif': NotificationSettingsPage.new,
  'profEdit': EditProfilePage.new,
  'blocked': BlockedPage.new,
  'account': AccountPage.new,
  'deleteAcct': DeleteAccountPage.new,
  'chat-ravi': () => const ChatPage(personId: 'uh1', name: 'Ravi Patel'),
  'chat-new': () => ChatPage.about(store.neighbours().last),
};

Future<void> _open(WidgetTester tester, String name) async {
  await tester.pumpWidget(
    RepaintBoundary(
      child: NeighbourlyApp(key: UniqueKey(), home: _screens[name]!()),
    ),
  );
  final context = tester.element(find.byType(Scaffold).first);
  switch (name) {
    case 'home-posts':
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -3000),
        8000,
      );
    case 'radius':
      showRadiusSheet(context).ignore();
    case 'create':
      showCreateSheet(context).ignore();
    case 'messages-notifs':
      await tester.tap(find.text('Activity (2)'));
  }
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Texts that are cut off, run over each other or break inside a word. What scrolls under a bar or
/// lies behind a sheet does not count.
List<String> _unreadable(WidgetTester tester) {
  final out = <String>[];
  final texts = <(Object, String, Rect)>[];
  void visit(RenderObject o, Object layer) {
    if (o is RenderOffstage && o.offstage) return;
    if (o is RenderIndexedStack) {
      return visit(o.getChildrenAsList()[o.index!], layer);
    }
    if (o is RenderParagraph && o.hasSize) {
      final t = o.text.toPlainText(includePlaceholders: false);
      if (t.trim().isNotEmpty) {
        final need = o.getMaxIntrinsicHeight(o.size.width);
        if (need > o.size.height + 1.5 && !o.didExceedMaxLines) {
          out.add('CUT "$t" has ${o.size.height} needs $need');
        }
        if (o.softWrap &&
            o.maxLines == null &&
            o.getMinIntrinsicWidth(0) > o.size.width + 1) {
          out.add('BROKEN "$t" has ${o.size.width}');
        }
        // With the transform, for text that is scaled down to fit.
        final boxes = o.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: o.text.toPlainText().length,
          ),
        );
        for (final b in boxes) {
          texts.add((
            layer,
            t,
            MatrixUtils.transformRect(o.getTransformTo(null), b.toRect()),
          ));
        }
      }
    }
    // Every page and sheet is a child of the overlay.
    final pages = '${o.runtimeType}' == '_RenderTheater';
    final own = o is RenderAbstractViewport ? o : layer;
    o.visitChildren((child) => visit(child, pages ? child : own));
  }

  final root = tester.binding.rootElement!.renderObject!;
  visit(root, root);
  for (final (i, (l, a, x)) in texts.indexed) {
    for (final (m, b, y) in texts.skip(i + 1)) {
      if (l != m || a == b) continue;
      final both = x.intersect(y);
      if (both.width > 6 && both.height > 6) {
        out.add(
          'OVER "$a" / "$b" ${both.width.round()}x${both.height.round()}',
        );
      }
    }
  }
  return out;
}

void main() {
  void phone(WidgetTester tester, Size size, {double text = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  for (final name in _screens.keys) {
    testWidgets(name, (tester) async {
      phone(tester, const Size(390, 844));
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        themeMode.value = mode;
        await _open(tester, name);
        expect(tester.takeException(), isNull, reason: '$name $mode');
        if (_out.isNotEmpty) await _dump(tester, name, mode);
      }
      themeMode.value = ThemeMode.light;

      phone(tester, const Size(320, 568));
      await _open(tester, name);
      expect(tester.takeException(), isNull, reason: '$name on 320x568');

      phone(tester, const Size(390, 844), text: 1.6);
      await _open(tester, name);
      expect(tester.takeException(), isNull, reason: '$name with large text');

      for (final size in const [Size(390, 844), Size(320, 568)]) {
        for (final text in [1.3, 2.0]) {
          final reason = '$name, $size, text x$text';
          phone(tester, size, text: text);
          await _open(tester, name);
          expect(tester.takeException(), isNull, reason: reason);
          expect(_unreadable(tester), isEmpty, reason: reason);
        }
      }
      // Lets pending timers (toasts, welcome sequence) finish.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}

Future<void> _dump(WidgetTester tester, String name, ThemeMode mode) async {
  final root = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await root.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name-${mode.name}.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  if (mode == ThemeMode.dark) return;

  final texts = <Map<String, Object>>[], boxes = <List<double>>[];
  void visit(RenderObject o) {
    if (o is RenderOffstage && o.offstage) return;
    if (o is RenderBox && o.hasSize) {
      final at = o.localToGlobal(Offset.zero);
      boxes.add([at.dx, at.dy, at.dx + o.size.width, at.dy + o.size.height]);
      if (o is RenderParagraph) {
        var start = 0;
        o.text.visitChildren((span) {
          final t = span is TextSpan ? span.text ?? '' : '\uFFFC';
          final found = o.getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + t.length),
          );
          start += t.length;
          if (span is TextSpan && t.isNotEmpty && found.isNotEmpty) {
            final r = found
                .map((b) => b.toRect())
                .reduce((a, b) => a.expandToInclude(b))
                .shift(at);
            texts.add({
              't': t,
              'x': r.left,
              'y': r.top,
              'r': r.right,
              'b': r.bottom,
              'c': '${span.style?.color ?? o.text.style?.color}',
              'fs': span.style?.fontSize ?? o.text.style?.fontSize ?? 0,
            });
          }
          return true;
        });
      }
    }
    if (o is RenderIndexedStack) {
      o.getChildrenAsList()[o.index!].visitChildren(visit);
      return;
    }
    o.visitChildren(visit);
  }

  visit(root);
  File('$_out/$name.json')
      .writeAsStringSync(jsonEncode({'texts': texts, 'boxes': boxes}));
}
