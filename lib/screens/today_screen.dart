import 'package:material_ui/material_ui.dart';

import '../models/goal_icons.dart';
import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';
import '../widgets/goal_card.dart';
import '../widgets/log_entry_sheet.dart';
import '../widgets/progress_ring.dart';
import 'goal_detail_screen.dart';
import 'goal_form_screen.dart';

enum _GoalStatusFilter { all, pending, completed }

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.store});

  final GoalsStore store;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _selectedDay = dateOnly(DateTime.now());
  _GoalStatusFilter _statusFilter = _GoalStatusFilter.all;
  String? _selectedCategory;

  List<DateTime> _currentWeekDays() {
    final today = dateOnly(DateTime.now());
    final startOffset = widget.store.settings.weekStartsOnMonday
        ? (today.weekday - 1)
        : (today.weekday % 7);
    final weekStart = today.subtract(Duration(days: startOffset));
    return List.generate(7, (i) => weekStart.add(Duration(days: i)));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = dateOnly(DateTime.now());
    final isSelectedToday = isSameDay(_selectedDay, today);
    final allScheduled = store.goalsForDay(_selectedDay);
    final completedCount = store.completedCountForDay(_selectedDay);
    final dailyRate = store.completionRateForDay(_selectedDay);
    final streak = store.currentOverallStreak(today);
    final weekDays = _currentWeekDays();

    final categoriesInDay = <String>{
      for (final g in allScheduled) g.category,
    }.toList()
      ..sort();

    if (_selectedCategory != null && !categoriesInDay.contains(_selectedCategory)) {
      _selectedCategory = null;
    }

    final filtered = allScheduled.where((goal) {
      if (_selectedCategory != null && goal.category != _selectedCategory) {
        return false;
      }
      final done = goal.isEntryCompleted(goal.entryFor(toDateKey(_selectedDay)));
      switch (_statusFilter) {
        case _GoalStatusFilter.all:
          return true;
        case _GoalStatusFilter.pending:
          return !done;
        case _GoalStatusFilter.completed:
          return done;
      }
    }).toList();

    final pct = dailyRate < 0 ? 0.0 : dailyRate;
    final greeting = greetingForHour(DateTime.now().hour, store.settings.userName);

    String summaryMessage;
    if (allScheduled.isEmpty) {
      summaryMessage = 'Nenhuma meta agendada para este dia.';
    } else if (completedCount == allScheduled.length) {
      summaryMessage = 'Excelente! Você concluiu todas as metas do dia.';
    } else if (completedCount == 0) {
      summaryMessage = 'Um passo de cada vez. Comece pela mais leve!';
    } else {
      final rem = allScheduled.length - completedCount;
      summaryMessage = rem == 1
          ? 'Falta só 1 meta para fechar o dia!'
          : 'Faltam $rem metas para completar hoje.';
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSelectedToday
                                ? formatLongDatePt(today)
                                : 'Editando ${formatLongDatePt(_selectedDay)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isSelectedToday
                                  ? scheme.onSurfaceVariant
                                  : scheme.primary,
                              fontWeight: isSelectedToday
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isSelectedToday)
                      TextButton.icon(
                        onPressed: () => setState(() => _selectedDay = today),
                        icon: const Icon(Icons.today_rounded, size: 18),
                        label: const Text('Hoje'),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _DailyHeroCard(
                  progress: pct,
                  completed: completedCount,
                  total: allScheduled.length,
                  streak: streak,
                  message: summaryMessage,
                  accentColor: scheme.primary,
                ),
                const SizedBox(height: 18),
                _WeekStrip(
                  days: weekDays,
                  selectedDay: _selectedDay,
                  today: today,
                  store: store,
                  onSelect: (day) => setState(() => _selectedDay = day),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isSelectedToday
                            ? 'Suas metas de hoje'
                            : 'Metas de ${formatShortDatePt(_selectedDay)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (allScheduled.isNotEmpty)
                      Text(
                        '${filtered.length} ${filtered.length == 1 ? "item" : "itens"}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                if (allScheduled.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Todas'),
                          selected: _statusFilter == _GoalStatusFilter.all &&
                              _selectedCategory == null,
                          onSelected: (_) => setState(() {
                            _statusFilter = _GoalStatusFilter.all;
                            _selectedCategory = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Pendentes'),
                          selected: _statusFilter == _GoalStatusFilter.pending,
                          onSelected: (_) => setState(
                            () => _statusFilter = _GoalStatusFilter.pending,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Concluídas'),
                          selected: _statusFilter == _GoalStatusFilter.completed,
                          onSelected: (_) => setState(
                            () => _statusFilter = _GoalStatusFilter.completed,
                          ),
                        ),
                        if (categoriesInDay.length > 1) ...[
                          const SizedBox(width: 8),
                          ...categoriesInDay.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(cat),
                                selected: _selectedCategory == cat,
                                onSelected: (sel) => setState(
                                  () => _selectedCategory = sel ? cat : null,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
        if (store.activeGoals.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: _EmptyGoalsView(
                store: store,
                onCreate: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoalFormScreen(store: store),
                    ),
                  );
                },
              ),
            ),
          )
        else if (filtered.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        allScheduled.isEmpty
                            ? Icons.event_available_rounded
                            : Icons.filter_alt_off_rounded,
                        size: 38,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        allScheduled.isEmpty
                            ? 'Dia livre de metas'
                            : 'Nenhuma meta neste filtro',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        allScheduled.isEmpty
                            ? 'Você pode criar uma nova meta ou escolher outro dia acima.'
                            : 'Troque o filtro para ver todas as metas deste dia.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final goal = filtered[index];
                return GoalCard(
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
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DailyHeroCard extends StatelessWidget {
  const _DailyHeroCard({
    required this.progress,
    required this.completed,
    required this.total,
    required this.streak,
    required this.message,
    required this.accentColor,
  });

  final double progress;
  final int completed;
  final int total;
  final int streak;
  final String message;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.colorScheme.brightness == Brightness.dark;
    final pctInt = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  accentColor.withValues(alpha: 0.28),
                  theme.colorScheme.surfaceContainerLowest,
                ]
              : [
                  accentColor,
                  Color.lerp(accentColor, const Color(0xFF0B3B2E), 0.22) ??
                      accentColor,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: accentColor.withValues(alpha: 0.35))
            : null,
      ),
      child: Row(
        children: [
          ProgressRing(
            progress: progress,
            size: 82,
            strokeWidth: 9,
            color: isDark ? accentColor : Colors.white,
            trackColor: isDark
                ? accentColor.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.24),
            child: Text(
              '$pctInt%',
              style: TextStyle(
                color: isDark ? theme.colorScheme.onSurface : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0
                      ? 'Sem metas hoje'
                      : '$completed de $total concluídas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isDark ? theme.colorScheme.onSurface : Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? theme.colorScheme.onSurfaceVariant
                        : Colors.white.withValues(alpha: 0.9),
                    height: 1.35,
                  ),
                ),
                if (streak > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.orange.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 15,
                          color: isDark ? Colors.orange.shade300 : Colors.amber.shade200,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Sequência de $streak ${streak == 1 ? "dia" : "dias"}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.orange.shade200 : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.days,
    required this.selectedDay,
    required this.today,
    required this.store,
    required this.onSelect,
  });

  final List<DateTime> days;
  final DateTime selectedDay;
  final DateTime today;
  final GoalsStore store;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: days.map((day) {
        final selected = isSameDay(day, selectedDay);
        final isToday = isSameDay(day, today);
        final rate = store.completionRateForDay(day);
        final allDone = rate >= 0.999;
        final partial = rate > 0 && rate < 0.999;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: InkWell(
              onTap: () => onSelect(day),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary
                      : scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected
                        ? scheme.primary
                        : (isToday
                            ? scheme.primary.withValues(alpha: 0.55)
                            : scheme.outlineVariant),
                    width: isToday && !selected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      weekdayShortPt(day.weekday),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white.withValues(alpha: 0.85)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : scheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: allDone
                            ? (selected ? Colors.white : scheme.primary)
                            : (partial
                                ? (selected
                                    ? Colors.white.withValues(alpha: 0.7)
                                    : scheme.primary.withValues(alpha: 0.45))
                                : Colors.transparent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EmptyGoalsView extends StatelessWidget {
  const _EmptyGoalsView({required this.store, required this.onCreate});
  final GoalsStore store;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(Icons.flag_rounded, size: 32, color: scheme.primary),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Crie sua primeira meta',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Personalize o nome, descrição, categoria, quantidade de dias e acompanhe seu avanço todos os dias.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onCreate,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Criar meta personalizada'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ideias rápidas para começar',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...kQuickTemplates.map((tpl) {
            final color = Color(tpl.colorValue);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconForKey(tpl.iconKey), color: color, size: 20),
                  ),
                  title: Text(
                    tpl.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${tpl.durationDays} dias • ${tpl.category}'),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GoalFormScreen(
                          store: store,
                          template: tpl,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
