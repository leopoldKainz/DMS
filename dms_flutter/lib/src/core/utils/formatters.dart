import 'dart:math' as math;

import 'package:intl/intl.dart';

/// Formats byte sizes and timestamps in `de_AT` style, matching `DMS.Web/src/lib/format.ts`.
class Formatters {
  Formatters._();

  static const List<String> _units = ['B', 'KB', 'MB', 'GB', 'TB'];

  static String formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    final index = math.min(
      (math.log(bytes) / math.log(1024)).floor(),
      _units.length - 1,
    );
    final value = bytes / math.pow(1024, index);
    return '${value.toStringAsFixed(index == 0 ? 0 : 1)} ${_units[index]}';
  }

  static String formatDateShort(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateFormat('dd.MM.yyyy, HH:mm').format(local);
  }

  static String formatDateLong(DateTime dateTime) {
    final local = dateTime.toLocal();
    try {
      return DateFormat('d. MMMM yyyy, HH:mm', 'de_AT').format(local);
    } catch (_) {
      return DateFormat('dd.MM.yyyy, HH:mm').format(local);
    }
  }
}
