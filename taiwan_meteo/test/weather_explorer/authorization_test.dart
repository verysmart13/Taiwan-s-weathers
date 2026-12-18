import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:taiwan_meteo/api/api.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_controller.dart';

import '../api/fixture_loader.dart';
import 'test_harness.dart';

TextField authField(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(const ValueKey('authorization-field')));

String settingsLabel(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('api-settings-button')),
        matching: find.byType(Text),
      ),
    )
    .data!;

const _allDatasets = [
  'F-C0032-001',
  'O-A0003-001',
  'W-C0033-001',
  'W-C0033-002',
  'E-A0015-001',
  'C-B0024-001',
  'A-B0062-001',
];

void main() {
  group('WT-14 Authorization dialog', () {
    testWidgets('WT-14 masked by default, show/hide, cancel keeps the session, '
        'reopen is blank, apply, replace and clear back to demo', (
      tester,
    ) async {
      final log = <Uri>[];
      final controller = await pumpExplorer(
        tester,
        repository: fixtureRepository(log: log),
      );

      await openSettings(tester);
      expect(find.text('Authorization'), findsOneWidget);
      expect(authField(tester).obscureText, isTrue);
      await tester.tap(find.byKey(const ValueKey('authorization-visibility')));
      await pumpBriefly(tester);
      expect(authField(tester).obscureText, isFalse);
      await tester.tap(find.byKey(const ValueKey('authorization-visibility')));
      await pumpBriefly(tester);
      expect(authField(tester).obscureText, isTrue);

      await tester.enterText(
        find.byKey(const ValueKey('authorization-field')),
        'CANCELLED-KEY',
      );
      await tester.tap(find.byKey(const ValueKey('authorization-cancel')));
      await tester.pumpAndSettle();
      expect(controller.isLive, isFalse);
      expect(log, isEmpty, reason: 'no key, zero requests');

      await openSettings(tester);
      expect(authField(tester).controller!.text, isEmpty);
      await tester.tap(find.byKey(const ValueKey('authorization-cancel')));
      await tester.pumpAndSettle();

      await applyKey(tester, '  $fakeKey  ');
      await tester.pumpAndSettle();
      expect(controller.isLive, isTrue);
      expect(log, isNotEmpty);
      for (final uri in log) {
        expect(uri.scheme, 'https');
        expect(uri.host, 'opendata.cwa.gov.tw');
        expect(uri.queryParameters['Authorization'], fakeKey);
      }
      expect(settingsLabel(tester), '授權驗證成功');
      expect(find.textContaining(fakeKey), findsNothing);

      await openSettings(tester);
      expect(authField(tester).controller!.text, isEmpty, reason: 'no refill');
      expect(find.text('已設定；留白可保留現有授權碼'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('authorization-apply')));
      await tester.pumpAndSettle();
      expect(controller.isLive, isTrue, reason: 'blank keeps the key');

      log.clear();
      await applyKey(tester, 'REPLACED-TEST-KEY');
      await tester.pumpAndSettle();
      expect(log, isNotEmpty);
      expect(log.map((uri) => uri.queryParameters['Authorization']).toSet(), {
        'REPLACED-TEST-KEY',
      });

      await openSettings(tester);
      await tester.tap(find.byKey(const ValueKey('authorization-clear')));
      await tester.pumpAndSettle();
      log.clear();
      await tester.tap(find.byKey(const ValueKey('refresh-button')));
      await tester.pumpAndSettle();
      expect(controller.isLive, isFalse);
      expect(controller.authStatus, AuthStatus.unset);
      expect(textIn('page-origin', '示範資料'), findsOneWidget);
      expect(log, isEmpty, reason: 'cleared key sends no HTTP');
    });
  });

  group('WT-15 Authorization lifecycle', () {
    testWidgets('WT-15 a new session rejects blank and inner-space input', (
      tester,
    ) async {
      final controller = await pumpExplorer(tester);
      await openSettings(tester);
      await tester.tap(find.byKey(const ValueKey('authorization-apply')));
      await pumpBriefly(tester);
      expect(authField(tester).decoration!.errorText, isNotNull);
      expect(controller.isLive, isFalse);

      await tester.enterText(
        find.byKey(const ValueKey('authorization-field')),
        'DEMO KEY',
      );
      await tester.tap(find.byKey(const ValueKey('authorization-apply')));
      await pumpBriefly(tester);
      expect(authField(tester).decoration!.errorText, isNotNull);
      expect(controller.isLive, isFalse);
      expect(settingsLabel(tester), 'API 設定');
    });

    testWidgets('WT-15 entered is not verified until a success; 401 plain '
        'text is an authorization error; a new App session is unset', (
      tester,
    ) async {
      final unauthorized = {
        for (final id in _allDatasets)
          id: () => http.Response(fixtureText('auth_error.txt'), 401),
      };
      final controller = await pumpExplorer(
        tester,
        repository: fixtureRepository(overrides: unauthorized),
      );
      await openSettings(tester);
      await tester.enterText(
        find.byKey(const ValueKey('authorization-field')),
        fakeKey,
      );
      await tester.tap(find.byKey(const ValueKey('authorization-apply')));
      expect(controller.authStatus, AuthStatus.entered);
      await tester.pumpAndSettle();

      expect(controller.authStatus, AuthStatus.rejected);
      expect(settingsLabel(tester), '授權碼被拒絕');
      expect(find.byKey(const ValueKey('section-error')), findsWidgets);
      expect(
        find.text(const CwaApiException(CwaErrorKind.authRejected).message),
        findsWidgets,
      );
      expect(find.text('開啟 API 設定'), findsWidgets);
      expect(find.textContaining('授權驗證成功'), findsNothing);
      expect(find.textContaining(fakeKey), findsNothing);

      // A new App session starts without any Authorization.
      await tester.pumpWidget(const SizedBox.shrink());
      final fresh = await pumpExplorer(tester);
      expect(fresh.isLive, isFalse);
      expect(fresh.authStatus, AuthStatus.unset);
      expect(settingsLabel(tester), 'API 設定');
      expect(textIn('page-origin', '示範資料'), findsOneWidget);
    });
  });
}
