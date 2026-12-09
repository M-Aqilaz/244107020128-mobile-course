# Minggu 15: Secure Mobile Development

**Identitas Mahasiswa:**
- **Nama:** Muhammad Aqil Azami
- **NIM:** 244107020128
- **Kelas:** TI-3H
- **Mata Kuliah:** Praktikum Pemrograman Mobile

---

## 1. Tujuan & Ruang Lingkup

Praktikum Minggu 15 berfokus pada peninjauan keamanan aplikasi `campus_notify` secara menyeluruh berdasarkan OWASP Mobile Top 10 (2024), penerapan *hardening* pada kode dan konfigurasi Android, pengujian negatif, serta penyusunan dokumentasi risiko (`threat-model.md`, `security-review.md`, dan `risk-register.md`).

---

## 2. Ringkasan Hardening & Verifikasi

1. **Konfigurasi Android & Jaringan:**
   - `android/app/src/main/AndroidManifest.xml`: menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `android:networkSecurityConfig="@xml/network_security_config"`.
   - `android/app/src/main/res/xml/network_security_config.xml`: memblokir cleartext traffic (`cleartextTrafficPermitted="false"`).
2. **Certificate Pinning & Konfigurasi Environment:**
   - `lib/core/network/pinned_dio_factory.dart`: menggunakan `String.fromEnvironment('API_BASE_URL')` untuk konfigurasi non-rahasia dan `buildPinnedDio()` dengan `SecurityContext(withTrustedRoots: false)` serta `badCertificateCallback` yang selalu mengembalikan `false`.
3. **Build Hardening & Pengujian:**
   - `dart format --output=none --set-exit-if-changed lib test`: Lulus.
   - `flutter analyze --fatal-infos`: 0 issues.
   - `flutter test`: **62/62 test lulus** (termasuk 4 test baru di `test/security_hardening_test.dart`).
   - `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols`: Berhasil menghasilkan `app-release.aab` ter-obfuscate.

---

## 3. Refleksi

### 1. Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?
Kebocoran token autentikasi (`access_token` / `refresh_token`) dan API key adalah risiko paling berdampak karena memberi akses langsung ke akun mahasiswa dan kuota layanan AI tanpa perlu mengetahui password pengguna.

### 2. Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?
Sebelumnya `AndroidManifest.xml` belum menonaktifkan `allowBackup` dan `usesCleartextTraffic`, serta belum ada factory Dio dengan certificate pinning. Perbaikan diprioritaskan pada konfigurasi OS (`AndroidManifest.xml` & `network_security_config.xml`) dan `PinnedDioFactory` karena berdampak langsung pada perlindungan data saat transit dan saat perangkat di-backup.

### 3. Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?
Saran AI untuk menyimpan API key melalui `--dart-define` ditolak karena nilai `--dart-define` ikut terkompilasi ke dalam biner aplikasi dan tetap dapat diekstrak dengan dekompilasi. `--dart-define` hanya digunakan untuk konfigurasi non-rahasia seperti `API_BASE_URL`.

### 4. Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?
Penggunaan debug signing key untuk build AAB lokal diterima sementara karena keystore produksi tidak boleh masuk ke repository Git; distribusi nyata wajib menggunakan release keystore melalui GitHub Secrets.
