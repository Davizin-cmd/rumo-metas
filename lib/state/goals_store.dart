import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../utils/date_utils_pt.dart';

class GoalsStore extends ChangeNotifier {
  static const String _goalsKey = 'rumo_goals_v1';
  static const String _settingsKey = 'rumo_settings_v1';
  static const String _seededKey = 'rumo_seeded_v1';

  final List<Goal> _goals = [];
  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  AppSettings get settings => _settings;

  List<Goal> get allGoals => List.unmodifiable(_goals);

  List<Goal> get activeGoals {
    final list = _goals.where((g) => !g.archived).toList();
    list.sort((a, b) {
      final pCompare = b.priority.index.compareTo(a.priority.index);
      if (pCompare != 0) return pCompare;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  List<Goal> get archivedGoals {
    final list = _goals.where((g) => g.archived).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<String> get availableCategories {
    final result = <String>[...kDefaultCategories];
    for (final custom in _settings.customCategories) {
      final clean = custom.trim();
      if (clean.isNotEmpty &&
          !result.any((e) => e.toLowerCase() == clean.toLowerCase())) {
        result.add(clean);
      }
    }
    for (final g in _goals) {
      final clean = g.category.trim();
      if (clean.isNotEmpty &&
          !result.any((e) => e.toLowerCase() == clean.toLowerCase())) {
        result.add(clean);
      }
    }
    return result;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsStr = prefs.getString(_settingsKey);
      if (settingsStr != null && settingsStr.isNotEmpty) {
        final decoded = jsonDecode(settingsStr);
        if (decoded is Map<String, dynamic>) {
          _settings = AppSettings.fromJson(decoded);
        }
      }

      final goalsStr = prefs.getString(_goalsKey);
      if (goalsStr != null && goalsStr.isNotEmpty) {
        final decoded = jsonDecode(goalsStr);
        if (decoded is List) {
          _goals
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map<String, dynamic>>()
                  .map(Goal.fromJson)
                  .where((g) => g.id.isNotEmpty),
            );
        }
      }

      final seeded = prefs.getBool(_seededKey) ?? false;
      if (!seeded && _goals.isEmpty) {
        _goals.addAll(_buildStarterGoals());
        await prefs.setBool(_seededKey, true);
        await _persistGoals(prefs);
      }
    } catch (_) {
      if (_goals.isEmpty) {
        _goals.addAll(_buildStarterGoals());
      }
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  String generateId() {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = Random().nextInt(1 << 20).toRadixString(36);
    return 'g_${ts}_$rand';
  }

  Future<void> addGoal(Goal goal) async {
    _goals.insert(0, goal);
    notifyListeners();
    await _saveGoals();
  }

  Future<void> updateGoal(Goal goal) async {
    final index = _goals.indexWhere((g) => g.id == goal.id);
    if (index == -1) return;
    _goals[index] = goal;
    notifyListeners();
    await _saveGoals();
  }

  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
    await _saveGoals();
  }

  Future<void> setArchived(String id, bool archived) async {
    final index = _goals.indexWhere((g) => g.id == id);
    if (index == -1) return;
    _goals[index] = _goals[index].copyWith(archived: archived);
    notifyListeners();
    await _saveGoals();
  }

  Future<void> duplicateGoal(Goal source) async {
    final today = dateOnly(DateTime.now());
    final copy = source.copyWith(
      id: generateId(),
      title: '${source.title} (cópia)',
      startDate: today,
      entries: const {},
      archived: false,
      createdAt: DateTime.now(),
    );
    _goals.insert(0, copy);
    notifyListeners();
    await _saveGoals();
  }

  Future<void> restartGoal(String id) async {
    final index = _goals.indexWhere((g) => g.id == id);
    if (index == -1) return;
    final today = dateOnly(DateTime.now());
    _goals[index] = _goals[index].copyWith(
      startDate: today,
      entries: const {},
      archived: false,
    );
    notifyListeners();
    await _saveGoals();
  }

  Future<void> toggleCheckForDay(String goalId, DateTime day) async {
    final index = _goals.indexWhere((g) => g.id == goalId);
    if (index == -1) return;
    final goal = _goals[index];
    final key = toDateKey(day);
    final current = goal.entryFor(key);
    final nextDone = !goal.isEntryCompleted(current);
    final updatedEntry = switch (goal.type) {
      GoalType.check => current.copyWith(
          completed: nextDone,
          updatedAt: DateTime.now(),
        ),
      GoalType.dailyTarget => current.copyWith(
          completed: nextDone,
          value: nextDone
              ? max(current.value, goal.targetValue <= 0 ? 1 : goal.targetValue)
              : 0,
          updatedAt: DateTime.now(),
        ),
      GoalType.cumulative => current.copyWith(
          completed: nextDone,
          value: nextDone
              ? (current.value > 0
                  ? current.value
                  : (goal.stepValue <= 0 ? 1 : goal.stepValue))
              : 0,
          updatedAt: DateTime.now(),
        ),
    };
    await _setEntry(index, key, updatedEntry);
  }

  Future<void> adjustValueForDay(
    String goalId,
    DateTime day,
    double delta,
  ) async {
    final index = _goals.indexWhere((g) => g.id == goalId);
    if (index == -1) return;
    final goal = _goals[index];
    final key = toDateKey(day);
    final current = goal.entryFor(key);
    final nextValue = max(0.0, current.value + delta);
    final completed = goal.type == GoalType.dailyTarget
        ? nextValue >= (goal.targetValue <= 0 ? 1 : goal.targetValue)
        : nextValue > 0;
    final updatedEntry = current.copyWith(
      value: nextValue,
      completed: completed,
      updatedAt: DateTime.now(),
    );
    await _setEntry(index, key, updatedEntry);
  }

  Future<void> saveDailyEntry(
    String goalId,
    DateTime day, {
    required bool completed,
    required double value,
    required String note,
    required List<String> checkedItemIds,
  }) async {
    final index = _goals.indexWhere((g) => g.id == goalId);
    if (index == -1) return;
    final key = toDateKey(day);
    final entry = DailyEntry(
      dateKey: key,
      completed: completed,
      value: max(0.0, value),
      note: note.trim(),
      checkedItemIds: checkedItemIds,
      updatedAt: DateTime.now(),
    );
    await _setEntry(index, key, entry);
  }

  Future<void> toggleChecklistItem(
    String goalId,
    DateTime day,
    String itemId,
  ) async {
    final index = _goals.indexWhere((g) => g.id == goalId);
    if (index == -1) return;
    final goal = _goals[index];
    final key = toDateKey(day);
    final current = goal.entryFor(key);
    final ids = List<String>.from(current.checkedItemIds);
    if (ids.contains(itemId)) {
      ids.remove(itemId);
    } else {
      ids.add(itemId);
    }
    final allChecked = goal.checklist.isNotEmpty &&
        goal.checklist.every((item) => ids.contains(item.id));
    final updatedEntry = current.copyWith(
      checkedItemIds: ids,
      completed: goal.type == GoalType.check ? (allChecked || current.completed) : current.completed,
      updatedAt: DateTime.now(),
    );
    await _setEntry(index, key, updatedEntry);
  }

  Future<void> _setEntry(int goalIndex, String key, DailyEntry entry) async {
    final goal = _goals[goalIndex];
    final entries = Map<String, DailyEntry>.from(goal.entries);
    if (entry.hasAnyActivity) {
      entries[key] = entry;
    } else {
      entries.remove(key);
    }
    _goals[goalIndex] = goal.copyWith(entries: entries);
    notifyListeners();
    await _saveGoals();
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(_settings.toJson()));
    } catch (_) {}
  }

  Future<void> addCustomCategory(String category) async {
    final clean = category.trim();
    if (clean.isEmpty) return;
    final existing = availableCategories
        .any((c) => c.toLowerCase() == clean.toLowerCase());
    if (existing) return;
    final updated = List<String>.from(_settings.customCategories)..add(clean);
    await updateSettings(_settings.copyWith(customCategories: updated));
  }

  Future<void> removeCustomCategory(String category) async {
    final updated = _settings.customCategories
        .where((c) => c.toLowerCase() != category.toLowerCase())
        .toList();
    await updateSettings(_settings.copyWith(customCategories: updated));
  }

  List<Goal> goalsForDay(DateTime day, {bool includeArchived = false}) {
    final source = includeArchived ? _goals : activeGoals;
    return source.where((g) => g.isScheduledOn(day)).toList();
  }

  double completionRateForDay(DateTime day, {String? goalId}) {
    final key = toDateKey(day);
    final relevant = goalId == null
        ? goalsForDay(day)
        : _goals.where((g) => g.id == goalId && g.isScheduledOn(day)).toList();
    if (relevant.isEmpty) return -1; // no goals scheduled
    double sum = 0;
    for (final g in relevant) {
      sum += g.progressRatioOn(key);
    }
    return (sum / relevant.length).clamp(0.0, 1.0);
  }

  int completedCountForDay(DateTime day) {
    final key = toDateKey(day);
    final relevant = goalsForDay(day);
    int done = 0;
    for (final g in relevant) {
      final entry = g.entryFor(key);
      if (g.isEntryCompleted(entry)) done++;
    }
    return done;
  }

  int get totalCheckIns {
    int total = 0;
    for (final g in _goals) {
      for (final e in g.entries.values) {
        if (g.isEntryCompleted(e)) total++;
      }
    }
    return total;
  }

  int get longestGoalStreak {
    int maxStreak = 0;
    for (final g in _goals) {
      final s = g.bestStreak;
      if (s > maxStreak) maxStreak = s;
    }
    return maxStreak;
  }

  int currentOverallStreak(DateTime today) {
    final t = dateOnly(today);
    int streak = 0;
    DateTime cursor = t;
    bool skippedTodayIfPending = false;
    for (int i = 0; i < 365; i++) {
      final scheduled = goalsForDay(cursor);
      if (scheduled.isEmpty) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      final done = completedCountForDay(cursor);
      if (done > 0 && done == scheduled.length) {
        streak++;
      } else if (!skippedTodayIfPending && isSameDay(cursor, t)) {
        skippedTodayIfPending = true;
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  double overallCompletionRateLastDays(DateTime today, int days) {
    final t = dateOnly(today);
    double sum = 0;
    int activeDays = 0;
    for (int i = 0; i < days; i++) {
      final day = t.subtract(Duration(days: i));
      final rate = completionRateForDay(day);
      if (rate >= 0) {
        sum += rate;
        activeDays++;
      }
    }
    if (activeDays == 0) return 0;
    return (sum / activeDays).clamp(0.0, 1.0);
  }

  String exportBackupJson() {
    final payload = {
      'app': 'Rumo Metas',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.toJson(),
      'goals': _goals.map((g) => g.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Formato JSON inválido.');
    }
    final rawGoals = decoded['goals'];
    if (rawGoals is! List) {
      throw const FormatException('Backup não contém lista de metas.');
    }
    final parsedGoals = rawGoals
        .whereType<Map<String, dynamic>>()
        .map(Goal.fromJson)
        .where((g) => g.id.isNotEmpty && g.title.isNotEmpty)
        .toList();

    final rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      _settings = AppSettings.fromJson(rawSettings);
    }

    _goals
      ..clear()
      ..addAll(parsedGoals);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seededKey, true);
      await prefs.setString(_settingsKey, jsonEncode(_settings.toJson()));
      await _persistGoals(prefs);
    } catch (_) {}
    return parsedGoals.length;
  }

  Future<void> clearAllGoals() async {
    _goals.clear();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seededKey, true);
      await _persistGoals(prefs);
    } catch (_) {}
  }

