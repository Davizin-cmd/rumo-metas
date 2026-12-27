import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../utils/date_utils_pt.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.selectedDay,
    required this.onTapCard,
    required this.onToggleCheck,
    required this.onAdjustValue,
    required this.onOpenLogSheet,
  });

  final Goal goal;
  final DateTime selectedDay;
  final VoidCallback onTapCard;
  final VoidCallback onToggleCheck;
  final ValueChanged<double> onAdjustValue;
  final VoidCallback onOpenLogSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final accent = Color(goal.colorValue);
    final key = toDateKey(selectedDay);
    final entry = goal.entryFor(key);
    final completed = goal.isEntryCompleted(entry);
    final dayRatio = goal.progressRatioOn(key);
    final streak = goal.currentStreak(selectedDay);
    final dayIndex = goal.dayIndexOf(selectedDay).clamp(1, goal.durationDays);
    final step = goal.stepValue <= 0 ? 1.0 : goal.stepValue;

    final String statusText = switch (goal.type) {
      GoalType.check => completed ? 'Concluído neste dia' : 'Pendente hoje',
      GoalType.dailyTarget =>
        '${goal.formatValue(entry.value)} de ${goal.formatValue(goal.targetValue)}',
      GoalType.cumulative =>
        'Total: ${goal.formatValue(goal.totalLoggedValue)} / ${goal.formatValue(goal.targetValue)}',
    };

    return Card(
      child: InkWell(
        onTap: onTapCard,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      iconForKey(goal.iconKey),
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            decoration: completed && goal.type == GoalType.check
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: scheme.onSurfaceVariant,
                            color: completed && goal.type == GoalType.check
                                ? scheme.onSurfaceVariant
                                : scheme.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _MetaBadge(
                              label: goal.category,
                              color: accent,
                            ),
                            Text(
                              'Dia $dayIndex/${goal.durationDays}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (streak > 0)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 14,
                                    color: Colors.orange.shade600,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '$streak',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.orange.shade700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _CheckButton(
                    checked: completed,
                    color: accent,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onToggleCheck();
                    },
                  ),
                ],
              ),
              if (goal.description.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  goal.description.trim(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: goal.type == GoalType.cumulative
                      ? goal.overallProgress
                      : dayRatio,
                  minHeight: 7,
                  backgroundColor: accent.withValues(alpha: isDark ? 0.18 : 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: completed ? accent : scheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (goal.type == GoalType.cumulative && entry.value > 0)
                          Text(
                            'Hoje: +${goal.formatValue(entry.value)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (entry.note.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.notes_rounded,
                                  size: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    entry.note.trim(),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (goal.type != GoalType.check) ...[
                    _MiniStepButton(
                      icon: Icons.remove_rounded,
                      onTap: entry.value > 0
                          ? () {
                              HapticFeedback.selectionClick();
                              onAdjustValue(-step);
                            }
                          : null,
                    ),
                    const SizedBox(width: 6),
                    _MiniStepButton(
                      icon: Icons.add_rounded,
                      color: accent,
                      filled: true,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onAdjustValue(step);
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton.filledTonal(
                    onPressed: onOpenLogSheet,
                    tooltip: 'Atualizar manualmente',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(34, 34),
                      padding: EdgeInsets.zero,
                      backgroundColor: scheme.surfaceContainer,
                    ),
                    icon: Icon(
                      Icons.edit_note_rounded,
                      size: 19,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).colorScheme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.11),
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

class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.checked,
    required this.color,
    required this.onTap,
  });

  final bool checked;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? color : Colors.transparent,
            border: Border.all(
              color: checked ? color : scheme.outlineVariant,
              width: 2.2,
            ),
          ),
          child: checked
              ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}

class _MiniStepButton extends StatelessWidget {
  const _MiniStepButton({
    required this.icon,
    required this.onTap,
    this.color,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = filled
        ? (color ?? scheme.primary)
        : scheme.surfaceContainer;
    final fg = filled
        ? Colors.white
        : (onTap == null ? scheme.onSurfaceVariant.withValues(alpha: 0.4) : scheme.onSurface);
    return Material(
      color: onTap == null ? bg.withValues(alpha: 0.5) : bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 19, color: fg),
        ),
      ),
    );
  }
}
