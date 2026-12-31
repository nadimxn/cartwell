import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../error/app_exception.dart';
import '../theme/app_theme.dart';

/// Shows a short message, replacing any message already on screen.
void showMessage(
  BuildContext context,
  String text, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        persist: false,
        // Leave enough time to reach the action.
        duration: Duration(seconds: actionLabel == null ? 4 : 7),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction!),
      ),
    );
}

/// Runs an action from the interface and shows its error, if any.
/// Returns true when it succeeded.
Future<bool> guarded(
  BuildContext context,
  Future<void> Function() action,
) async {
  // An older message no longer applies once the shopper acts again.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  try {
    await action();
    return true;
  } catch (error, stack) {
    debugPrint('$error\n$stack');
    if (context.mounted) showMessage(context, describeError(error));
    return false;
  }
}

/// Renders the loading, error and data states of a provider the same way
/// everywhere. Data stays visible while it refreshes.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    required this.onRetry,
    this.loading = const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: CircularProgressIndicator()),
    ),
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final Widget loading;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(hasValue: true, :final T value) => builder(value),
    AsyncValue(:final error?) => MessageView(
      icon: Icons.error_outline,
      title: 'This did not load',
      body: describeError(error),
      actionLabel: 'Try again',
      onAction: onRetry,
    ),
    _ => loading,
  };
}

/// A centred message for empty and failed states.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.title,
    required this.body,
    this.icon,
    this.picture,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData? icon;
  final Widget? picture;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (picture != null)
              SizedBox.square(dimension: 148, child: picture),
            if (icon != null)
              Icon(icon, size: 44, color: context.colors.onSurfaceVariant),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.text.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Asks before doing something that cannot be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  String cancel = 'Keep it',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
