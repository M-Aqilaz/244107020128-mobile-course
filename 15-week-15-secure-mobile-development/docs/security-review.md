# Security Review — Campus Notify (`v1.5.0+3`)

**Identitas:** Muhammad Aqil Azami (244107020128 / TI-3H)

## 1. Temuan & Mitigasi

| ID | Temuan | Bukti | Dampak | Mitigasi | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| SEC-01 | `AndroidManifest.xml` belum menonaktifkan `allowBackup` dan `usesCleartextTraffic` secara eksplisit | `android/app/src/main/AndroidManifest.xml` | Data aplikasi berpotensi ikut ter-backup dan traffic HTTP tidak diblokir di level OS | Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `@xml/network_security_config` | **Selesai** |
| SEC-02 | Belum ada konfigurasi Dio dengan certificate pinning & penolakan URL non-HTTPS | `lib/core/network/` | Rentan terhadap serangan MitM pada jaringan publik jika hanya mengandalkan CA sistem | Menambahkan `lib/core/network/pinned_dio_factory.dart` dengan `SecurityContext(withTrustedRoots: false)` dan `badCertificateCallback = false` | **Selesai** |
| SEC-03 | Potensi kebocoran email/token pada log error dan parameter Analytics | `lib/features/monitoring/telemetry_service.dart` | PII dan token sesi dapat terbaca di log Crashlytics atau saat log dianalisis AI | Sanitasi otomatis lewat `sanitizeLog()` & `sanitizeParameters()`, diuji di `telemetry_service_test.dart` & `security_hardening_test.dart` | **Selesai** |
| SEC-04 | Build release belum menggunakan obfuscation simbol Dart | Perintah build CI/lokal | Memudahkan pembacaan nama kelas/method saat APK/AAB didekompilasi | Menjalankan `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` | **Selesai** |

## 2. Review AI vs Verifikasi Manual

- **Prompt (konteks disamarkan):** Meminta review keamanan konfigurasi Android, penyimpanan token (`TokenStore`), dan jaringan (`Dio`) pada aplikasi `campus_notify` tanpa menyertakan token atau kredensial asli.
- **Temuan AI yang Diterima & Diverifikasi:**
  - AI menyarankan menonaktifkan `android:allowBackup` dan `usesCleartextTraffic` di `AndroidManifest.xml` serta membuat `network_security_config.xml`. Diverifikasi langsung pada kode dan dokumentasi Android.
  - AI menyarankan `buildPinnedDio` dengan `SecurityContext(withTrustedRoots: false)` dan `badCertificateCallback` mengembalikan `false`. Diverifikasi dengan unit test negatif di `test/security_hardening_test.dart`.
- **Temuan AI yang Ditolak:**
  - AI sempat menyarankan menyimpan API key backend melalui `--dart-define`. Saran ini **ditolak** karena nilai `--dart-define` ikut terkompilasi ke dalam biner aplikasi dan tetap dapat diekstrak; `--dart-define` hanya dipakai untuk `API_BASE_URL` non-rahasia.
