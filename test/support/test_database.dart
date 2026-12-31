import 'dart:io';

import 'package:cartwell/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens a fresh in-memory database with the real schema and seed files.
Future<Database> openTestDatabase({
  DateTime Function() now = DateTime.now,
}) async {
  sqfliteFfiInit();
  final db = await AppDatabase.open(
    factory: createDatabaseFactoryFfi(noIsolate: true),
    path: inMemoryDatabasePath,
    loadAsset: (path) => File(path).readAsString(),
    now: now,
  );
  addTearDown(db.close);
  return db;
}
