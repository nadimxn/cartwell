import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../domain/address.dart';
import 'address_controller.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Address address,
  ) async {
    final sure = await confirm(
      context,
      title: 'Delete "${address.label}"?',
      body: 'Past orders keep their own copy of this address.',
      action: 'Delete',
    );
    if (!sure || !context.mounted) return;
    await guarded(
      context,
      () => ref.read(addressesProvider.notifier).delete(address.id!),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Addresses')),
    body: AsyncView(
      value: ref.watch(addressesProvider),
      onRetry: () => ref.invalidate(addressesProvider),
      builder: (addresses) => addresses.isEmpty
          ? const MessageView(
              icon: Icons.location_on_outlined,
              title: 'No addresses yet',
              body: 'Save one now and checkout takes a few taps.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(pagePadding),
              itemCount: addresses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final address = addresses[i];
                return ReadableWidth(
                  child: Panel(
                    padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                address.isDefault
                                    ? '${address.label} (default)'
                                    : address.label,
                                style: context.text.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text('${address.recipient}, ${address.phone}'),
                              Text(address.singleLine),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit ${address.label}',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              context.push('/addresses/edit', extra: address),
                        ),
                        IconButton(
                          tooltip: 'Delete ${address.label}',
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => _delete(context, ref, address),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    ),
    bottomNavigationBar: BottomActionBar(
      child: BusyButton(
        label: 'Add address',
        onPressed: () => context.push('/addresses/edit'),
      ),
    ),
  );
}
