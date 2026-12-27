import 'dart:convert';

enum GoalType {
  check, // Sim/Não diário
  dailyTarget, // Quantidade por dia (ex: 2000 ml, 30 páginas)
  cumulative, // Meta acumulativa total (ex: R$ 1500, 100 km)
}

extension GoalTypeX on GoalType {
  String get label {
    switch (this) {
      case GoalType.check:
        return 'Check diário';
      case GoalType.dailyTarget:
        return 'Quantidade diária';
      case GoalType.cumulative:
        return 'Meta total';
    }
  }

  String get shortLabel {
    switch (this) {
      case GoalType.check:
        return 'Sim/Não';
      case GoalType.dailyTarget:
        return 'Por dia';
      case GoalType.cumulative:
        return 'Acumulativa';
    }
  }

  String get description {
    switch (this) {
      case GoalType.check:
        return 'Marque como feito ou não feito a cada dia.';
      case GoalType.dailyTarget:
        return 'Defina uma meta diária com unidade (ex.: 30 min, 2 L).';
      case GoalType.cumulative:
        return 'Some seu progresso até atingir um objetivo final.';
    }
  }

  String get key => name;

  static GoalType fromKey(String? key) {
    return GoalType.values.firstWhere(
      (e) => e.name == key,
      orElse: () => GoalType.check,
    );
  }
}

enum GoalPriority { low, medium, high }

extension GoalPriorityX on GoalPriority {
  String get label {
    switch (this) {
      case GoalPriority.low:
        return 'Baixa';
      case GoalPriority.medium:
        return 'Média';
      case GoalPriority.high:
        return 'Alta';
    }
  }

  String get key => name;

  static GoalPriority fromKey(String? key) {
    return GoalPriority.values.firstWhere(
      (e) => e.name == key,
      orElse: () => GoalPriority.medium,
    );
  }
}

class GoalChecklistItem {
  const GoalChecklistItem({
    required this.id,
    required this.title,
  });

  final String id;
  final String title;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
      };

  factory GoalChecklistItem.fromJson(Map<String, dynamic> json) {
    return GoalChecklistItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
    );
  }
}

class DailyEntry {
  const DailyEntry({
    required this.dateKey,
    this.completed = false,
    this.value = 0,
    this.note = '',
    this.checkedItemIds = const <String>[],
    this.updatedAt,
  });

  final String dateKey; // yyyy-MM-dd
  final bool completed;
  final double value;
  final String note;
  final List<String> checkedItemIds;
  final DateTime? updatedAt;

