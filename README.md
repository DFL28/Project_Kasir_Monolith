# Aplikasi Kasir (Kasir Management)

Aplikasi Kasir adalah sistem Point of Sale (POS) berbasis Flutter yang dirancang untuk mempermudah manajemen penjualan, inventarisasi barang, dan pelaporan keuangan. Aplikasi ini terhubung langsung dengan database MySQL.

## Fitur Utama
- **Manajemen Produk & Inventaris**: Tambah, edit, dan hapus barang, serta pantau stok di berbagai cabang.
- **Transaksi Kasir**: Proses checkout yang cepat.
- **Manajemen Multi-Cabang**: Lacak data penjualan dan stok berdasarkan cabang.
- **Laporan & Grafik**: Visualisasi data penjualan menggunakan `fl_chart`.
- **Cetak Struk & Ekspor Data**: Cetak laporan atau struk dalam format PDF dan ekspor/impor data ke format Excel.
- **Pengaturan Berbasis Peran**: Hak akses yang dapat disesuaikan untuk Pemilik (Owner) dan Karyawan (Kasir).

## Prasyarat
Sebelum menjalankan aplikasi ini, pastikan Anda telah menginstal:
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (versi 3.11 atau yang lebih baru).
- **MySQL Server** (bisa menggunakan [XAMPP](https://www.apachefriends.org/index.html), MAMP, atau MySQL Workbench).
- Editor kode seperti [Visual Studio Code](https://code.visualstudio.com/) atau Android Studio.

---

## Langkah-langkah Menjalankan Aplikasi (Dari Awal)

### 1. Persiapan Database MySQL
Aplikasi ini membutuhkan database MySQL untuk menyimpan data.
1. Jalankan server MySQL (misalnya melalui XAMPP Control Panel, start module **MySQL**).
2. Import file `mysql_setup.sql` melalui phpMyAdmin. File ini otomatis membuat database `kasir_management` beserta tabel awal.
3. Panduan lengkap XAMPP/Laragon ada di `docs/setup-database-lokal.md`.

### 2. Kloning atau Buka Proyek
Buka terminal dan arahkan ke direktori proyek ini, lalu buka proyek menggunakan kode editor pilihan Anda.

### 3. Konfigurasi Koneksi Database
Pastikan aplikasi terhubung dengan database lokal atau server Anda.
1. Buka file konfigurasi database di dalam kode sumber (biasanya ada di `lib/services/database_service.dart`).
2. Default koneksi sudah cocok untuk XAMPP/Laragon:
   - `host`: `127.0.0.1` (atau IP server Anda)
   - `port`: `3306`
   - `user`: `kasir_app`
   - `password`: `kasir123`
   - `database`: `kasir_management`
3. Jika port/password berbeda, gunakan `--dart-define`, contoh:
```bash
flutter run --dart-define=DB_PORT=3304 --dart-define=DB_PASSWORD=password_anda
```

### 4. Instalasi Dependensi
Buka terminal di dalam direktori proyek ini (`h:\PEROJECT KASIR MANAGMENT\kasir_aplikasi`) lalu jalankan perintah berikut untuk mengunduh semua pustaka (packages) yang dibutuhkan:
```bash
flutter pub get
```

### 5. Jalankan Aplikasi
Setelah dependensi selesai diunduh dan database berjalan, Anda dapat mulai menjalankan aplikasi:
1. Untuk koneksi MySQL lokal langsung, jalankan di **Windows/Desktop**, bukan Chrome/Web.
2. Jalankan perintah ini di terminal:
```bash
flutter run -d windows
```
3. Jika menggunakan VS Code, pilih device **Windows** lalu tekan `F5`.

Catatan: target Chrome/Web tidak bisa konek langsung ke MySQL. Jika ingin aplikasi berjalan di Web, perlu backend API sebagai perantara.

## Dependensi Penting
Proyek ini menggunakan beberapa package utama:
- `provider`: State management.
- `mysql_client`: Untuk koneksi dan query ke database MySQL.
- `fl_chart`: Membuat grafik laporan.
- `pdf` & `printing`: Untuk pembuatan dan pencetakan file PDF/struk.
- `excel`: Mengelola file Excel untuk keperluan ekspor/impor.

## Pemecahan Masalah (Troubleshooting)
- **Error koneksi database**: Pastikan server MySQL berjalan dan kredensial (host, port, user, password, dbname) sudah sesuai di `DatabaseService`.
- **Package tidak ditemukan**: Jalankan kembali `flutter pub get` atau `flutter clean` lalu `flutter pub get`.

# Project_Kasir_Monolith