  Future<void> restoreExamples() async {
    _goals
      ..clear()
      ..addAll(_buildStarterGoals());
    notifyListeners();
    await _saveGoals();
  }

  Future<void> _saveGoals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _persistGoals(prefs);
    } catch (_) {}
  }

  Future<void> _persistGoals(SharedPreferences prefs) async {
    final encoded = jsonEncode(_goals.map((g) => g.toJson()).toList());
    await prefs.setString(_goalsKey, encoded);
  }

  List<Goal> _buildStarterGoals() {
    final today = dateOnly(DateTime.now());
    final start7 = today.subtract(const Duration(days: 6));

    DailyEntry makeEntry(int daysAgo,
        {bool completed = false, double value = 0, String note = ''}) {
      final d = today.subtract(Duration(days: daysAgo));
      final key = toDateKey(d);
      return DailyEntry(
        dateKey: key,
        completed: completed,
        value: value,
        note: note,
        updatedAt: d,
      );
    }

    final waterEntries = <String, DailyEntry>{};
    for (final item in [
      makeEntry(6, completed: true, value: 2000),
      makeEntry(5, completed: true, value: 2250),
      makeEntry(4, completed: false, value: 1500, note: 'Dia corrido, beber mais cedo.'),
      makeEntry(3, completed: true, value: 2000),
      makeEntry(2, completed: true, value: 2500),
      makeEntry(1, completed: true, value: 2000, note: 'Me senti bem mais disposto!'),
      makeEntry(0, completed: false, value: 750),
    ]) {
      waterEntries[item.dateKey] = item;
    }

    final walkEntries = <String, DailyEntry>{};
    for (final item in [
      makeEntry(6, completed: true, value: 1, note: 'Caminhada leve no parque.'),
      makeEntry(5, completed: true, value: 1),
      makeEntry(3, completed: true, value: 1),
      makeEntry(2, completed: true, value: 1),
      makeEntry(1, completed: true, value: 1, note: '35 min sem pausa.'),
    ]) {
      walkEntries[item.dateKey] = item;
    }

    final savingsEntries = <String, DailyEntry>{};
    for (final item in [
      makeEntry(6, completed: true, value: 50, note: 'Primeiro depósito!'),
      makeEntry(4, completed: true, value: 100),
      makeEntry(2, completed: true, value: 50),
    ]) {
      savingsEntries[item.dateKey] = item;
    }

    return [
      Goal(
        id: 'example_water',
        title: 'Beber 2L de água',
        description: 'Manter a hidratação constante durante todo o dia.',
        category: 'Saúde',
        iconKey: 'water',
        colorValue: 0xFF0EA5E9,
        type: GoalType.dailyTarget,
        targetValue: 2000,
        unit: 'ml',
        stepValue: 250,
        startDate: start7,
        durationDays: 30,
        priority: GoalPriority.high,
        reminderTime: '09:00',
        entries: waterEntries,
        createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
      ),
      Goal(
        id: 'example_move',
        title: 'Caminhada de 30 min',
        description: 'Sair da cadeira, respirar ar puro e cuidar da saúde.',
        category: 'Fitness',
        iconKey: 'run',
        colorValue: 0xFF10B981,
        type: GoalType.check,
        targetValue: 1,
        startDate: start7,
        durationDays: 21,
        priority: GoalPriority.high,
        reminderTime: '07:30',
        checklist: const [
          GoalChecklistItem(id: 'ck1', title: 'Separar tênis e água'),
          GoalChecklistItem(id: 'ck2', title: 'Alongar 5 minutos'),
        ],
        entries: walkEntries,
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
      Goal(
        id: 'example_save',
        title: 'Reserva pessoal',
        description: 'Guardar aos poucos para minha meta financeira do mês.',
        category: 'Finanças',
        iconKey: 'savings',
        colorValue: 0xFFD97706,
        type: GoalType.cumulative,
        targetValue: 1000,
        valuePrefix: 'R\$',
        stepValue: 50,
        startDate: start7,
        durationDays: 60,
        priority: GoalPriority.medium,
        entries: savingsEntries,
        createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ];
  }
}
