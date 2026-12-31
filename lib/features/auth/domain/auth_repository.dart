import 'app_user.dart';

/// Accounts. The bundled implementation keeps them on this device only.
abstract interface class AuthRepository {
  Future<AppUser?> byId(String id);

  /// Throws an `AuthException` when the email is already registered.
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  });

  /// Throws an `AuthException` when the email and password do not match.
  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> updateName(String userId, String name);

  /// Moves everything a guest collected into the account they signed in to.
  Future<void> claimGuestData(String userId);
}
