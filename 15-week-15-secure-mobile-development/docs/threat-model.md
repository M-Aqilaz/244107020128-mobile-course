# Threat Model — Campus Notify (`v1.5.0+3`)

**Identitas:** Muhammad Aqil Azami (244107020128 / TI-3H)

| Aset | Ancaman | Jalur Serangan | Kontrol yang Ada / Diterapkan | Tingkat Risiko Awal |
| :--- | :--- | :--- | :--- | :--- |
| Access & Refresh Token | Pencurian sesi pengguna | Storage lokal, backup Android, log aplikasi | `TokenStore` berbasis `FlutterSecureStorage`, `android:allowBackup="false"`, `TelemetryService.sanitizeLog()` | Tinggi |
| API Key Asisten AI (`AiKeyStore`) | Ekstraksi kunci API | Reverse engineering biner, `SharedPreferences` | Disimpan di `flutter_secure_storage`, tidak memakai `--dart-define` untuk secret | Tinggi |
| Komunikasi API & Pengumuman | Penyadapan / MitM | Jaringan publik HTTP / sertifikat palsu | `usesCleartextTraffic="false"`, `network_security_config.xml`, `buildPinnedDio()` menolak sertifikat tak dikenal | Sedang |
| Data Profil Mahasiswa (Email, NIM) | Kebocoran PII ke pihak ketiga | Analytics, Crashlytics, prompt AI | `TelemetryService.sanitizeParameters()`, `SendAiQueryUseCase` privacy guard | Sedang |
| Kode & Artefak Rilis (AAB/APK) | Analisis statis & modifikasi | Decompile APK/AAB tanpa obfuscation | Build release dengan `--obfuscate --split-debug-info=build/symbols` | Sedang |
