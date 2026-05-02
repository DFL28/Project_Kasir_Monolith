import 'package:mysql_client/mysql_client.dart';
import 'package:flutter/foundation.dart';

class DatabaseConfig {
  static const host = String.fromEnvironment(
    'DB_HOST',
    defaultValue: '127.0.0.1',
  );
  static const port = int.fromEnvironment('DB_PORT', defaultValue: 3306);
  static const user = String.fromEnvironment(
    'DB_USER',
    defaultValue: 'kasir_app',
  );
  static const password = String.fromEnvironment(
    'DB_PASSWORD',
    defaultValue: 'kasir123',
  );
  static const database = String.fromEnvironment(
    'DB_NAME',
    defaultValue: 'kasir_management',
  );
  static const secure = bool.fromEnvironment('DB_SECURE');
}

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  MySQLConnection? _connection;

  Future<MySQLConnection> get connection async {
    if (_connection != null && _connection!.connected) {
      return _connection!;
    }
    _connection = await _initConnection();
    return _connection!;
  }

  Future<MySQLConnection> _initConnection() async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Flutter Web tidak bisa konek langsung ke MySQL. '
        'Jalankan aplikasi sebagai Windows/Desktop, atau buat backend API.',
      );
    }

    debugPrint(
      'Mencoba menyambungkan ke Database MySQL '
      '${DatabaseConfig.host}:${DatabaseConfig.port}/${DatabaseConfig.database} '
      'sebagai user ${DatabaseConfig.user}...',
    );

    final conn = await MySQLConnection.createConnection(
      host: DatabaseConfig.host,
      port: DatabaseConfig.port,
      userName: DatabaseConfig.user,
      password: DatabaseConfig.password,
      databaseName: DatabaseConfig.database,
      secure: DatabaseConfig.secure,
    );

    await conn.connect();
    debugPrint('BERHASIL: Tersambung ke database ${DatabaseConfig.database}!');
    return conn;
  }
}
