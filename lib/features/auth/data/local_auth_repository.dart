import 'package:sqflite/sqflite.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/app_exception.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';
import 'password_hasher.dart';

/// Keeps accounts in the local database. Passwords are stored only as salted
/// hashes, and nothing is sent anywhere.
class LocalAuthRepository implements AuthRepository {
  const LocalAuthRepository(this._db, {this.now = DateTime.now});

  final Database _db;
  final DateTime Function() now;

  static AppUser _toUser(Map<String, Object?> row) => AppUser(
    id: row['id']! as String,
    name: row['name']! as String,
    email: row['email']! as String,
  );

  @override
  Future<AppUser?> byId(String id) async {
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _toUser(rows.first);
  }

  Future<Map<String, Object?>?> _byEmail(String email) async {
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim()],
    );
    return rows.firstOrNull;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (await _byEmail(email) != null) {
      throw const AuthException(
        'An account with this email already exists. Sign in instead.',
      );
    }
    final hashed = await PasswordHasher.hash(password);
    final user = AppUser(
      id: 'user-${now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().toLowerCase(),
    );
    await _db.insert('users', {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'salt': hashed.salt,
      'password_hash': hashed.hash,
      'created_at': now().millisecondsSinceEpoch,
    });
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final row = await _byEmail(email);
    final matches =
        row != null &&
        await PasswordHasher.verify(
          password,
          HashedPassword(
            salt: row['salt']! as String,
            hash: row['password_hash']! as String,
          ),
        );
    if (!matches) {
      throw const AuthException('That email and password do not match.');
    }
    return _toUser(row);
  }

  @override
  Future<AppUser> updateName(String userId, String name) async {
    await _db.update(
      'users',
      {'name': name.trim()},
      where: 'id = ?',
      whereArgs: [userId],
    );
    final user = await byId(userId);
    if (user == null) throw const AuthException('Please sign in again.');
    return user;
  }

  @override
  Future<void> claimGuestData(String userId) => _db.transaction((txn) async {
    const guest = AppConfig.guestOwnerId;
    // Merge matching cart lines, but never above the per-line limit.
    await txn.rawUpdate(
      '''
      UPDATE cart_items SET quantity = MIN(?, quantity + (
        SELECT g.quantity FROM cart_items g WHERE g.owner_id = ?
          AND g.product_id = cart_items.product_id
          AND g.variant = cart_items.variant))
      WHERE owner_id = ? AND EXISTS (
        SELECT 1 FROM cart_items g WHERE g.owner_id = ?
          AND g.product_id = cart_items.product_id
          AND g.variant = cart_items.variant)''',
      [AppConfig.maxQuantityPerLine, guest, userId, guest],
    );
    for (final table in const [
      'cart_items', 'wishlist', 'recently_viewed', //
      'recent_searches', 'reviews',
    ]) {
      // Rows the account already has win; leftovers are removed below.
      await txn.rawUpdate(
        'UPDATE OR IGNORE $table SET owner_id = ? WHERE owner_id = ?',
        [userId, guest],
      );
      await txn.delete(table, where: 'owner_id = ?', whereArgs: [guest]);
    }
    final hasAddress = (await txn.query(
      'addresses',
      where: 'owner_id = ?',
      whereArgs: [userId],
      limit: 1,
    )).isNotEmpty;
    await txn.update(
      'addresses',
      {'owner_id': userId, if (hasAddress) 'is_default': 0},
      where: 'owner_id = ?',
      whereArgs: [guest],
    );
    await txn.update(
      'orders',
      {'owner_id': userId},
      where: 'owner_id = ?',
      whereArgs: [guest],
    );
  });
}
