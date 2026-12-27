import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';
import '../widgets/heatmap_grid.dart';
import '../widgets/weekly_bar_chart.dart';
import 'goal_detail_screen.dart';
import 'goal_form_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.store});

  final GoalsStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = dateOnly(DateTime.now());
    final active = store.activeGoals;
    final archived = store.archivedGoals;
    final rate7 = (store.overallCompletionRateLastDays(today, 7) * 100).round();
    final rate30 = (store.overallCompletionRateLastDays(today, 30) * 100).round();
    final bestStreak = store.longestGoalStreak;
    final totalCheckIns = store.totalCheckIns;

    final last7Days = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return DayBarData(
        day: d,
        rate: store.completionRateForDay(d),
        isToday: isSameDay(d, today),
      );
    });

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text(
          'Progresso',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Acompanhe sua consistência ao longo dos dias.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.trending_up_rounded,
                iconColor: scheme.primary,
                label: 'Últimos 7 dias',
                value: '$rate7%',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.calendar_month_rounded,
                iconColor: const Color(0xFF0EA5E9),
                label: 'Últimos 30 dias',
                value: '$rate30%',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department_rounded,
                iconColor: Colors.orange.shade600,
                label: 'Melhor sequência',
                value: '$bestStreak ${bestStreak == 1 ? "dia" : "dias"}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.check_circle_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'Check-ins feitos',
                value: '$totalCheckIns',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desempenho nos últimos 7 dias',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                WeeklyBarChart(
                  days: last7Days,
                  accentColor: scheme.primary,
                  height: 152,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mapa de consistência (90 dias)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      'Menos → Mais',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                HeatmapGrid(
                  endDate: today,
                  dayCount: 91,
                  color: scheme.primary,
                  valueForDay: (day) => store.completionRateForDay(day),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Metas ativas (${active.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => GoalFormScreen(store: store),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nova'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (active.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Nenhuma meta ativa ainda. Crie uma para ver seu progresso detalhado aqui.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ...active.map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GoalProgressTile(
                goal: goal,
                today: today,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoalDetailScreen(
                        store: store,
                        goalId: goal.id,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        if (archived.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Concluídas / Arquivadas (${archived.length})',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...archived.map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GoalProgressTile(
                goal: goal,
                today: today,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoalDetailScreen(
                        store: store,
                        goalId: goal.id,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalProgressTile extends StatelessWidget {
  const _GoalProgressTile({
    required this.goal,
    required this.today,
    required this.onTap,
  });

  final Goal goal;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = Color(goal.colorValue);
    final progress = goal.overallProgress;
    final pct = (progress * 100).round();
    final remaining = goal.daysRemainingFrom(today);

    final subtitle = goal.type == GoalType.cumulative
        ? '${goal.formatValue(goal.totalLoggedValue)} / ${goal.formatValue(goal.targetValue)} • $remaining ${remaining == 1 ? "dia restante" : "dias restantes"}'
        : '${goal.completedScheduledDaysCount} de ${goal.scheduledDaysTotal} dias cumpridos • $remaining restantes';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconForKey(goal.iconKey), color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pct%',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: color.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
