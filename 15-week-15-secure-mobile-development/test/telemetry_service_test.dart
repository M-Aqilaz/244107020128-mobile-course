import 'package:campus_notify/features/monitoring/telemetry_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TelemetryService', () {
    test('sanitizeLog masks email, bearer token, api key, and password', () {
      const raw =
          'User 244107020128@student.polinema.ac.id failed with '
          'Bearer eyJhbGciOiJIUzI1NiJ9.abc.xyz and '
          'key AIzaSyDummyKeyValue1234567890abcd and password=rahasia';

      final sanitized = TelemetryService.sanitizeLog(raw);

      expect(sanitized, isNot(contains('244107020128@student.polinema.ac.id')));
      expect(sanitized, contains('[EMAIL_REDACTED]'));
      expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(sanitized, contains('Bearer [TOKEN_REDACTED]'));
      expect(sanitized, isNot(contains('AIzaSyDummyKeyValue1234567890abcd')));
      expect(sanitized, contains('[API_KEY_REDACTED]'));
      expect(sanitized, isNot(contains('rahasia')));
      expect(sanitized, contains('password=[REDACTED]'));
    });

    test('sanitizeParameters drops sensitive keys and keeps safe keys', () {
      final cleaned = TelemetryService.sanitizeParameters({
        'screen_name': 'home',
        'app_version': '1.4.0+2',
        'email': 'mhs@polinema.ac.id',
        'token': 'secret-token',
        'user_id': '244107020128',
        'password': '123',
        'nim': '244107020128',
      });

      expect(cleaned['screen_name'], 'home');
      expect(cleaned['app_version'], '1.4.0+2');
      expect(cleaned.containsKey('email'), isFalse);
      expect(cleaned.containsKey('token'), isFalse);
      expect(cleaned.containsKey('user_id'), isFalse);
      expect(cleaned.containsKey('password'), isFalse);
      expect(cleaned.containsKey('nim'), isFalse);
    });

    test('logEvent records non-sensitive event in fallback mode', () async {
      final service = TelemetryService(isFirebaseReady: false);

      await service.logEvent(
        name: 'beta_feedback_sent',
        parameters: {'screen_name': 'home', 'email': 'leak@example.com'},
      );

      expect(service.recordedEvents.length, 1);
      expect(service.recordedEvents.first.name, 'beta_feedback_sent');
      expect(service.recordedEvents.first.parameters['screen_name'], 'home');
      expect(
        service.recordedEvents.first.parameters.containsKey('email'),
        isFalse,
      );
    });

    test('recordNonFatalError sanitizes error and reason', () async {
      final service = TelemetryService(isFirebaseReady: false);

      await service.recordNonFatalError(
        Exception('Failed auth for user@polinema.ac.id'),
        StackTrace.current,
        reason: 'Bearer mySecretToken123',
      );

      expect(service.recordedErrors.length, 1);
      final record = service.recordedErrors.first;
      expect(record.fatal, isFalse);
      expect(record.error, contains('[EMAIL_REDACTED]'));
      expect(record.reason, contains('Bearer [TOKEN_REDACTED]'));
    });

    test('initCrashlytics configures handlers safely when Firebase is off', () {
      final prevFlutterError = FlutterError.onError;
      final prevPlatformError = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = prevFlutterError;
        PlatformDispatcher.instance.onError = prevPlatformError;
      });

      final service = TelemetryService();
      service.initCrashlytics(isFirebaseReady: false);

      expect(service.isFirebaseReady, isFalse);
      expect(FlutterError.onError, isNotNull);
      expect(PlatformDispatcher.instance.onError, isNotNull);
    });
  });
}
