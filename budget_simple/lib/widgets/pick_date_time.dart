import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String formatDateTime(DateTime date) =>
    '${DateFormat('MMM d, yyyy').format(date)} · ${DateFormat('h:mma').format(date)}';

/// Date first, then time. Null if either step is cancelled.
Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final first = DateTime(1900);
  final last = DateTime(2100, 12, 31);
  final date = await showDatePicker(
    context: context,
    initialDate: initial.isBefore(first)
        ? first
        : initial.isAfter(last)
            ? last
            : initial,
    firstDate: first,
    lastDate: last,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
      context: context, initialTime: TimeOfDay.fromDateTime(initial));
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
