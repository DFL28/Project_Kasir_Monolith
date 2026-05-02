// ignore_for_file: avoid_print
import 'package:mysql_client/mysql_client.dart';
import 'package:kasir_aplikasi/services/database_service.dart';

void main() async {
  print('Sedang mencoba menyambungkan ke database MySQL lokal...');
  print(
    'Host: ${DatabaseConfig.host}:${DatabaseConfig.port}/${DatabaseConfig.database}',
  );

  try {
    final conn = await MySQLConnection.createConnection(
      host: DatabaseConfig.host,
      port: DatabaseConfig.port,
      userName: DatabaseConfig.user,
      password: DatabaseConfig.password,
      databaseName: DatabaseConfig.database,
      secure: DatabaseConfig.secure,
    );

    await conn.connect();
    print('\nSUKSES: Berhasil tersambung ke database ${DatabaseConfig.database}!');

    print('Sedang mengecek tabel users...');
    final result = await conn.execute('SELECT * FROM users');
    print('BERHASIL mendeteksi ${result.rows.length} akun user di tabel.');

    for (final row in result.rows) {
      print(
        '   -> Terbaca akun dengan Nama: ${row.assoc()['name']} '
        '(Posisi: ${row.assoc()['role']})',
      );
    }

    await conn.close();
  } catch (e) {
    print(
      '\nGAGAL KONEK: Pastikan MySQL XAMPP/Laragon sudah start dan database sudah di-import.',
    );
    print('Detail Error: $e');
  }
}