  DailyEntry copyWith({
    bool? completed,
    double? value,
    String? note,
    List<String>? checkedItemIds,
    DateTime? updatedAt,
  }) {
    return DailyEntry(
      dateKey: dateKey,
      completed: completed ?? this.completed,
      value: value ?? this.value,
      note: note ?? this.note,
      checkedItemIds: checkedItemIds ?? this.checkedItemIds,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get hasAnyActivity =>
      completed || value > 0 || note.trim().isNotEmpty || checkedItemIds.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'completed': completed,
        'value': value,
        'note': note,
        'checkedItemIds': checkedItemIds,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory DailyEntry.fromJson(Map<String, dynamic> json) {
    return DailyEntry(
      dateKey: (json['dateKey'] ?? '').toString(),
      completed: json['completed'] == true,
      value: (json['value'] as num?)?.toDouble() ?? 0,
      note: (json['note'] ?? '').toString(),
      checkedItemIds: (json['checkedItemIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    required this.iconKey,
    required this.colorValue,
    required this.type,
    this.targetValue = 1,
    this.unit = '',
    this.valuePrefix = '',
    this.stepValue = 1,
    required this.startDate,
    required this.durationDays,
    this.activeWeekdays = const <int>[1, 2, 3, 4, 5, 6, 7], // 1=Seg .. 7=Dom
    this.priority = GoalPriority.medium,
    this.reminderTime,
    this.checklist = const <GoalChecklistItem>[],
    this.entries = const <String, DailyEntry>{},
    this.archived = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String iconKey;
  final int colorValue;
  final GoalType type;
  final double targetValue;
  final String unit;
  final String valuePrefix;
  final double stepValue;
  final DateTime startDate; // normalized to midnight local
  final int durationDays;
  final List<int> activeWeekdays;
  final GoalPriority priority;
  final String? reminderTime; // "HH:mm"
  final List<GoalChecklistItem> checklist;
  final Map<String, DailyEntry> entries;
  final bool archived;
  final DateTime createdAt;

  DateTime get startDateOnly =>
      DateTime(startDate.year, startDate.month, startDate.day);

  DateTime get endDateOnly =>
      startDateOnly.add(Duration(days: (durationDays - 1).clamp(0, 36500)));

  Goal copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? iconKey,
    int? colorValue,
    GoalType? type,
    double? targetValue,
    String? unit,
    String? valuePrefix,
    double? stepValue,
    DateTime? startDate,
    int? durationDays,
    List<int>? activeWeekdays,
    GoalPriority? priority,
    String? reminderTime,
    bool clearReminder = false,
    List<GoalChecklistItem>? checklist,
    Map<String, DailyEntry>? entries,
    bool? archived,
    DateTime? createdAt,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      type: type ?? this.type,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      valuePrefix: valuePrefix ?? this.valuePrefix,
      stepValue: stepValue ?? this.stepValue,
      startDate: startDate ?? this.startDate,
      durationDays: durationDays ?? this.durationDays,
      activeWeekdays: activeWeekdays ?? this.activeWeekdays,
      priority: priority ?? this.priority,
      reminderTime: clearReminder ? null : (reminderTime ?? this.reminderTime),
      checklist: checklist ?? this.checklist,
      entries: entries ?? this.entries,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool isWithinDateRange(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(startDateOnly) && !d.isAfter(endDateOnly);
  }

  bool isScheduledOn(DateTime day) {
    return isWithinDateRange(day) && activeWeekdays.contains(day.weekday);
  }

  DailyEntry entryFor(String dateKey) =>
      entries[dateKey] ?? DailyEntry(dateKey: dateKey);

  bool isEntryCompleted(DailyEntry entry) {
    switch (type) {
      case GoalType.check:
        if (entry.completed) return true;
        return false;
      case GoalType.dailyTarget:
        return entry.value >= (targetValue <= 0 ? 1 : targetValue) ||
            entry.completed;
      case GoalType.cumulative:
        return entry.value > 0 || entry.completed;
    }
  }

  double progressRatioOn(String dateKey) {
    final entry = entryFor(dateKey);
    switch (type) {
      case GoalType.check:
        return entry.completed ? 1.0 : 0.0;
      case GoalType.dailyTarget:
        final target = targetValue <= 0 ? 1.0 : targetValue;
        if (entry.completed && entry.value < target) return 1.0;
        return (entry.value / target).clamp(0.0, 1.0);
      case GoalType.cumulative:
        return (entry.value > 0 || entry.completed) ? 1.0 : 0.0;
    }
  }

  double get totalLoggedValue {
    double sum = 0;
    for (final e in entries.values) {
      sum += e.value;
    }
    return sum;
  }

  int get scheduledDaysTotal {
    int count = 0;
    for (int i = 0; i < durationDays; i++) {
      final d = startDateOnly.add(Duration(days: i));
      if (activeWeekdays.contains(d.weekday)) count++;
    }
    return count == 0 ? durationDays : count;
  }

  int scheduledDaysElapsed(DateTime referenceDay) {
    final ref = DateTime(referenceDay.year, referenceDay.month, referenceDay.day);
    if (ref.isBefore(startDateOnly)) return 0;
    final limit = ref.isAfter(endDateOnly) ? endDateOnly : ref;
    int count = 0;
    DateTime cursor = startDateOnly;
    while (!cursor.isAfter(limit)) {
      if (activeWeekdays.contains(cursor.weekday)) count++;
      cursor = cursor.add(const Duration(days: 1));
    }
    return count;
  }

  int get completedScheduledDaysCount {
    int count = 0;
    for (int i = 0; i < durationDays; i++) {
      final d = startDateOnly.add(Duration(days: i));
      if (!activeWeekdays.contains(d.weekday)) continue;
      final key = _dateKeyOf(d);
      final entry = entries[key];
      if (entry != null && isEntryCompleted(entry)) {
        count++;
      }
    }
    return count;
  }

  double get overallProgress {
    if (type == GoalType.cumulative) {
      final target = targetValue <= 0 ? 1.0 : targetValue;
      return (totalLoggedValue / target).clamp(0.0, 1.0);
    }
    final total = scheduledDaysTotal;
    if (total <= 0) return 0;
    return (completedScheduledDaysCount / total).clamp(0.0, 1.0);
  }

  int dayIndexOf(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return d.difference(startDateOnly).inDays + 1;
  }

  int daysRemainingFrom(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    if (t.isAfter(endDateOnly)) return 0;
    if (t.isBefore(startDateOnly)) return durationDays;
    return endDateOnly.difference(t).inDays + 1;
  }

  bool isCompletedGoal(DateTime today) {
    if (type == GoalType.cumulative) {
      return totalLoggedValue >= (targetValue <= 0 ? 1 : targetValue);
    }
    return completedScheduledDaysCount >= scheduledDaysTotal &&
        scheduledDaysTotal > 0;
  }

  int currentStreak(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    DateTime cursor = t.isAfter(endDateOnly) ? endDateOnly : t;
    if (cursor.isBefore(startDateOnly)) return 0;

    int streak = 0;
    // Allow today to still be open if not logged yet.
    bool skippedTodayIfOpen = false;
    while (!cursor.isBefore(startDateOnly)) {
      if (!activeWeekdays.contains(cursor.weekday)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      final key = _dateKeyOf(cursor);
      final entry = entries[key];
      final done = entry != null && isEntryCompleted(entry);
      if (done) {
        streak++;
      } else if (!skippedTodayIfOpen && _isSameDay(cursor, t)) {
        skippedTodayIfOpen = true;
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get bestStreak {
    int best = 0;
    int run = 0;
    for (int i = 0; i < durationDays; i++) {
      final d = startDateOnly.add(Duration(days: i));
      if (!activeWeekdays.contains(d.weekday)) continue;
      final entry = entries[_dateKeyOf(d)];
      if (entry != null && isEntryCompleted(entry)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  String formatValue(double val) {
    final rounded = val == val.roundToDouble()
        ? val.round().toString()
        : val.toStringAsFixed(1).replaceAll('.', ',');
    final prefix = valuePrefix.trim();
    final suffix = unit.trim();
    final parts = <String>[];
    if (prefix.isNotEmpty) {
      parts.add('$prefix $rounded');
    } else {
      parts.add(rounded);
    }
    if (suffix.isNotEmpty) {
      parts.add(suffix);
    }
    return parts.join(' ');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'type': type.key,
        'targetValue': targetValue,
        'unit': unit,
        'valuePrefix': valuePrefix,
        'stepValue': stepValue,
        'startDate': _dateKeyOf(startDateOnly),
        'durationDays': durationDays,
        'activeWeekdays': activeWeekdays,
        'priority': priority.key,
        'reminderTime': reminderTime,
        'checklist': checklist.map((e) => e.toJson()).toList(),
        'entries': entries.map((k, v) => MapEntry(k, v.toJson())),
        'archived': archived,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Goal.fromJson(Map<String, dynamic> json) {
    final startStr = (json['startDate'] ?? '').toString();
    final parsedStart = _parseDateKey(startStr) ?? DateTime.now();
    final rawEntries = json['entries'] as Map<String, dynamic>? ?? const {};
    final parsedEntries = <String, DailyEntry>{};
    rawEntries.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedEntries[key] = DailyEntry.fromJson(value);
      }
    });

    final rawWeekdays = (json['activeWeekdays'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        const <int>[1, 2, 3, 4, 5, 6, 7];

    return Goal(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'Pessoal').toString(),
      iconKey: (json['iconKey'] ?? 'flag').toString(),
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF10B981,
      type: GoalTypeX.fromKey(json['type']?.toString()),
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 1,
      unit: (json['unit'] ?? '').toString(),
      valuePrefix: (json['valuePrefix'] ?? '').toString(),
      stepValue: (json['stepValue'] as num?)?.toDouble() ?? 1,
      startDate: DateTime(parsedStart.year, parsedStart.month, parsedStart.day),
      durationDays: ((json['durationDays'] as num?)?.toInt() ?? 30).clamp(1, 3650),
      activeWeekdays: rawWeekdays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : rawWeekdays,
      priority: GoalPriorityX.fromKey(json['priority']?.toString()),
      reminderTime: json['reminderTime']?.toString(),
      checklist: (json['checklist'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(GoalChecklistItem.fromJson)
              .toList() ??
          const <GoalChecklistItem>[],
      entries: parsedEntries,
      archived: json['archived'] == true,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

enum AppThemePreference { system, light, dark }

class AppSettings {
  const AppSettings({
    this.userName = '',
    this.themePreference = AppThemePreference.system,
    this.accentIndex = 0,
    this.weekStartsOnMonday = true,
    this.customCategories = const <String>[],
  });

  final String userName;
  final AppThemePreference themePreference;
  final int accentIndex;
  final bool weekStartsOnMonday;
  final List<String> customCategories;

  AppSettings copyWith({
    String? userName,
    AppThemePreference? themePreference,
    int? accentIndex,
    bool? weekStartsOnMonday,
    List<String>? customCategories,
  }) {
    return AppSettings(
      userName: userName ?? this.userName,
      themePreference: themePreference ?? this.themePreference,
      accentIndex: accentIndex ?? this.accentIndex,
      weekStartsOnMonday: weekStartsOnMonday ?? this.weekStartsOnMonday,
      customCategories: customCategories ?? this.customCategories,
    );
  }

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'themePreference': themePreference.name,
        'accentIndex': accentIndex,
        'weekStartsOnMonday': weekStartsOnMonday,
        'customCategories': customCategories,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final prefName = json['themePreference']?.toString();
    final pref = AppThemePreference.values.firstWhere(
      (e) => e.name == prefName,
      orElse: () => AppThemePreference.system,
    );
    return AppSettings(
      userName: (json['userName'] ?? '').toString(),
      themePreference: pref,
      accentIndex: (json['accentIndex'] as num?)?.toInt() ?? 0,
      weekStartsOnMonday: json['weekStartsOnMonday'] != false,
      customCategories: (json['customCategories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const <String>[],
    );
  }

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

String _dateKeyOf(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? _parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
