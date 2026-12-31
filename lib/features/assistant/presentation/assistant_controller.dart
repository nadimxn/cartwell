import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/error/app_exception.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/shopping_assistant.dart';

sealed class ChatEntry {
  const ChatEntry();
}

class ShopperMessage extends ChatEntry {
  const ShopperMessage(this.text);

  final String text;
}

class AssistantMessage extends ChatEntry {
  const AssistantMessage(this.reply);

  final AssistantReply reply;
}

class FailedReply extends ChatEntry {
  const FailedReply({required this.error, required this.message});

  final String error;

  /// The message to send again.
  final String message;
}

typedef Chat = ({List<ChatEntry> entries, bool busy});

/// The conversation. It lives in memory only, and starts over when another
/// person signs in.
final chatProvider = NotifierProvider<ChatController, Chat>(ChatController.new);

class ChatController extends Notifier<Chat> {
  static const Chat _empty = (entries: [], busy: false);

  /// Changes whenever the chat is cleared, so late answers can be dropped.
  Object _conversation = Object();

  @override
  Chat build() {
    ref.watch(ownerIdProvider);
    _conversation = Object();
    return _empty;
  }

  void clear() {
    _conversation = Object();
    state = _empty;
  }

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.busy) return;
    await _answer(message, [...state.entries, ShopperMessage(message)]);
  }

  /// Tries the last message again after a failure.
  Future<void> retry() async {
    final entries = state.entries;
    if (state.busy || entries.isEmpty) return;
    if (entries.last case FailedReply(:final message)) {
      await _answer(message, entries.sublist(0, entries.length - 1));
    }
  }

  Future<void> _answer(String message, List<ChatEntry> entries) async {
    final conversation = _conversation;
    final previous = entries.whereType<AssistantMessage>().lastOrNull?.reply;
    state = (entries: entries, busy: true);
    ChatEntry answer;
    try {
      answer = AssistantMessage(
        await ref
            .read(shoppingAssistantProvider)
            .reply(
              message,
              ownerId: ref.read(ownerIdProvider),
              previous: previous,
            ),
      );
    } catch (error, stack) {
      debugPrint('$error\n$stack');
      answer = FailedReply(error: describeError(error), message: message);
    }
    if (!ref.mounted || !identical(conversation, _conversation)) return;
    state = (entries: [...entries, answer], busy: false);
  }
}
