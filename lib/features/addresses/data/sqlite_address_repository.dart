import 'package:sqflite/sqflite.dart';

import '../domain/address.dart';
import '../domain/address_repository.dart';

class SqliteAddressRepository implements AddressRepository {
  const SqliteAddressRepository(this._db);

  final Database _db;

  @override
  Future<List<Address>> all(String ownerId) async {
    final rows = await _db.query(
      'addresses',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'is_default DESC, id',
    );
    return [
      for (final row in rows)
        Address.fromJson({...row, 'isDefault': row['is_default']}),
    ];
  }

  @override
  Future<int> save(String ownerId, Address address) =>
      _db.transaction((txn) async {
        final others = await txn.query(
          'addresses',
          columns: ['id'],
          where: 'owner_id = ? AND is_default = 1 AND id <> ?',
          whereArgs: [ownerId, address.id ?? -1],
        );
        final makeDefault = address.isDefault || others.isEmpty;
        if (makeDefault) {
          await txn.update(
            'addresses',
            {'is_default': 0},
            where: 'owner_id = ?',
            whereArgs: [ownerId],
          );
        }
        final values = {
          ...address.toJson()
            ..remove('id')
            ..remove('isDefault'),
          'owner_id': ownerId,
          'is_default': makeDefault ? 1 : 0,
        };
        final id = address.id;
        if (id == null) return txn.insert('addresses', values);
        await txn.update(
          'addresses',
          values,
          where: 'id = ? AND owner_id = ?',
          whereArgs: [id, ownerId],
        );
        return id;
      });

  @override
  Future<void> delete(String ownerId, int id) => _db.transaction((txn) async {
    await txn.delete(
      'addresses',
      where: 'id = ? AND owner_id = ?',
      whereArgs: [id, ownerId],
    );
    final left = await txn.query(
      'addresses',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'is_default DESC, id',
      limit: 1,
    );
    if (left.isNotEmpty && left.first['is_default'] == 0) {
      await txn.update(
        'addresses',
        {'is_default': 1},
        where: 'id = ?',
        whereArgs: [left.first['id']],
      );
    }
  });
}
