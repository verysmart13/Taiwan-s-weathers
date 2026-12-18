import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/authorization_session.dart';

void main() {
  group('UT-02 AuthorizationSession', () {
    test('trims surrounding whitespace and keeps the value in memory', () {
      final session = AuthorizationSession();
      expect(session.hasValue, isFalse);
      expect(
        session.submit('  CWA-DEMO-ONLY  '),
        AuthorizationInputResult.applied,
      );
      expect(session.hasValue, isTrue);
      expect(session.value, 'CWA-DEMO-ONLY');
    });

    test('rejects internal whitespace without changing the value', () {
      final session = AuthorizationSession();
      expect(
        session.submit('DEMO KEY'),
        AuthorizationInputResult.whitespaceRejected,
      );
      expect(session.hasValue, isFalse);
      session.submit('OLD');
      expect(
        session.submit('NEW\nKEY'),
        AuthorizationInputResult.whitespaceRejected,
      );
      expect(session.value, 'OLD');
      expect(
        AuthorizationSession.messageFor(
          AuthorizationInputResult.whitespaceRejected,
        ),
        '授權碼中不可包含空白或換行，請檢查後再試',
      );
    });

    test('empty submit: error without a value, keep with an existing one', () {
      final session = AuthorizationSession();
      expect(session.submit('   '), AuthorizationInputResult.emptyRejected);
      expect(
        AuthorizationSession.messageFor(AuthorizationInputResult.emptyRejected),
        '請輸入 Authorization，或關閉視窗繼續瀏覽示範',
      );
      session.submit('EXISTING');
      expect(session.submit(''), AuthorizationInputResult.keptExisting);
      expect(session.value, 'EXISTING');
    });

    test('clear removes it; a new session never restores it', () {
      final session = AuthorizationSession()..submit('SECRET-VALUE');
      expect(session.toString(), isNot(contains('SECRET-VALUE')));
      session.clear();
      expect(session.hasValue, isFalse);
      expect(session.value, isNull);
      session.submit('SECRET-VALUE');
      expect(AuthorizationSession().hasValue, isFalse);
    });
  });
}
