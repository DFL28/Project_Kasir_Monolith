// ignore_for_file: avoid_print
import 'package:mysql_client/mysql_client.dart';

void main() async {
  print('⏳ Sedang mencoba menyambungkan ke database XAMPP MySQL...');
  try {
    final conn = await MySQLConnection.createConnection(
      host:
          "gateway01.ap-southeast-1.prod.aws.tidbcloud.com", // Kembali menggunakan IP lokal murni
      port: 4000,
      userName: "3MYgHDwpMPDErWq.root",
      password: "NxpdSoDsL0hlTsd0", // Menggunakan user baru yang lebih aman
      databaseName: "kasir_management", // Nama database Anda
      secure:
          true, // Wajib di-true untuk TiDB Cloud karena koneksi Serverless wajib SSL
    );

    await conn.connect();
    print('\n✅ SUKSES: Berhasil tersambung ke database kasir_management!');

    // Testing tarik data untuk membuktikan
    print('⏳ Sedang mengecek tabel data User...');
    var result = await conn.execute("SELECT * FROM users");
    print(
      '✅ BERHASIL mendeteksi ${result.rows.length} akun user di dalam tabel.',
    );

    for (final row in result.rows) {
      print(
        '   -> Terbaca akun dengan Nama: ${row.assoc()['name']} (Posisi: ${row.assoc()['role']})',
      );
    }

    await conn.close();
  } catch (e) {
    print(
      '\n❌ GAGAL KONEK: Pastikan XAMPP (Apache & MySQL) Anda sudah diklik "Start" (berwarna hijau).',
    );
    print('Detail Error: $e');
  }
}
