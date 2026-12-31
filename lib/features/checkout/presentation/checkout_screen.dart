import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../addresses/domain/address.dart';
import '../../addresses/presentation/address_controller.dart';
import '../../cart/domain/cart.dart';
import '../../cart/domain/order_totals.dart';
import '../../cart/presentation/cart_controller.dart';
import '../../cart/presentation/widgets/totals_summary.dart';
import '../../orders/domain/delivery_method.dart';
import '../../orders/domain/order.dart';
import '../domain/payment.dart';
import 'checkout_controller.dart';
import 'widgets/card_form.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _cardForm = GlobalKey<CardFormState>();

  Future<void> _addAddress() async {
    final id = await context.push<int>('/addresses/edit');
    if (id != null) ref.read(checkoutProvider.notifier).selectAddress(id);
  }

  Future<void> _pay(Address? address) async {
    FocusScope.of(context).unfocus();
    if (address == null) {
      showMessage(context, 'Add a delivery address first');
      return;
    }
    CardDetails? card;
    if (ref.read(checkoutProvider).method == PaymentMethod.card) {
      card = _cardForm.currentState!.read();
      if (card == null) {
        showMessage(context, 'Check the card details');
        // The fields may be below the fold, so bring their errors into view.
        await Scrollable.ensureVisible(
          _cardForm.currentContext!,
          duration: const Duration(milliseconds: 300),
        );
        return;
      }
    }
    Order? order;
    await guarded(context, () async {
      order = await ref
          .read(checkoutProvider.notifier)
          .submit(address: address, card: card);
    });
    if (order != null && mounted) {
      context.pushReplacement('/orders/${order!.id}/confirmed');
    }
  }

  /// What this order would pay for a method, including any free delivery.
  String _feeLabel(int subtotalSen, DeliveryMethod method) {
    final fee = OrderTotals.of(
      subtotalSen: subtotalSen,
      delivery: method,
      promo: ref.watch(promoProvider),
    ).shippingSen;
    return fee == 0 ? 'Free' : formatMoney(fee);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutProvider);
    final cart = ref.watch(cartProvider);
    final addresses = ref.watch(addressesProvider);
    final totals = ref.watch(checkoutTotalsProvider);
    final address = state.addressFrom(addresses.value ?? const []);
    final controller = ref.read(checkoutProvider.notifier);

    return PopScope(
      // Leaving during a payment would hide its result.
      canPop: !state.submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: AsyncView(
          value: cart,
          onRetry: () => ref.invalidate(cartProvider),
          // The cart empties a moment before the confirmation opens, so keep
          // the form in place while submitting.
          builder: (cart) => cart.isEmpty && !state.submitting
              ? MessageView(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Nothing to check out',
                  body: 'Your cart is empty.',
                  actionLabel: 'Browse products',
                  onAction: () => context.go('/browse'),
                )
              : AbsorbPointer(
                  absorbing: state.submitting,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      pagePadding,
                      4,
                      pagePadding,
                      24,
                    ),
                    child: ReadableWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Heading('Deliver to'),
                          AsyncView(
                            value: addresses,
                            onRetry: () => ref.invalidate(addressesProvider),
                            builder: (list) => _AddressPicker(
                              addresses: list,
                              selected: address,
                              onSelected: controller.selectAddress,
                              onAdd: _addAddress,
                            ),
                          ),
                          const _Heading('Delivery speed'),
                          Panel(
                            padding: EdgeInsets.zero,
                            child: RadioGroup<DeliveryMethod>(
                              groupValue: state.delivery,
                              onChanged: (value) =>
                                  controller.selectDelivery(value!),
                              child: Column(
                                children: [
                                  for (final method in DeliveryMethod.values)
                                    RadioListTile(
                                      value: method,
                                      title: Text(method.label),
                                      subtitle: Text(method.estimate),
                                      secondary: Text(
                                        _feeLabel(cart.subtotalSen, method),
                                        style: context.text.titleSmall,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const _Heading('Payment'),
                          Panel(
                            padding: EdgeInsets.zero,
                            child: RadioGroup<PaymentMethod>(
                              groupValue: state.method,
                              onChanged: (value) =>
                                  controller.selectMethod(value!),
                              child: Column(
                                children: [
                                  for (final method in PaymentMethod.values)
                                    RadioListTile(
                                      value: method,
                                      title: Text(method.label),
                                      subtitle: Text(method.detail),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (state.method == PaymentMethod.card) ...[
                            const SizedBox(height: 12),
                            CardForm(
                              key: _cardForm,
                              now: ref.watch(clockProvider),
                            ),
                          ],
                          const _Heading('Summary'),
                          Panel(
                            child: Column(
                              children: [
                                for (final line in cart.lines)
                                  _SummaryLine(line),
                                const Divider(height: 24),
                                TotalsSummary(
                                  totals,
                                  promoCode: ref.watch(promoProvider)?.code,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
        bottomNavigationBar: (cart.value?.isEmpty ?? true) && !state.submitting
            ? null
            : BottomActionBar(
                child: BusyButton(
                  label: state.method == PaymentMethod.card
                      ? 'Pay  ${formatMoney(totals.totalSen)}'
                      : 'Place order  ${formatMoney(totals.totalSen)}',
                  busy: state.submitting,
                  onPressed: () => _pay(address),
                ),
              ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: SectionTitle(text),
  );
}

class _AddressPicker extends StatelessWidget {
  const _AddressPicker({
    required this.addresses,
    required this.selected,
    required this.onSelected,
    required this.onAdd,
  });

  final List<Address> addresses;
  final Address? selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        RadioGroup<int>(
          groupValue: selected?.id,
          onChanged: (id) => onSelected(id!),
          child: Column(
            children: [
              for (final address in addresses)
                RadioListTile(
                  value: address.id!,
                  title: Text('${address.label}, ${address.recipient}'),
                  subtitle: Text(address.singleLine),
                ),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.add_location_alt_outlined),
          title: Text(
            addresses.isEmpty
                ? 'Add a delivery address'
                : 'Add another address',
          ),
          onTap: onAdd,
        ),
      ],
    ),
  );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.line);

  final CartLine line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            '${line.quantity} × ${line.product.name}, ${line.variant.name}',
          ),
        ),
        const SizedBox(width: 12),
        Text(formatMoney(line.totalSen)),
      ],
    ),
  );
}
