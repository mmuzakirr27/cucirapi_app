# Cucirapi

Aplikasi manajemen laundry berbasis **Flutter** dan **SQLite** dengan dukungan multi-peran (**Admin**, **Karyawan**, dan **Pelanggan**).

## Fitur Utama

- **Autentikasi & Manajemen Peran**
  - Login, registrasi akun pelanggan, ubah profil, foto profil, dan reset password via verifikasi username & nomor HP.
  - Hak akses terpisah untuk **Admin**, **Karyawan**, dan **Pelanggan**.
- **Pemesanan & Penugasan Karyawan**
  - Pembuatan pesanan multi-layanan (`kg` / `pcs`) dengan perhitungan otomatis `estimasi_selesai` berdasarkan `estimasiHari` layanan terlama.
  - Pemilihan **petugas (karyawan)** pada form pesanan maupun pada halaman detail pesanan.
  - Dukungan pengantaran **Antar Sendiri** dan **Antar Jemput** (dengan ongkir dinamis dari pengaturan outlet, alamat, dan koordinat GPS + tautan Google Maps).
  - Foto kondisi cucian (kamera/galeri), kode promo, serta pengumpulan & penukaran **poin loyalitas**.
- **Tab Tugas Saya (Karyawan)**
  - Karyawan memiliki tab khusus **Tugas Saya** untuk melihat ringkasan tugas aktif/selesai, mencari pesanan yang ditugaskan kepadanya, memfilter status, dan memperbarui progres pengerjaan secara cepat.
- **Timeline Progres, Pembayaran & Rating Ulasan**
  - Pencatatan riwayat perubahan status dan penugasan di tabel `pesanan_log` yang ditampilkan sebagai **Timeline Progres** di halaman detail pesanan.
  - Pencatatan pembayaran kasir (`Tunai`, `QRIS`, `Transfer`) beserta status bayar (`Belum Lunas` / `Lunas`), sisa tagihan, dan kembalian.
  - Form **Rating (1–5 bintang) & Ulasan** bagi pelanggan setelah pesanan berstatus `Selesai`.
- **Struk PDF, QR Code & WhatsApp**
  - Cetak dan unduh struk roll 80mm berformat PDF lengkap dengan QR Code dan informasi outlet.
  - Kirim ringkasan struk langsung ke WhatsApp pelanggan (`wa.me`) atau bagikan file PDF.
- **Pengelolaan Outlet & Keuangan**
  - CRUD **Layanan**, **Karyawan**, **Pelanggan**, **Promo**, dan **Pengeluaran** (termasuk tarik gaji karyawan bulanan otomatis).
  - **Pengaturan Outlet** (nama outlet, alamat, nomor WA toko, dan tarif ongkir antar jemput).
  - **Laporan Keuangan** (omzet, total pengeluaran, laba bersih) serta ekspor laporan ke **CSV**.

## Skema Database SQLite (v5)

Database lokal dikelola di [`lib/helpers/database_helper.dart`](lib/helpers/database_helper.dart) dengan tabel:
- `users`: akun pengguna (`admin`, `karyawan`, `pelanggan`) dan saldo `poin`
- `karyawan`: data staf, jabatan, gaji, status aktif (`user_id` -> `users`)
- `layanan`: daftar layanan laundry, satuan, harga, `estimasi_hari`
- `pesanan`: data transaksi, `estimasi_selesai`, pembayaran, lokasi GPS, `rating`, `ulasan`, `ulasan_at`
- `pesanan_item`: rincian layanan per pesanan
- `pesanan_log`: log timeline perubahan status & penugasan petugas per pesanan
- `promo`: kode diskon & masa berlaku
- `pengeluaran`: catatan biaya operasional & gaji
- `pengaturan_outlet`: profil toko & tarif ongkir antar jemput

## Struktur Direktori

```text
lib/
├── main.dart
├── helpers/
│   ├── csv_helper.dart
│   ├── database_helper.dart
│   ├── format.dart
│   ├── location_helper.dart
│   ├── pdf_helper.dart
│   └── session_helper.dart
├── models/
│   ├── karyawan.dart
│   ├── layanan.dart
│   ├── outlet.dart
│   ├── pengeluaran.dart
│   ├── pesanan.dart
│   ├── pesanan_log.dart
│   ├── promo.dart
│   └── user.dart
├── pages/
│   ├── dashboard_page.dart
│   ├── detail_pesanan_page.dart
│   ├── form_karyawan_page.dart
│   ├── form_pelanggan_page.dart
│   ├── form_pesanan_page.dart
│   ├── kelola_karyawan_page.dart
│   ├── kelola_layanan_page.dart
│   ├── kelola_page.dart
│   ├── kelola_pelanggan_page.dart
│   ├── kelola_pengeluaran_page.dart
│   ├── kelola_promo_page.dart
│   ├── laporan_keuangan_page.dart
│   ├── login_page.dart
│   ├── main_navigation_page.dart
│   ├── pengaturan_outlet_page.dart
│   ├── profil_page.dart
│   ├── register_page.dart
│   ├── reset_password_page.dart
│   ├── riwayat_pesanan_page.dart
│   ├── splash_screen.dart
│   └── tugas_saya_page.dart
├── theme/
│   └── app_theme.dart
└── widgets/
    ├── common.dart
    ├── pesanan_card.dart
    └── promo_popup.dart
```

## Menjalankan Proyek

1. Pastikan Flutter SDK (`>=3.3.0`) sudah terpasang.
2. Instal dependensi:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi:
   ```bash
   flutter run
   ```
4. Jalankan pengujian:
   ```bash
   flutter test
   ```

### Akun Demo Default
- **Username**: `admin`
- **Password**: `admin123`
