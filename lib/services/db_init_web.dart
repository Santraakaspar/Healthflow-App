import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite/sqflite.dart';

// Web implementation: use sqflite_ffi_web factory
Future<void> initializeDatabaseFactory(String filePath) async {
  databaseFactory = databaseFactoryFfiWeb;
}
