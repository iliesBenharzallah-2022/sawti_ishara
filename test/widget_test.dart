import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sawti_ishara/core/app_constants.dart';
import 'package:sawti_ishara/main.dart';
import 'package:sawti_ishara/services/dictionary_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DictionaryService dictionaryService;

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    final raw = File('assets/dictionary/dictionary_dz_ar.json')
        .readAsStringSync();
    dictionaryService = DictionaryService()..loadFromJsonString(raw);
  });

  testWidgets('Phase 3 RTL UI renders controls, tabs, and navigates cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SawtiIsharaApp(dictionaryService: dictionaryService),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // App bar & main controls
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text('رجل'), findsOneWidget);
    expect(find.text('امرأة'), findsOneWidget);
    expect(find.text('0.5x'), findsOneWidget);
    expect(find.text('0.75x'), findsOneWidget);
    expect(find.text('1.0x'), findsOneWidget);
    expect(find.text('تكبير اليدين'), findsOneWidget);

    // Toggle gender & speed
    await tester.tap(find.text('امرأة'));
    await tester.tap(find.text('0.5x'));
    await tester.pump();

    // Navigate to Camera tab
    await tester.tap(find.text('كاميرا'));
    await tester.pump();
    expect(find.text('إشارة ← صوت'), findsOneWidget);

    // Navigate to Dictionary tab
    await tester.tap(find.text('القاموس'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الكل'), findsOneWidget);

    // Navigate to Settings tab
    await tester.tap(find.text('الإعدادات'));
    await tester.pump();
    expect(find.text('التحقق من التحديثات'), findsOneWidget);
    expect(find.text('مزامنة القاموس الآن'), findsOneWidget);
  });
}
