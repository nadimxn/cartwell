import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/config/app_config.dart';
import '../domain/app_user.dart';

/// The user restored at startup, or null for a guest.
final initialUserProvider = Provider<AppUser?>((ref) => null);

/// The signed-in user, or null while shopping as a guest.
final sessionProvider = NotifierProvider<SessionController, AppUser?>(
  SessionController.new,
);

/// Everything personal is stored under this id.
final ownerIdProvider = Provider<String>(
  (ref) => ref.watch(sessionProvider)?.id ?? AppConfig.guestOwnerId,
);

class SessionController extends Notifier<AppUser?> {
  @override
  AppUser? build() => ref.watch(initialUserProvider);

  Future<void> signIn({required String email, required String password}) async {
    final user = await ref
        .read(authRepositoryProvider)
        .signIn(email: email, password: password);
    await _enter(user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, password: password);
    await _enter(user);
  }

  Future<void> _enter(AppUser user) async {
    await ref.read(authRepositoryProvider).claimGuestData(user.id);
    await ref.read(preferencesProvider).setSignedInUserId(user.id);
    state = user;
  }

  Future<void> rename(String name) async {
    final user = state;
    if (user == null) return;
    state = await ref.read(authRepositoryProvider).updateName(user.id, name);
  }

  Future<void> signOut() async {
    await ref.read(preferencesProvider).setSignedInUserId(null);
    state = null;
  }
}
