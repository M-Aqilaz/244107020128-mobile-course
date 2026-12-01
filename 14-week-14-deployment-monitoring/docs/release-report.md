# Release Report — Kandidat Beta v1.4.0+2

**Identitas:**
- **Nama:** Muhammad Aqil Azami (244107020128 / TI-3H)
- **Aplikasi:** `campus_notify`
- **Versi Rilis:** `1.4.0+2` (Minor: 1.4.0, Build Number: 2)
- **Track Target:** Internal Testing (Google Play Console) / Privat (Firebase App Distribution)

---

## 1. Ringkasan Kandidat Rilis & Hasil Pemeriksaan

Kandidat rilis `1.4.0+2` disiapkan dari branch `main` setelah seluruh pemeriksaan lokal dan build AAB selesai:
- `dart format --output=none --set-exit-if-changed lib test`: **Lulus**
- `flutter analyze --fatal-infos`: **0 issues**
- `flutter test`: **58/58 test lulus** (termasuk 5 unit test `TelemetryService`)
- `flutter build appbundle --release`: menghasilkan `build/app/outputs/bundle/release/app-release.aab` (ditandatangani debug key untuk pengujian lokal; release signing key produksi disimpan di luar repository).

---

## 2. Distribusi Internal & Keterbatasan Layanan

**Status Akses Layanan:**
- Akun **Google Play Console** berbayar dan project **Firebase Console** live (`google-services.json`) tidak tersedia pada lingkungan praktikum ini.
- Karena keterbatasan tersebut, unggahan ke Play Console track *Internal testing* maupun Firebase App Distribution **tidak dapat dieksekusi secara langsung ke server produksi**.

**Demonstrasi Alternatif yang Dilakukan:**
- Kompilasi penuh **Android App Bundle (`app-release.aab`)** dan **APK (`app-release.apk`)** diverifikasi secara lokal dan otomatis melalui pipeline GitHub Actions (`android-builds` artifact).
- Integrasi `firebase_crashlytics` dan `firebase_analytics` diimplementasikan pada `lib/features/monitoring/telemetry_service.dart` dan diaktifkan di `lib/main.dart` dengan guard `isFirebaseReady` sehingga kode siap langsung terhubung ke Firebase begitu `google-services.json` ditambahkan, sekaligus aman dijalankan pada mode fallback pengujian lokal.

---

## 3. Spesifikasi Telemetry (Crashlytics & Analytics)

### a. Error Handling Global (`main.dart` & `TelemetryService`)
- `FlutterError.onError` diarahkan ke `FirebaseCrashlytics.instance.recordFlutterFatalError` saat Firebase aktif.
- `PlatformDispatcher.instance.onError` diarahkan ke `FirebaseCrashlytics.instance.recordError(..., fatal: true)`.
- Error non-fatal dicatat melalui `TelemetryService.recordNonFatalError()` dengan sanitasi pesan terlebih dahulu.

### b. Event Analytics Non-Sensitif
| Nama Event | Parameter | Arti / Tujuan |
| :--- | :--- | :--- |
| `beta_feedback_sent` | `screen_name: 'home'`, `app_version: '1.4.0+2'`, `track: 'internal_beta'` | Mengukur keterlibatan tester saat menekan tombol telemetry/feedback di layar utama tanpa mengirim data pribadi. |

Seluruh parameter disaring oleh `TelemetryService.sanitizeParameters()` untuk membuang key sensitif (`email`, `token`, `password`, `user_id`, `api_key`, `nim`).

---

## 4. Penggunaan AI dalam Analisis Log & Verifikasi

Sebelum log dikirim ke AI untuk analisis akar masalah, seluruh data sensitif disamarkan menggunakan `TelemetryService.sanitizeLog()`:

**Contoh Log yang Sudah Disamarkan:**
```text
[NON-FATAL] AuthException: Failed auth for [EMAIL_REDACTED]
Header: Authorization: Bearer [TOKEN_REDACTED]
Endpoint: https://api.campus.local/v1/login?api_key=[API_KEY_REDACTED]
```

**Hipotesis & Verifikasi:**
1. **Hipotesis AI:** Kegagalan autentikasi berasal dari token kadaluarsa atau format kredensial tidak valid saat refresh sesi.
2. **Langkah Verifikasi:**
   - Cek `AuthRepositoryImpl` dan `RefreshTokenUseCase` pada kode sumber.
   - Pastikan unit test `auth_usecase_test.dart` dan `telemetry_service_test.dart` lulus untuk skenario token kosong dan sanitasi log.
   - Uji ulang pada build beta sebelum memperluas distribusi.

---

## 5. Keputusan Rilis & Tindak Lanjut

- **Keputusan Saat Ini:** **Tahan di tahap kandidat internal / siap uji perangkat**.
- **Alasan:** Pemeriksaan statis, 58 test, dan build AAB sudah lulus, namun verifikasi dashboard Crashlytics/Analytics live dan instalasi opt-in tester di Play Console belum dilakukan karena keterbatasan akses akun.
- **Langkah Berikutnya:**
  1. Tambahkan `google-services.json` dari Firebase Console dan keystore rilis di GitHub Secrets.
  2. Unggah `app-release.aab` ke Play Console *Internal testing* dan verifikasi event `beta_feedback_sent` serta satu error non-fatal uji di dashboard Firebase.
  3. Pantau metrik *crash-free users* selama pengujian internal sebelum promosi ke *Closed testing*.
