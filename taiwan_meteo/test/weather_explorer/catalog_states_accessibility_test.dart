import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/api/api.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/dataset_catalog.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'test_harness.dart';

/// Records Clipboard.setData calls for this test.
List<String> mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

/// Whether the button inside [trigger] currently has keyboard focus.
bool hasFocus(WidgetTester tester, Finder trigger) => tester
    .widget<ButtonStyleButton>(
      find
          .descendant(
            of: trigger,
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    )
    .focusNode!
    .hasFocus;

void main() {
  testWidgets('WT-10 marine, tsunami and numerical entries copy key-free '
      'official URLs and say they are not loaded', (tester) async {
    final copied = mockClipboard(tester);
    await pumpExplorer(tester);
    await applyKey(tester);

    Future<void> copy(CwaProductEntry entry) async {
      expect(find.text('官方資料入口・尚未載入'), findsOneWidget);
      final button = find.byKey(ValueKey('copy-${entry.url}'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await pumpBriefly(tester);
      expect(copied.last, entry.url);
    }

    await openCategory(tester, '預報');
    await tester.tap(find.byKey(const ValueKey('tab-海面／潮汐')));
    await pumpBriefly(tester);
    await copy(CwaProductEntries.marine);

    await openCategory(tester, '地震海嘯');
    await tester.tap(find.byKey(const ValueKey('tab-海嘯')));
    await pumpBriefly(tester);
    await copy(CwaProductEntries.tsunami);

    await openCategory(tester, '數值預報');
    await copy(CwaProductEntries.numerical);

    expect(copied, hasLength(3));
    for (final url in copied) {
      expect(url, startsWith('https://opendata.cwa.gov.tw/'));
      expect(url, isNot(contains('Authorization')));
      expect(url, isNot(contains(fakeKey)));
    }
    expect(find.textContaining(fakeKey), findsNothing);
  });

  group('WT-11 states', () {
    testWidgets('WT-11 loading never re-enters; a failed update keeps the '
        'snapshot as stale with its original fetchedAt', (tester) async {
      var now = defaultNow();
      final repository = FakeWeatherRepository();
      final first = Completer<List<StationObservation>>();
      repository.onObservations = (_) => first.future;
      await pumpExplorer(tester, repository: repository, clock: () => now);
      await openCategory(tester, '觀測');
      await applyKey(tester);

      expect(find.text('正在讀取氣象資料'), findsOneWidget);
      expect(find.text('讀取中'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('refresh-button')));
      await pumpBriefly(tester);
      expect(repository.count('O|'), 1, reason: 'no parallel re-entry');

      first.complete([station('466920', '臺北', '臺北市', temperature: 21.5)]);
      await tester.pumpAndSettle();
      expect(textIn('metric-temperature', '21.5°C'), findsOneWidget);

      now = now.add(const Duration(minutes: 1));
      repository.onObservations = (_) async =>
          throw const CwaApiException(CwaErrorKind.network);
      await tester.tap(find.byKey(const ValueKey('refresh-button')));
      await tester.pumpAndSettle();
      expect(repository.count('O|'), 2);
      expect(find.byKey(const ValueKey('stale-banner')), findsOneWidget);
      expect(find.textContaining('最後取得時間 2026/12/18 13:00'), findsOneWidget);
      expect(textIn('metric-temperature', '21.5°C'), findsOneWidget);
      expect(find.textContaining('18.4'), findsNothing, reason: 'no demo');
    });

    testWidgets('WT-11 without a snapshot a failure is an error, never demo', (
      tester,
    ) async {
      final repository = FakeWeatherRepository();
      repository.onObservations = (_) async =>
          throw const CwaApiException(CwaErrorKind.network);
      await pumpExplorer(tester, repository: repository);
      await openCategory(tester, '觀測');
      await applyKey(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('section-error')), findsOneWidget);
      expect(find.byKey(const ValueKey('stale-banner')), findsNothing);
      expect(find.textContaining('18.4'), findsNothing);
      expect(textIn('page-origin', '氣象署API資料'), findsOneWidget);
    });
  });

  group('WT-12 accessibility', () {
    testWidgets('WT-12 semantics carry value, unit and time; the value table '
        'closes with Escape and focus returns', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpExplorer(tester);
      expect(find.bySemanticsLabel('目前氣溫 18.4°C'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^濕度 78%，偏濕，臺北測站，觀測 \d{4}/')),
        findsOneWidget,
      );

      await openCategory(tester, '觀測');
      expect(find.bySemanticsLabel('臺北，18.4°C'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^溫度刻度 ')), findsOneWidget);

      final trigger = find.byKey(const ValueKey('observation-table-button'));
      await tester.ensureVisible(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('value-table')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('value-table')), findsNothing);
      expect(hasFocus(tester, trigger), isTrue);
      handle.dispose();
    });

    testWidgets('WT-12 live source dialog separates data time and fetchedAt '
        'and never says demo', (tester) async {
      final repository = FakeWeatherRepository();
      repository.onObservations = (_) async => [
        station(
          '466920',
          '臺北',
          '臺北市',
          temperature: 20,
          obsTime: DateTime.utc(2026, 12, 18, 4, 50),
        ),
      ];
      await pumpExplorer(tester, repository: repository);
      await applyKey(tester);
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('overview-observation'));
      final trigger = find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == 'DialogTriggerButton',
        ),
      );
      await tester.tap(find.descendant(of: card, matching: find.text('資料來源')));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'source-mode'), '資料模式：氣象署API資料');
      expect(find.text('資料時間：2026/12/18 12:50'), findsOneWidget);
      expect(find.text('App 取得時間：2026/12/18 13:00'), findsOneWidget);
      expect(find.textContaining('示範'), findsNothing);
      expect(find.textContaining(fakeKey), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('source-mode')), findsNothing);
      expect(hasFocus(tester, trigger), isTrue);
    });
  });
}
