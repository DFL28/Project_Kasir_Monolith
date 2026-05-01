import 'package:mysql_client/mysql_client.dart';
import 'package:flutter/foundation.dart';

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
    debugPrint('Mencoba menyambungkan ke TiDB Cloud Serverless.....');
    final conn = await MySQLConnection.createConnection(
      host: "gateway01.ap-southeast-1.prod.aws.tidbcloud.com",
      port: 4000,
      userName: "3MYgHDwpMPDErWq.root",
      password: "NxpdSoDsL0hlTsd0",
      databaseName: "kasir_management",
      secure: true, // Wajib TRUE untuk Cloud
    );

    await conn.connect();
    debugPrint('BERHASIL: Tersambung ke database kasir_management!');
    return conn;
  }
}
