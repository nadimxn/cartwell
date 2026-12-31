import 'address.dart';

abstract interface class AddressRepository {
  /// The default address comes first.
  Future<List<Address>> all(String ownerId);

  /// Inserts or updates, and returns the id. The first address an owner saves
  /// becomes their default.
  Future<int> save(String ownerId, Address address);

  /// Deletes an address and promotes another one if it was the default.
  Future<void> delete(String ownerId, int id);
}
