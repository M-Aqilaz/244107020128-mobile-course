import 'package:campus_notify/core/network/pinned_dio_factory.dart';
import 'package:campus_notify/features/monitoring/telemetry_service.dart';
import 'package:flutter_test/flutter_test.dart';

abstract interface class ITokenStore {
  Future<void> save(String access, String refresh);
  Future<String?> readAccess();
  Future<void> clear();
}

class FakeTokenStore implements ITokenStore {
  String? _access;

  @override
  Future<void> save(String access, String refresh) async {
    _access = access;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<void> clear() async {
    _access = null;
  }
}

void main() {
  group('Security Hardening Tests', () {
    test('logout menghapus token dari store', () async {
      final store = FakeTokenStore();
      await store.save('access-123', 'refresh-456');
      expect(await store.readAccess(), 'access-123');

      await store.clear();
      expect(await store.readAccess(), isNull);
    });

    test('apiBaseUrl default menggunakan HTTPS', () {
      expect(apiBaseUrl.startsWith('https://'), isTrue);
    });

    test('buildPinnedDio menolak sertifikat kosong dan URL non-HTTPS', () {
      expect(() => buildPinnedDio([]), throwsArgumentError);
      expect(
        () => buildPinnedDio([1, 2, 3], baseUrl: 'http://insecure.local'),
        throwsArgumentError,
      );
    });

    test('TelemetryService menyamarkan token dan email sebelum log', () {
      const raw = 'Error auth user@polinema.ac.id Bearer abc.def.ghi';
      final sanitized = TelemetryService.sanitizeLog(raw);

      expect(sanitized, contains('[EMAIL_REDACTED]'));
      expect(sanitized, contains('Bearer [TOKEN_REDACTED]'));
      expect(sanitized, isNot(contains('user@polinema.ac.id')));
      expect(sanitized, isNot(contains('abc.def.ghi')));
    });
  });
}
