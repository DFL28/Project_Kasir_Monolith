# Setup Database Lokal XAMPP / Laragon

Panduan ini memakai database lokal yang bisa dibuka melalui phpMyAdmin.

## 1. Jalankan MySQL

### XAMPP

1. Buka XAMPP Control Panel.
2. Klik **Start** pada module **MySQL**.
3. Buka phpMyAdmin: `http://localhost/phpmyadmin`.

Default XAMPP biasanya:

- Host: `127.0.0.1`
- Port: `3306`
- User: `root`
- Password: kosong

### Laragon

1. Buka Laragon.
2. Klik **Start All**.
3. Buka phpMyAdmin dari menu Laragon, atau buka `http://localhost/phpmyadmin` jika phpMyAdmin sudah tersedia.

Default Laragon biasanya:

- Host: `127.0.0.1`
- Port: `3306`
- User: `root`
- Password: kosong

## 2. Import Database

1. Buka phpMyAdmin.
2. Klik tab **Import**.
3. Pilih file `mysql_setup.sql`.
4. Klik **Import / Go**.

File SQL sudah membuat database bernama:

```text
kasir_management
```

Akun awal untuk login aplikasi:

```text
Username: owner
Password: owner123
Role: owner
```

## 3. Konfigurasi Aplikasi

Default aplikasi sudah diset untuk database lokal:

```text
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=kasir_app
DB_PASSWORD=kasir123
DB_NAME=kasir_management
DB_SECURE=false
```

Jadi untuk XAMPP/Laragon default, cukup jalankan:

```bash
flutter run -d windows
```

Jangan jalankan dengan target Chrome/Web untuk koneksi MySQL langsung. Browser tidak bisa membuka koneksi TCP langsung ke MySQL, jadi `flutter run -d chrome` akan gagal login. Jika ingin versi Web, aplikasi perlu backend API, misalnya PHP/Laravel/Node.js, lalu Flutter Web memanggil API tersebut.

Jika port MySQL Anda berbeda, misalnya `3304`, jalankan:

```bash
flutter run -d windows --dart-define=DB_PORT=3304
```

Jika ingin memakai user/password MySQL lain:

```bash
flutter run -d windows --dart-define=DB_USER=root --dart-define=DB_PASSWORD=password_anda
```

Jika menjalankan aplikasi di Android Emulator dan database berada di laptop/PC yang sama, gunakan host emulator:

```bash
flutter run --dart-define=DB_HOST=10.0.2.2
```

Jika port juga berbeda:

```bash
flutter run --dart-define=DB_HOST=10.0.2.2 --dart-define=DB_PORT=3304
```

## 4. Test Koneksi Database

Untuk mengetes koneksi tanpa membuka aplikasi:

```bash
dart run test_db.dart
```

Dengan port khusus:

```bash
dart run -DDB_PORT=3304 test_db.dart
```

Jika test berhasil, terminal akan menampilkan jumlah akun user di tabel `users`.

## Troubleshooting

- Jika muncul error koneksi, pastikan MySQL sudah **Start**.
- Jika database tidak ditemukan, import ulang `mysql_setup.sql`.
- Jika tabel produk error saat tambah produk, pastikan file SQL terbaru sudah dipakai karena aplikasi membutuhkan kolom `size`.
- Jika memakai Android Emulator, jangan gunakan `127.0.0.1`; gunakan `10.0.2.2`.
- Jika memakai HP fisik, gunakan IP laptop/PC dalam jaringan Wi-Fi yang sama, misalnya `192.168.1.10`, dan pastikan firewall mengizinkan koneksi ke port MySQL.
