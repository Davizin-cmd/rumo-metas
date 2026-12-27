import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';
import '../widgets/log_entry_sheet.dart';
import '../widgets/progress_ring.dart';
import 'goal_form_screen.dart';

class GoalDetailScreen extends StatelessWidget {
  const GoalDetailScreen({
    super.key,
    required this.store,
    required this.goalId,
  });

  final GoalsStore store;
  final String goalId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final goalList = store.allGoals.where((g) => g.id == goalId).toList();
        if (goalList.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Meta')),
            body: const Center(child: Text('Meta não encontrada.')),
          );
        }
        final goal = goalList.first;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final accent = Color(goal.colorValue);
        final today = dateOnly(DateTime.now());
        final progress = goal.overallProgress;
        final pct = (progress * 100).round();
        final streak = goal.currentStreak(today);
        final bestStreak = goal.bestStreak;
        final completedDays = goal.completedScheduledDaysCount;
        final totalDays = goal.scheduledDaysTotal;
        final remaining = goal.daysRemainingFrom(today);

        final historyEntries = goal.entries.values
            .where((e) => e.hasAnyActivity)
            .toList()
          ..sort((a, b) => b.dateKey.compareTo(a.dateKey));

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalhes da meta'),
            actions: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_rounded),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GoalFormScreen(
                        store: store,
                        existingGoal: goal,
                      ),
                    ),
                  );
                },
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'duplicate') {
                    await store.duplicateGoal(goal);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Meta duplicada!')),
                      );
                    }
                  } else if (action == 'archive') {
                    await store.setArchived(goal.id, !goal.archived);
                  } else if (action == 'restart') {
                    final confirm = await _confirm(
                      context,
                      title: 'Reiniciar meta?',
                      message:
                          'O histórico diário será limpo e a contagem começará hoje.',
                      confirmLabel: 'Reiniciar',
                    );
                    if (confirm == true) await store.restartGoal(goal.id);
                  } else if (action == 'delete') {
                    final confirm = await _confirm(
                      context,
                      title: 'Excluir meta?',
                      message:
                          'Esta ação apaga "${goal.title}" e todo o histórico dessa meta.',
                      confirmLabel: 'Excluir',
                      isDanger: true,
                    );
                    if (confirm == true) {
                      await store.deleteGoal(goal.id);
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'duplicate',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.copy_rounded),
                      title: Text('Duplicar meta'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        goal.archived
                            ? Icons.unarchive_rounded
                            : Icons.archive_rounded,
                      ),
                      title: Text(
                        goal.archived ? 'Reativar meta' : 'Arquivar / Concluir',
                      ),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'restart',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.restart_alt_rounded),
                      title: Text('Reiniciar desafio'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_rounded, color: scheme.error),
                      title: Text(
                        'Excluir',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              iconForKey(goal.iconKey),
                              color: accent,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  goal.title,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    _Chip(label: goal.category, color: accent),
                                    _Chip(
                                      label: goal.type.shortLabel,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    _Chip(
                                      label: 'Prioridade ${goal.priority.label}',
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (goal.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          goal.description.trim(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          ProgressRing(
                            progress: progress,
                            size: 86,
                            strokeWidth: 9,
                            color: accent,
                            child: Text(
                              '$pct%',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _InfoRow(
                                  label: 'Período',
                                  value:
                                      '${formatShortDatePt(goal.startDateOnly)} → ${formatShortDatePt(goal.endDateOnly)} (${goal.durationDays}d)',
                                ),
                                const SizedBox(height: 6),
                                _InfoRow(
                                  label: 'Frequência',
                                  value: formatActiveWeekdaysSummary(
                                    goal.activeWeekdays,
                                  ),
                                ),
                                if (goal.reminderTime != null) ...[
                                  const SizedBox(height: 6),
                                  _InfoRow(
                                    label: 'Horário',
                                    value: goal.reminderTime!,
                                  ),
                                ],
                                if (goal.type == GoalType.cumulative) ...[
                                  const SizedBox(height: 6),
                                  _InfoRow(
                                    label: 'Acumulado',
                                    value:
                                        '${goal.formatValue(goal.totalLoggedValue)} / ${goal.formatValue(goal.targetValue)}',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Sequência',
                      value: '$streak d',
                      color: Colors.orange.shade600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Recorde',
                      value: '$bestStreak d',
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Feitos',
                      value: '$completedDays/$totalDays',
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Restam',
                      value: '$remaining d',
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Grade dos dias da meta (toque para editar)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(
                          goal.durationDays.clamp(1, 180),
                          (index) {
                            final day =
                                goal.startDateOnly.add(Duration(days: index));
                            final scheduled = goal.activeWeekdays.contains(day.weekday);
                            final key = toDateKey(day);
                            final entry = goal.entryFor(key);
                            final done = goal.isEntryCompleted(entry);
                            final ratio = goal.progressRatioOn(key);
                            final isToday = isSameDay(day, today);
                            Color bg;
                            Color fg;
                            if (!scheduled) {
                              bg = scheme.surfaceContainerHigh
                                  .withValues(alpha: 0.4);
                              fg = scheme.onSurfaceVariant.withValues(alpha: 0.45);
                            } else if (done) {
                              bg = accent;
                              fg = Colors.white;
                            } else if (ratio > 0) {
                              bg = accent.withValues(alpha: 0.3);
                              fg = accent;
                            } else {
                              bg = scheme.surfaceContainerHigh;
                              fg = scheme.onSurfaceVariant;
                            }

                            return InkWell(
                              onTap: () => showLogEntrySheet(
                                context: context,
                                store: store,
                                goal: goal,
                                day: day,
                              ),
                              borderRadius: BorderRadius.circular(9),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(9),
                                  border: isToday
                                      ? Border.all(
                                          color: scheme.onSurface,
                                          width: 1.8,
                                        )
                                      : null,
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: fg,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (goal.durationDays > 180)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            'Exibindo os primeiros 180 dias. Use a aba Calendário para navegar por todo o período.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (goal.checklist.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Checklist de hoje',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...goal.checklist.map((item) {
                          final entry = goal.entryFor(toDateKey(today));
                          final checked = entry.checkedItemIds.contains(item.id);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeColor: accent,
                            value: checked,
                            onChanged: (_) => store.toggleChecklistItem(
                              goal.id,
                              today,
                              item.id,
                            ),
                            title: Text(item.title),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'Histórico de atualizações',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (historyEntries.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Nenhuma atualização registrada ainda. Use o botão abaixo para registrar seu dia!',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ...historyEntries.take(25).map((entry) {
                  final date = fromDateKey(entry.dateKey) ?? today;
                  final done = goal.isEntryCompleted(entry);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => showLogEntrySheet(
                        context: context,
                        store: store,
                        goal: goal,
                        day: date,
                      ),
                      leading: Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.timelapse_rounded,
                        color: done ? accent : scheme.onSurfaceVariant,
                      ),
                      title: Text(
                        formatLongDatePt(date),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (goal.type != GoalType.check)
                            Text(goal.formatValue(entry.value)),
                          if (entry.note.trim().isNotEmpty)
                            Text(
                              entry.note.trim(),
                              style: const TextStyle(fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                      trailing: const Icon(Icons.edit_rounded, size: 18),
                    ),
                  );
                }),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showLogEntrySheet(
              context: context,
              store: store,
              goal: goal,
              day: today,
            ),
            backgroundColor: accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.edit_calendar_rounded),
            label: const Text('Registrar hoje'),
          ),
        );
      },
    );
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool isDanger = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: isDanger
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 10,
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
