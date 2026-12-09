# Risk Register — Campus Notify (`v1.5.0+3`)

**Identitas:** Muhammad Aqil Azami (244107020128 / TI-3H)

| ID | Risiko Sisa | Dampak | Kemungkinan | Keputusan | Justifikasi & Rencana Tindak Lanjut |
| :--- | :--- | :--- | :--- | :--- | :--- |
| RSK-01 | Certificate pinning belum diuji terhadap endpoint produksi live karena backend kampus belum tersedia | Sedang | Sedang | **Diterima sementara** (untuk tahap praktikum) | `buildPinnedDio()` sudah diuji secara unit test untuk penolakan sertifikat kosong dan URL `http://`. Saat backend produksi aktif, sertifikat CA asli dan backup pin akan dipasang dengan jadwal rotasi tahunan. |
| RSK-02 | Build AAB lokal masih menggunakan debug signing key | Tinggi (jika dirilis publik) | Rendah (hanya internal/lokal) | **Diterima untuk lokal**, ditolak untuk rilis publik | Keystore produksi tidak disimpan di repository Git. Distribusi nyata wajib memakai release keystore melalui GitHub Secrets. |
| RSK-03 | `TokenStore` berbasis `flutter_secure_storage` tetap menyimpan token di memori saat aplikasi berjalan | Sedang | Rendah | **Diterima** | Keterbatasan bawaan perangkat mobile. Mitigasi dilakukan dengan menghapus token saat logout (`clear()`), tidak mencetak token ke log, dan memakai access token berumur pendek. |
