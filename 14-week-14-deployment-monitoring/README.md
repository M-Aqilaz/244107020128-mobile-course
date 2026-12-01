# Minggu 14: Deployment dan Monitoring (*Deployment & Monitoring*)

**Identitas Mahasiswa:**
- **Nama:** Muhammad Aqil Azami
- **NIM:** 244107020128
- **Kelas:** TI-3H
- **Mata Kuliah:** Praktikum Pemrograman Mobile

---

## 1. Implementasi yang Dikerjakan

1. **Kandidat Rilis & Versioning (`pubspec.yaml`):**
   - Versi dinaikkan dari `1.3.0+1` ke `1.4.0+2` (build number naik menjadi `2` untuk kandidat rilis beta).
2. **Firebase Crashlytics & Analytics (`lib/features/monitoring/telemetry_service.dart` & `lib/main.dart`):**
   - Menambahkan package `firebase_crashlytics` dan `firebase_analytics`.
   - Menghubungkan `FlutterError.onError` dan `PlatformDispatcher.instance.onError` ke Crashlytics melalui `TelemetryService.initCrashlytics()`.
   - Menambahkan tombol aksi di `HomePage` untuk memicu event Analytics non-sensitif `beta_feedback_sent` dengan parameter `screen_name`, `app_version`, dan `track`.
   - Menyediakan sanitasi otomatis (`sanitizeLog` dan `sanitizeParameters`) untuk menghapus email, Bearer token, API key, dan password sebelum dicatat atau dianalisis oleh AI.
3. **Laporan Rilis (`docs/release-report.md`):**
   - Mendokumentasikan kandidat rilis, artefak AAB, keterbatasan akses Play Console/Firebase Console, event Analytics, contoh log tersamarkan untuk analisis AI, dan keputusan rilis.
4. **Pengujian Otomatis (`test/telemetry_service_test.dart`):**
   - Menambahkan 5 unit test untuk memastikan sanitasi log/parameter, pencatatan event non-sensitif, pencatatan error non-fatal, dan inisialisasi handler berjalan aman. Total **58/58 test lulus**.

---

## 2. Refleksi

### 1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?
Sebelum memperluas distribusi ke lebih banyak pengguna, diperlukan bukti berupa hasil pemeriksaan statis dan unit/widget test yang lulus penuh pada commit kandidat, artefak AAB release yang berhasil dibangun, catatan hasil uji alur utama oleh tester internal pada perangkat nyata, serta sinyal telemetry dari Crashlytics dan Analytics yang menunjukkan aplikasi stabil tanpa crash baru pada alur utama dan tidak ada kebocoran data sensitif di log.

### 2. Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?
Keputusan diambil berdasarkan gabungan data telemetry dan reproduksi bug. Rilis ditahan (atau di-rollback) jika ditemukan crash berulang pada alur utama (misalnya login atau halaman beranda), penurunan signifikan pada *crash-free users*, atau bug kritikal yang dilaporkan tester dan dapat direproduksi bersama stack trace-nya. Sebaliknya, rilis dilanjutkan jika metrik stabil, isu minor sudah terdokumentasi risikonya, atau perbaikan sudah diverifikasi pada build number berikutnya.

### 3. Data apa yang tidak perlu dikirim ke layanan monitoring?
Data pribadi pengguna (PII) dan kredensial tidak boleh dikirim ke layanan monitoring maupun AI, antara lain alamat email, nomor telepon, NIM/NIK, password, token autentikasi (`Bearer`/JWT), API key, isi formulir sensitif, dan URL privat. Layanan monitoring cukup menerima nama event, nama layar, versi aplikasi, dan stack trace yang sudah disamarkan.
