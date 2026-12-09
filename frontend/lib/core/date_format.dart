import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// A date and time people can read, e.g. "Sat, Dec 12, 2026 6:49 PM", in the
/// app's language (English month/day names when intl has none for it).
String formatDateTime(BuildContext context, DateTime when) {
  final local = when.toLocal();
  try {
    return DateFormat.yMMMEd(Localizations.localeOf(context).toString()).add_jm().format(local);
  } catch (_) {
    return DateFormat.yMMMEd('en').add_jm().format(local);
  }
}
