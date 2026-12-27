const List<String> _monthsFull = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

const List<String> _monthsShort = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

const List<String> _weekdaysFull = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

const List<String> _weekdaysShort = [
  'Seg',
  'Ter',
  'Qua',
  'Qui',
  'Sex',
  'Sáb',
  'Dom',
];

const List<String> _weekdaysInitial = [
  'S',
  'T',
  'Q',
  'Q',
  'S',
  'S',
  'D',
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String toDateKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime? fromDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatLongDatePt(DateTime d) {
  final wd = _weekdaysFull[d.weekday - 1];
  final month = _monthsFull[d.month - 1];
  return '$wd, ${d.day} de $month';
}

String formatShortDatePt(DateTime d) {
  final month = _monthsShort[d.month - 1];
  return '${d.day} $month';
}

String formatNumericDatePt(DateTime d) {
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

String formatMonthYearPt(DateTime d) {
  final m = _monthsFull[d.month - 1];
  return '${m[0].toUpperCase()}${m.substring(1)} ${d.year}';
}

String weekdayShortPt(int weekday) => _weekdaysShort[(weekday - 1).clamp(0, 6)];

String weekdayInitialPt(int weekday) =>
    _weekdaysInitial[(weekday - 1).clamp(0, 6)];

String formatDayRelative(DateTime day, DateTime today) {
  final d = dateOnly(day);
  final t = dateOnly(today);
  final diff = d.difference(t).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == -1) return 'Ontem';
  if (diff == 1) return 'Amanhã';
  return formatShortDatePt(d);
}

String formatNumberPt(double val) {
  if (val == val.roundToDouble()) return val.round().toString();
  return val.toStringAsFixed(1).replaceAll('.', ',');
}

String greetingForHour(int hour, String userName) {
  final String base;
  if (hour >= 5 && hour < 12) {
    base = 'Bom dia';
  } else if (hour >= 12 && hour < 18) {
    base = 'Boa tarde';
  } else {
    base = 'Boa noite';
  }
  final clean = userName.trim();
  if (clean.isEmpty) return base;
  return '$base, $clean';
}

String formatActiveWeekdaysSummary(List<int> days) {
  final sorted = days.toSet().toList()..sort();
  if (sorted.length == 7) return 'Todos os dias';
  if (sorted.length == 5 &&
      sorted[0] == 1 &&
      sorted[1] == 2 &&
      sorted[2] == 3 &&
      sorted[3] == 4 &&
      sorted[4] == 5) {
    return 'Dias úteis';
  }
  if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) {
    return 'Fins de semana';
  }
  return sorted.map(weekdayShortPt).join(', ');
}
