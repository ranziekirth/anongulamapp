// Basic smoke test: the app builds and shows the splash screen.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:anongulam/main.dart';

void main() {
  setUpAll(() async {
    // The splash screen checks for an active session once its timer fires,
    // so Supabase has to exist before the app is pumped.
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
    );
  });

  testWidgets('App launches with splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const AnongUlamApp());

    expect(find.text('Anong Ulam'), findsOneWidget);

    // Let the splash timer (3s) and navigation transition finish
    // so no timers are pending when the test ends.
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });
}
