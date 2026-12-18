import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/taiwan_time.dart';

void main() {
  group('UT-11 parseCwaTime', () {
    test('no-offset, +08:00 and Z forms map to the same instant', () {
      final plain = parseCwaTime('2026-12-18 18:00:00');
      final offset = parseCwaTime('2026-12-18T18:00:00+08:00');
      final zulu = parseCwaTime('2026-12-18T10:00:00Z');
      expect(plain, isNotNull);
      expect(plain!.isUtc, isTrue);
      expect(plain, DateTime.utc(2026, 12, 18, 10));
      expect(offset, plain);
      expect(zulu, plain);
      expect(formatTaiwanTime(plain), '18:00');
      expect(formatTaiwanDateTime(plain), '12/18 18:00');
    });

    test('display does not depend on the device local zone', () {
      final instant = DateTime.utc(2026, 12, 18, 16, 30);
      expect(formatTaiwanTime(instant), '00:30');
      expect(taiwanDateString(instant), '2026-12-19');
      expect(formatTaiwanDateTime(instant.toLocal()), '12/19 00:30');
    });

    test('invalid input is null, never now', () {
      expect(parseCwaTime(''), isNull);
      expect(parseCwaTime('2026-13-01 00:00:00'), isNull);
      expect(parseCwaTime('2026-02-30 00:00:00'), isNull);
      expect(parseCwaTime('2026-12-18 25:00:00'), isNull);
      expect(parseCwaTime('tomorrow'), isNull);
      expect(parseCwaTime(null), isNull);
      expect(parseCwaTime(20261218), isNull);
    });
  });
}
