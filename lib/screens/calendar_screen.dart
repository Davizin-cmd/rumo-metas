import 'package:material_ui/material_ui.dart';

import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';
import '../widgets/goal_card.dart';
import '../widgets/log_entry_sheet.dart';
import 'goal_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store});

  final GoalsStore store;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;
  String? _filterGoalId;

  @override
  void initState() {
    super.initState();
    final now = dateOnly(DateTime.now());
    _selectedDay = now;
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    });
  }

  void _jumpToday() {
    final now = dateOnly(DateTime.now());
    setState(() {
      _selectedDay = now;
      _visibleMonth = DateTime(now.year, now.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = dateOnly(DateTime.now());
    final activeGoals = store.activeGoals;

    if (_filterGoalId != null &&
        !activeGoals.any((g) => g.id == _filterGoalId)) {
      _filterGoalId = null;
    }

    final selectedGoalFilter = _filterGoalId == null
        ? null
        : activeGoals.firstWhere((g) => g.id == _filterGoalId);
    final calendarAccent = selectedGoalFilter != null
        ? Color(selectedGoalFilter.colorValue)
        : scheme.primary;

    final mondayStart = store.settings.weekStartsOnMonday;
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingBlanks =
        mondayStart ? (firstDay.weekday - 1) : (firstDay.weekday % 7);

    final dayLabels = mondayStart
        ? const ['S', 'T', 'Q', 'Q', 'S', 'S', 'D']
        : const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

    // Monthly summary
    int perfectDays = 0;
    int scheduledDays = 0;
    double rateSum = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_visibleMonth.year, _visibleMonth.month, d);
      final rate = store.completionRateForDay(date, goalId: _filterGoalId);
      if (rate >= 0) {
        scheduledDays++;
        rateSum += rate;
        if (rate >= 0.999) perfectDays++;
      }
    }
    final monthAvg =
        scheduledDays == 0 ? 0 : ((rateSum / scheduledDays) * 100).round();

    final selectedGoals = (_filterGoalId == null
            ? store.goalsForDay(_selectedDay)
            : store.goalsForDay(_selectedDay)
                .where((g) => g.id == _filterGoalId)
                .toList());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Calendário',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _jumpToday,
              icon: const Icon(Icons.today_rounded, size: 18),
              label: const Text('Hoje'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (activeGoals.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Todas as metas'),
                  selected: _filterGoalId == null,
                  onSelected: (_) => setState(() => _filterGoalId = null),
                ),
                const SizedBox(width: 8),
                ...activeGoals.map((g) {
                  final color = Color(g.colorValue);
                  final isSel = _filterGoalId == g.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      label: Text(
                        g.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: isSel,
                      onSelected: (_) =>
                          setState(() => _filterGoalId = isSel ? null : g.id),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        formatMonthYearPt(_visibleMonth),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: dayLabels
                      .map(
                        (lbl) => Expanded(
                          child: Center(
                            child: Text(
                              lbl,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: leadingBlanks + daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (context, index) {
                    if (index < leadingBlanks) {
                      return const SizedBox.shrink();
                    }
                    final dayNum = index - leadingBlanks + 1;
                    final date =
                        DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
                    final isSelected = isSameDay(date, _selectedDay);
                    final isToday = isSameDay(date, today);
                    final rate =
                        store.completionRateForDay(date, goalId: _filterGoalId);
                    final hasGoals = rate >= 0;
                    final done = rate >= 0.999;
                    final partial = rate > 0 && rate < 0.999;

                    Color bgColor;
                    if (isSelected) {
                      bgColor = calendarAccent;
                    } else if (done) {
                      bgColor = calendarAccent.withValues(alpha: 0.22);
                    } else if (partial) {
                      bgColor = calendarAccent.withValues(alpha: 0.11);
                    } else {
                      bgColor = Colors.transparent;
                    }

                    Color textColor;
                    if (isSelected) {
                      textColor = Colors.white;
                    } else if (done) {
                      textColor = calendarAccent;
                    } else if (!hasGoals) {
                      textColor = scheme.onSurfaceVariant.withValues(alpha: 0.55);
                    } else {
                      textColor = scheme.onSurface;
                    }

                    return InkWell(
                      onTap: () => setState(() => _selectedDay = date),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isToday && !isSelected
                                ? calendarAccent
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: (isSelected || isToday || done)
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: textColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done
                                    ? (isSelected ? Colors.white : calendarAccent)
                                    : (partial
                                        ? (isSelected
                                            ? Colors.white.withValues(alpha: 0.8)
                                            : calendarAccent.withValues(alpha: 0.65))
                                        : Colors.transparent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MonthStat(
                      label: 'Dias 100%',
                      value: '$perfectDays',
                      color: calendarAccent,
                    ),
                    _MonthStat(
                      label: 'Taxa do mês',
                      value: '$monthAvg%',
                      color: scheme.onSurface,
                    ),
                    _MonthStat(
                      label: 'Dias ativos',
                      value: '$scheduledDays',
                      color: scheme.onSurface,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                '${formatDayRelative(_selectedDay, today)} • ${formatLongDatePt(_selectedDay)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (selectedGoals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Nenhuma meta agendada para ${formatNumericDatePt(_selectedDay)}.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ...selectedGoals.map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GoalCard(
                goal: goal,
                selectedDay: _selectedDay,
                onTapCard: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoalDetailScreen(
                        store: store,
                        goalId: goal.id,
                      ),
                    ),
                  );
                },
                onToggleCheck: () =>
                    store.toggleCheckForDay(goal.id, _selectedDay),
                onAdjustValue: (delta) =>
                    store.adjustValueForDay(goal.id, _selectedDay, delta),
                onOpenLogSheet: () => showLogEntrySheet(
                  context: context,
                  store: store,
                  goal: goal,
                  day: _selectedDay,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthStat extends StatelessWidget {
  const _MonthStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
