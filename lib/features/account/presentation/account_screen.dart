import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../addresses/presentation/address_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../orders/presentation/order_providers.dart';
import '../../wishlist/presentation/wishlist_controller.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final sure = await confirm(
      context,
      title: 'Reset the demo?',
      body:
          'This deletes every account, order, address, review and cart on this '
          'device and restores the original products.',
      action: 'Reset',
      cancel: 'Cancel',
    );
    if (!sure || !context.mounted) return;
    final done = await guarded(context, () async {
      await ref.read(resetDemoDataProvider)();
      await ref.read(sessionProvider.notifier).signOut();
      ref.read(catalogRevisionProvider.notifier).bump();
      ref
        ..invalidate(wishlistProvider)
        ..invalidate(addressesProvider)
        ..invalidate(ordersProvider)
        ..invalidate(recentSearchesProvider);
    });
    if (done && context.mounted) showMessage(context, 'The demo is reset');
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: user.name),
    );
    if (name == null || !context.mounted) return;
    await guarded(
      context,
      () => ref.read(sessionProvider.notifier).rename(name),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 32),
        children: [
          ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user == null)
                  const _GuestPanel()
                else
                  _UserPanel(
                    user: user,
                    onEdit: () => _rename(context, ref, user),
                  ),
                const SizedBox(height: 16),
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: const Text('Orders'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/orders'),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: const Text('Addresses'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/addresses'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const SectionTitle('Appearance'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {ref.watch(themeModeProvider)},
                    onSelectionChanged: (modes) => guarded(
                      context,
                      () => ref
                          .read(themeModeProvider.notifier)
                          .select(modes.first),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const SectionTitle('About this demo'),
                const SizedBox(height: 12),
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      const ListTile(
                        leading: Icon(Icons.credit_card_outlined),
                        title: Text('Payments are simulated'),
                        subtitle: Text(
                          'No money moves and no card details are saved.',
                        ),
                      ),
                      const ListTile(
                        leading: Icon(Icons.local_shipping_outlined),
                        title: Text('Deliveries are simulated'),
                        subtitle: Text(
                          'Tracking runs on a timer and finishes in minutes.',
                        ),
                      ),
                      const ListTile(
                        leading: Icon(Icons.phone_android_outlined),
                        title: Text('Everything stays on this device'),
                        subtitle: Text(
                          'Accounts, orders and reviews are never uploaded.',
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.restart_alt_rounded),
                        title: const Text('Reset demo data'),
                        onTap: () => _reset(context, ref),
                      ),
                    ],
                  ),
                ),
                if (user != null) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => guarded(
                        context,
                        ref.read(sessionProvider.notifier).signOut,
                      ),
                      child: const Text('Sign out'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestPanel extends StatelessWidget {
  const _GuestPanel();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: context.brand.panel,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'You are shopping as a guest',
          style: context.text.titleLarge?.copyWith(
            color: context.brand.onPanel,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sign in to keep your cart, wishlist and orders in one account.',
          style: context.text.bodyMedium?.copyWith(
            color: context.brand.onPanel.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.brand.accent,
            foregroundColor: context.brand.onAccent,
          ),
          onPressed: () => context.push('/sign-in'),
          child: const Text('Sign in or register'),
        ),
      ],
    ),
  );
}

class _UserPanel extends StatelessWidget {
  const _UserPanel({required this.user, required this.onEdit});

  final AppUser user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
    child: Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: context.brand.accent,
          foregroundColor: context.brand.onAccent,
          child: Text(
            user.initials,
            style: context.text.titleMedium?.copyWith(
              color: context.brand.onAccent,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: context.text.titleMedium),
              Text(user.email, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Edit name',
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    ),
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit name'),
    content: Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: TextFormField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Name'),
        validator: (value) => Validators.required(value, 'your name'),
        onFieldSubmitted: (_) => _save(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
