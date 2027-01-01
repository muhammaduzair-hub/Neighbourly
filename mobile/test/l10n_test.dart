import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbourly/features/auth/presentation/auth_pages.dart';
import 'package:neighbourly/l10n/l10n.dart';
import 'package:neighbourly/main.dart';

void main() {
  // With the wrong delegate English still works, but the first added language
  // breaks every text field.
  testWidgets('Material texts come from flutter_localizations', (tester) async {
    await tester.pumpWidget(const NeighbourlyApp(home: SignInPage()));
    final context = tester.element(find.byType(SignInPage));
    expect(
      MaterialLocalizations.of(context),
      isA<GlobalMaterialLocalizations>(),
    );
  });

  test('dates, distances and money', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(l.eventTime(DateTime(2026, 1, 3, 0, 5)), 'Sat 12:05 am');
    expect(l.eventTime(DateTime(2026, 1, 3, 12)), 'Sat 12:00 pm');
    expect(l.dayText(DateTime(2026, 1, 3)), 'Sat 3 Jan');
    expect(l.km(5), '5 km');
    expect(l.km(0.4), '0.4 km');
    expect(l.pkr(12000), 'Rs 12,000');
    expect(l.commentsCount(1), '1 comment');
    expect(l.commentsCount(2), '2 comments');
    String ago(Duration d) => l.ago(DateTime.now().subtract(d));
    expect(ago(const Duration(minutes: -3)), 'now'); // the phone's clock is off
    expect(ago(const Duration(minutes: 59)), '59 min ago');
    expect(ago(const Duration(hours: 23)), '23 h ago');
    expect(ago(const Duration(days: 6)), '6 d ago');
    expect(ago(const Duration(days: 8)), isNot(contains('ago')));
  });
}
