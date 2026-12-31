import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../cart/presentation/cart_controller.dart';
import '../../catalog/presentation/widgets/product_art.dart';
import '../../catalog/presentation/widgets/product_info.dart';
import '../data/on_device_assistant.dart';
import '../domain/product_matcher.dart';
import '../domain/shopping_assistant.dart';
import 'assistant_controller.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _field = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || ref.read(chatProvider).busy) return;
    _field.clear();
    // The list is reversed, so its start is the newest message.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await ref.read(chatProvider.notifier).send(text);
  }

  @override
  Widget build(BuildContext context) {
    final (:entries, :busy) = ref.watch(chatProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ask Cartwell'),
        actions: [
          if (entries.isNotEmpty)
            TextButton(
              onPressed: ref.read(chatProvider.notifier).clear,
              child: const Text('Start over'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: entries.isEmpty
          ? _Welcome(onExample: _send)
          : ReadableWidth(
              child: ListView.builder(
                controller: _scroll,
                reverse: true,
                // A short chat starts at the top, clear of the snack bar.
                shrinkWrap: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  pagePadding,
                  8,
                  pagePadding,
                  16,
                ),
                itemCount: entries.length,
                itemBuilder: (context, i) {
                  final latest = i == 0;
                  return switch (entries[entries.length - 1 - i]) {
                    ShopperMessage(:final text) => _ShopperBubble(text),
                    AssistantMessage(:final reply) => _Reply(
                      reply,
                      latest: latest,
                      onSuggestion: _send,
                    ),
                    FailedReply(:final error) => _Failure(
                      error,
                      onRetry: latest
                          ? ref.read(chatProvider.notifier).retry
                          : null,
                    ),
                  };
                },
              ),
            ),
      bottomNavigationBar: Padding(
        // Keeps the message field above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BottomActionBar(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: _field,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 200,
                  textInputAction: TextInputAction.send,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: _send,
                  decoration: const InputDecoration(
                    hintText: 'What do you need?',
                    counterText: '',
                  ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Send',
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                  ),
                ),
                onPressed: busy ? null : () => _send(_field.text),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onExample});

  final ValueChanged<String> onExample;

  @override
  Widget build(BuildContext context) => ReadableWidth(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(pagePadding, 24, pagePadding, 24),
      children: [
        Text(
          'Describe it in your own words',
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 10),
        Text(
          'Mention what it is for, a colour or a budget. You can also ask '
          'where your order is. Your messages stay on this device.',
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        for (final example in OnDeviceAssistant.examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(example),
                trailing: const Icon(Icons.north_west_rounded, size: 20),
                onTap: () => onExample(example),
              ),
            ),
          ),
      ],
    ),
  );
}

class _ShopperBubble extends StatelessWidget {
  const _ShopperBubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.only(top: 20, left: 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: context.brand.panel,
        borderRadius: BorderRadius.circular(AppTheme.tileRadius)
            .copyWith(bottomRight: const Radius.circular(6)),
      ),
      child: Text(
        text,
        style: context.text.bodyLarge?.copyWith(color: context.brand.onPanel),
      ),
    ),
  );
}

class _Reply extends StatelessWidget {
  const _Reply(this.reply, {required this.latest, required this.onSuggestion});

  final AssistantReply reply;
  final bool latest;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: latest,
          child: Text(reply.text, style: context.text.bodyLarge),
        ),
        if (reply.matches.isNotEmpty) ...[
          const SizedBox(height: 12),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (i, match) in reply.matches.indexed) ...[
                  if (i > 0) const Divider(indent: 88),
                  _MatchTile(match),
                ],
              ],
            ),
          ),
        ],
        if (reply.orderId case final id?) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.push('/orders/$id'),
            child: const Text('Open the order'),
          ),
        ],
        // Older suggestions would refine the newest answer, not their own.
        if (latest && reply.suggestions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final suggestion in reply.suggestions)
                ActionChip(
                  label: Text(suggestion),
                  onPressed: () => onSuggestion(suggestion),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _MatchTile extends ConsumerWidget {
  const _MatchTile(this.match);

  final ProductMatch match;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final ProductMatch(:product, :variant) = match;
    final added = await guarded(
      context,
      () => ref.read(cartProvider.notifier).add(product, variant, 1),
    );
    if (added && context.mounted) {
      showMessage(
        context,
        'Added ${product.name} in ${variant.name}',
        actionLabel: 'View cart',
        onAction: () => router.go('/cart'),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ProductMatch(:product, :variant) = match;
    return InkWell(
      onTap: () => context.push(
        Uri(
          path: '/product/${product.id}',
          queryParameters: {'colour': variant.name},
        ).toString(),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            ProductThumb(art: product.art, argb: variant.argb, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: context.text.titleSmall),
                  Text(
                    product.inStock ? variant.name : 'Sold out',
                    style: context.text.bodySmall?.copyWith(
                      color: product.inStock
                          ? context.colors.onSurfaceVariant
                          : context.brand.sale,
                    ),
                  ),
                  const SizedBox(height: 2),
                  PriceText(product),
                ],
              ),
            ),
            if (product.inStock)
              IconButton(
                tooltip: 'Add ${product.name} to cart',
                icon: const Icon(Icons.add_shopping_cart_rounded),
                onPressed: () => _add(context, ref),
              ),
          ],
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure(this.error, {required this.onRetry});

  final String error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          error,
          style: context.text.bodyLarge?.copyWith(color: context.colors.error),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}
