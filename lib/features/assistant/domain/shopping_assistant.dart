import 'product_matcher.dart';
import 'shopper_request.dart';

/// Answers a shopper's message. The app ships with an implementation that runs
/// on the device. A hosted language model can take its place.
abstract interface class ShoppingAssistant {
  /// [previous] is the last answer, so that "in blue" can refine it.
  Future<AssistantReply> reply(
    String message, {
    required String ownerId,
    AssistantReply? previous,
  });
}

class AssistantReply {
  const AssistantReply({
    required this.text,
    this.matches = const [],
    this.request = const ShopperRequest(),
    this.suggestions = const [],
    this.orderId,
  });

  final String text;
  final List<ProductMatch> matches;

  /// What this answer is based on. A follow-up message builds on it.
  final ShopperRequest request;

  /// Messages the shopper can send with one tap.
  final List<String> suggestions;

  /// The order to open, when the shopper asked about one.
  final String? orderId;
}
