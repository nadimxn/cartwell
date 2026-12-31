import '../../../core/utils/money.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../catalog/domain/product_query.dart';
import '../../orders/domain/order_repository.dart';
import '../domain/product_matcher.dart';
import '../domain/request_parser.dart';
import '../domain/shopper_request.dart';
import '../domain/shopping_assistant.dart';

/// Understands requests with rules and ranking instead of a language model, so
/// it is free, private and works offline. It only knows the catalogue and the
/// shopper's own orders.
class OnDeviceAssistant implements ShoppingAssistant {
  const OnDeviceAssistant({
    required this.catalog,
    required this.orders,
    required this.now,
  });

  static const maxMatches = 5;

  static const examples = [
    'A blue mug under RM 50',
    'Gift ideas under RM 100',
    'Something for rainy commutes',
    'Headphones on sale',
  ];

  static const _cheaper = 'Something cheaper';
  static const _onSale = 'Only on sale';
  static const _bestRated = 'Best rated first';

  final CatalogRepository catalog;
  final OrderRepository orders;
  final DateTime Function() now;

  @override
  Future<AssistantReply> reply(
    String message, {
    required String ownerId,
    AssistantReply? previous,
  }) async {
    final parsed = RequestParser.parse(message);
    if (parsed.asksAboutOrder) return _latestOrder(ownerId, previous);

    final matcher = ProductMatcher(await catalog.search(const ProductQuery()));
    final keywords = <String>[];
    final unknown = <String>[];
    for (final word in parsed.request.keywords) {
      final known = matcher.recognise(word);
      if (known == null) {
        unknown.add(word);
      } else if (!keywords.contains(known)) {
        keywords.add(known);
      }
    }

    if (keywords.isEmpty && unknown.isNotEmpty) {
      return AssistantReply(
        text:
            'I found nothing for ${_quoted(unknown)}. The shop sells kitchen, '
            'lighting, living, desk, audio and carry items.',
        suggestions: examples.take(2).toList(),
      );
    }

    var request = parsed.request.copyWith(keywords: keywords);
    // Without a new subject, the message refines the one before it.
    if (keywords.isEmpty && previous != null) {
      request = previous.request.refinedBy(request);
    }
    if (parsed.wantsCheaper) {
      final shown = [
        for (final match in previous?.matches ?? const <ProductMatch>[])
          match.product.priceSen,
      ];
      request = keywords.isEmpty && shown.isNotEmpty
          ? request.copyWith(maxSen: () => shown.first - 1)
          : request.copyWith(order: RequestOrder.cheapest);
    }
    if (request.isEmpty ||
        (keywords.isEmpty && parsed.request.isEmpty && !parsed.wantsCheaper)) {
      return AssistantReply(
        text:
            'Tell me what it is for, a colour or a budget, and I will look '
            'through the shop.',
        request: previous?.request ?? const ShopperRequest(),
        suggestions: examples,
      );
    }
    return _products(matcher, request, unknown);
  }

  AssistantReply _products(
    ProductMatcher matcher,
    ShopperRequest request,
    List<String> unknown,
  ) {
    final leftOut = unknown.isEmpty
        ? ''
        : ' I did not recognise ${_quoted(unknown)}, so I left it out.';
    final found = matcher.match(request);
    if (found.isNotEmpty) {
      final count = found.length == 1 ? '1 match' : '${found.length} matches';
      final more = found.length > maxMatches
          ? ' Here are the first $maxMatches.'
          : '';
      return AssistantReply(
        text: '$count: ${describe(request)}.$more$leftOut',
        matches: found.take(maxMatches).toList(),
        request: request,
        suggestions: _suggestions(request, found),
      );
    }

    // Give up one wish at a time, and say which one.
    for (final (wish, relaxed) in [
      if (request.colour != null)
        ('in that colour', request.copyWith(colour: () => null)),
      if (request.onSale) ('on sale', request.copyWith(onSale: false)),
      if (request.minSen != null || request.maxSen != null)
        (
          'at that price',
          request.copyWith(minSen: () => null, maxSen: () => null),
        ),
      if (request.minRating > 0)
        ('with that rating', request.copyWith(minRating: 0)),
    ]) {
      final close = relaxed.isEmpty
          ? const <ProductMatch>[]
          : matcher.match(relaxed);
      if (close.isEmpty) continue;
      return AssistantReply(
        text:
            'Nothing fits: ${describe(request)}. These come close, but not '
            '$wish.$leftOut',
        matches: close.take(maxMatches).toList(),
        request: relaxed,
        suggestions: _suggestions(relaxed, close),
      );
    }
    return AssistantReply(
      text: 'Nothing fits: ${describe(request)}.$leftOut',
      suggestions: examples.take(2).toList(),
    );
  }

  /// Offers only follow-ups that lead somewhere new.
  static List<String> _suggestions(
    ShopperRequest request,
    List<ProductMatch> found,
  ) {
    final firstPrice = found.first.product.priceSen;
    final onSale = found.where((m) => m.product.onSale).length;
    return [
      if (found.any(
        (m) => m.product.inStock && m.product.priceSen < firstPrice,
      ))
        _cheaper,
      if (onSale > 0 && onSale < found.length) _onSale,
      if (found.length > 2 && request.order != RequestOrder.topRated)
        _bestRated,
    ];
  }

  Future<AssistantReply> _latestOrder(
    String ownerId,
    AssistantReply? previous,
  ) async {
    final request = previous?.request ?? const ShopperRequest();
    final all = await orders.all(ownerId);
    if (all.isEmpty) {
      return AssistantReply(
        text: 'You have no orders yet.',
        request: request,
        suggestions: examples.take(2).toList(),
      );
    }
    final order = all.first;
    final status = order.statusAt(now());
    return AssistantReply(
      text:
          'Your latest order is ${order.id}. ${status.label}: '
          '${status.detail[0].toLowerCase()}${status.detail.substring(1)}.',
      request: request,
      orderId: order.id,
    );
  }

  /// A short summary, so the shopper can see what was understood.
  static String describe(ShopperRequest request) => [
    if (request.keywords.isNotEmpty) _quoted([request.keywords.join(' ')]),
    if (request.excluded.isNotEmpty) 'not ${request.excluded.join(' or ')}',
    if (request.colour case final colour?) 'in $colour',
    ...switch ((request.minSen, request.maxSen)) {
      (final min?, final max?) => [
        'from ${formatMoney(min)} to ${formatMoney(max)}',
      ],
      (final min?, null) => ['from ${formatMoney(min)}'],
      (null, final max?) => ['up to ${formatMoney(max)}'],
      _ => const <String>[],
    },
    if (request.minRating > 0) 'rated ${request.minRating} and up',
    if (request.onSale) 'on sale',
    ...switch (request.order) {
      RequestOrder.closest => const <String>[],
      RequestOrder.cheapest => const ['cheapest first'],
      RequestOrder.dearest => const ['most expensive first'],
      RequestOrder.topRated => const ['best rated first'],
      RequestOrder.newest => const ['newest first'],
    },
  ].join(', ');

  static String _quoted(List<String> words) =>
      words.map((word) => '“$word”').join(' or ');
}
