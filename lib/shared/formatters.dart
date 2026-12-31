import 'package:intl/intl.dart';

String formatRupiah(
  int amount, {
  bool withPrefix = true,
  bool signed = false,
  String? direction,
}) {
  final absValue = amount.abs();
  final formatted = _formatGroupedNumber(absValue);
  final prefix = withPrefix ? 'Rp ' : '';
  if (signed && direction != null) {
    final sign = direction == 'in' ? '+' : '-';
    return '$sign$prefix$formatted';
  }
  if (amount < 0) return '-$prefix$formatted';
  return '$prefix$formatted';
}

String _formatGroupedNumber(int value) {
  try {
    return NumberFormat.decimalPattern('id_ID').format(value);
  } catch (_) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buf.write('.');
      buf.write(raw[i]);
    }
    return buf.toString();
  }
}

String formatMonthYear(DateTime dt) {
  try {
    return DateFormat('MMMM yyyy', 'id_ID').format(dt);
  } catch (_) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }
}

String formatShortDate(DateTime dt) {
  try {
    return DateFormat('dd MMM yyyy', 'id_ID').format(dt);
  } catch (_) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}

String formatDayTime(DateTime dt) {
  try {
    return DateFormat('dd MMM, HH.mm', 'id_ID').format(dt);
  } catch (_) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}, $hh.$mm';
  }
}
