import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TelemetryEventRecord {
  const TelemetryEventRecord({
    required this.name,
    required this.parameters,
    required this.timestamp,
  });

  final String name;
  final Map<String, Object> parameters;
  final DateTime timestamp;
}

class TelemetryErrorRecord {
  const TelemetryErrorRecord({
    required this.error,
    required this.reason,
    required this.fatal,
    required this.timestamp,
  });

  final String error;
  final String reason;
  final bool fatal;
  final DateTime timestamp;
}

class TelemetryService {
  TelemetryService({bool isFirebaseReady = false}) {
    _isFirebaseReady = isFirebaseReady;
  }

  bool _isFirebaseReady = false;
  final List<TelemetryEventRecord> _recordedEvents = [];
  final List<TelemetryErrorRecord> _recordedErrors = [];

  bool get isFirebaseReady => _isFirebaseReady;
  List<TelemetryEventRecord> get recordedEvents =>
      List.unmodifiable(_recordedEvents);
  List<TelemetryErrorRecord> get recordedErrors =>
      List.unmodifiable(_recordedErrors);

  static const Set<String> _sensitiveKeys = {
    'token',
    'access_token',
    'refresh_token',
    'password',
    'email',
    'user_id',
    'uid',
    'api_key',
    'apikey',
    'secret',
    'authorization',
    'phone',
    'nim',
  };

  /// Mengonfigurasi handler error global Flutter & PlatformDispatcher
  /// ke Firebase Crashlytics apabila Firebase aktif.
  void initCrashlytics({required bool isFirebaseReady}) {
    _isFirebaseReady = isFirebaseReady;

    if (_isFirebaseReady) {
      FlutterError.onError = (errorDetails) {
        _recordedErrors.add(
          TelemetryErrorRecord(
            error: sanitizeLog(errorDetails.exceptionAsString()),
            reason: 'flutter_fatal_error',
            fatal: true,
            timestamp: DateTime.now(),
          ),
        );
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        final sanitized = sanitizeLog(error.toString());
        _recordedErrors.add(
          TelemetryErrorRecord(
            error: sanitized,
            reason: 'platform_dispatcher_error',
            fatal: true,
            timestamp: DateTime.now(),
          ),
        );
        FirebaseCrashlytics.instance.recordError(sanitized, stack, fatal: true);
        return true;
      };
    } else {
      FlutterError.onError = (errorDetails) {
        _recordedErrors.add(
          TelemetryErrorRecord(
            error: sanitizeLog(errorDetails.exceptionAsString()),
            reason: 'flutter_local_error',
            fatal: true,
            timestamp: DateTime.now(),
          ),
        );
        FlutterError.presentError(errorDetails);
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        _recordedErrors.add(
          TelemetryErrorRecord(
            error: sanitizeLog(error.toString()),
            reason: 'platform_local_error',
            fatal: true,
            timestamp: DateTime.now(),
          ),
        );
        return true;
      };
    }
  }

  /// Mencatat event Analytics non-sensitif setelah membersihkan parameter.
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    final sanitized = sanitizeParameters(parameters);
    _recordedEvents.add(
      TelemetryEventRecord(
        name: name,
        parameters: sanitized,
        timestamp: DateTime.now(),
      ),
    );

    if (_isFirebaseReady) {
      try {
        await FirebaseAnalytics.instance.logEvent(
          name: name,
          parameters: sanitized,
        );
      } catch (_) {
        // Fallback aman jika layanan Analytics belum terhubung di perangkat uji.
      }
    }
  }

  /// Mengirim laporan error non-fatal yang sudah disamarkan ke Crashlytics.
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String reason = '',
  }) async {
    final sanitizedError = sanitizeLog(error.toString());
    final sanitizedReason = sanitizeLog(reason);

    _recordedErrors.add(
      TelemetryErrorRecord(
        error: sanitizedError,
        reason: sanitizedReason,
        fatal: false,
        timestamp: DateTime.now(),
      ),
    );

    if (_isFirebaseReady) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          sanitizedError,
          stack,
          reason: sanitizedReason,
          fatal: false,
        );
      } catch (_) {
        // Fallback aman jika Crashlytics gagal dihubungi.
      }
    }
  }

  /// Menghapus token, email, API key, dan kredensial sebelum dikirim ke log atau AI.
  static String sanitizeLog(String rawLog) {
    var result = rawLog;

    // Mask email addresses
    result = result.replaceAll(
      RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}'),
      '[EMAIL_REDACTED]',
    );

    // Mask Bearer tokens
    result = result.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      'Bearer [TOKEN_REDACTED]',
    );

    // Mask Google / Firebase / Gemini API keys
    result = result.replaceAll(
      RegExp(r'AIza[0-9A-Za-z\-_]{20,}'),
      '[API_KEY_REDACTED]',
    );

    // Mask key=value or key: value secrets
    result = result.replaceAllMapped(
      RegExp(
        r'(password|token|secret|api_key|apikey)\s*[:=]\s*([^\s,&]+)',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}=[REDACTED]',
    );

    return result;
  }

  /// Menyaring parameter Analytics agar tidak mengandung pengenal pribadi (PII).
  static Map<String, Object> sanitizeParameters(Map<String, Object>? params) {
    if (params == null || params.isEmpty) return const {};

    final cleaned = <String, Object>{};
    for (final entry in params.entries) {
      final lowerKey = entry.key.toLowerCase();
      final isSensitive = _sensitiveKeys.any((k) => lowerKey.contains(k));
      if (isSensitive) {
        continue;
      }

      final value = entry.value;
      if (value is String) {
        cleaned[entry.key] = sanitizeLog(value);
      } else {
        cleaned[entry.key] = value;
      }
    }
    return cleaned;
  }
}

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return TelemetryService();
});
