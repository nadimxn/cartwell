import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/address.dart';

final addressesProvider =
    AsyncNotifierProvider<AddressController, List<Address>>(
      AddressController.new,
    );

class AddressController extends AsyncNotifier<List<Address>> {
  @override
  Future<List<Address>> build() =>
      ref.watch(addressRepositoryProvider).all(ref.watch(ownerIdProvider));

  /// Returns the id of the saved address.
  Future<int> save(Address address) async {
    final ownerId = ref.read(ownerIdProvider);
    final repository = ref.read(addressRepositoryProvider);
    final id = await repository.save(ownerId, address);
    state = AsyncData(await repository.all(ownerId));
    return id;
  }

  Future<void> delete(int id) async {
    final ownerId = ref.read(ownerIdProvider);
    final repository = ref.read(addressRepositoryProvider);
    await repository.delete(ownerId, id);
    state = AsyncData(await repository.all(ownerId));
  }
}
