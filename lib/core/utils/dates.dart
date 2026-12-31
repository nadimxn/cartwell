import 'package:intl/intl.dart';

// These use intl's built-in English data, which needs no initialisation.

String formatDate(DateTime date) => DateFormat('d MMM y').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('d MMM y, h:mm a').format(date);

String formatRelative(DateTime date, DateTime now) {
  final days = now.difference(date).inDays;
  return switch (days) {
    < 1 => 'Today',
    1 => 'Yesterday',
    < 14 => '$days days ago',
    < 60 => '${days ~/ 7} weeks ago',
    _ => '${days ~/ 30} months ago',
  };
}
