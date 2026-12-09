import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Konfigurasi Base URL eksplisit per environment.
/// Nilai --dart-define ikut terkompilasi ke biner, sehingga tidak boleh
/// digunakan untuk menyimpan API key atau secret privat.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://staging.campus-notify.polinema.ac.id',
);

/// Membangun instance Dio dengan certificate pinning berbasis CA/sertifikat
/// yang dipercaya dan menolak sertifikat tidak dikenal.
Dio buildPinnedDio(List<int> pinnedCaBytes, {String? baseUrl}) {
  if (pinnedCaBytes.isEmpty) {
    throw ArgumentError.value(
      pinnedCaBytes,
      'pinnedCaBytes',
      'Sertifikat CA untuk pinning tidak boleh kosong.',
    );
  }

  final effectiveUrl = baseUrl ?? apiBaseUrl;
  final uri = Uri.tryParse(effectiveUrl);
  if (uri == null || uri.scheme != 'https') {
    throw ArgumentError.value(
      effectiveUrl,
      'baseUrl',
      'Komunikasi API wajib menggunakan HTTPS.',
    );
  }

  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(pinnedCaBytes);

  return Dio(BaseOptions(baseUrl: effectiveUrl))
    ..httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(context: context);
        client.badCertificateCallback = (_, _, _) => false;
        return client;
      },
    );
}
