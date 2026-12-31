import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/layout.dart';
import '../../domain/promo_code.dart';
import '../cart_controller.dart';

class PromoField extends ConsumerStatefulWidget {
  const PromoField({super.key});

  @override
  ConsumerState<PromoField> createState() => _PromoFieldState();
}

class _PromoFieldState extends ConsumerState<PromoField> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply(String code) {
    try {
      ref.read(promoProvider.notifier).apply(code);
      _code.clear();
      FocusScope.of(context).unfocus();
      setState(() => _error = null);
    } on PromoException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final promo = ref.watch(promoProvider);
    if (promo != null) {
      final subtotal = ref.watch(cartProvider).value?.subtotalSen ?? 0;
      return Panel(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.sell_outlined, color: context.brand.success),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(promo.code, style: context.text.titleSmall),
                  Text(
                    promo.appliesTo(subtotal)
                        ? promo.description
                        : 'Your cart is now below the minimum for this code',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove promo code',
              onPressed: ref.read(promoProvider.notifier).clear,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          onSubmitted: _apply,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: 'Promo code',
            errorText: _error,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                onPressed: () => _apply(_code.text),
                child: const Text('Apply'),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final promo in PromoCodes.all)
              ActionChip(
                label: Text(promo.code),
                tooltip: promo.description,
                onPressed: () => _apply(promo.code),
              ),
          ],
        ),
      ],
    );
  }
}
