import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';

Future<void> showLogEntrySheet({
  required BuildContext context,
  required GoalsStore store,
  required Goal goal,
  required DateTime day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _LogEntrySheet(
      store: store,
      goal: goal,
      day: day,
    ),
  );
}

class _LogEntrySheet extends StatefulWidget {
  const _LogEntrySheet({
    required this.store,
    required this.goal,
    required this.day,
  });

  final GoalsStore store;
  final Goal goal;
  final DateTime day;

  @override
  State<_LogEntrySheet> createState() => _LogEntrySheetState();
}

class _LogEntrySheetState extends State<_LogEntrySheet> {
  late final TextEditingController _valueCtrl;
  late final TextEditingController _noteCtrl;
  late bool _completed;
  late Set<String> _checkedIds;

  @override
  void initState() {
    super.initState();
    final entry = widget.goal.entryFor(toDateKey(widget.day));
    _completed = widget.goal.isEntryCompleted(entry);
    _checkedIds = Set<String>.from(entry.checkedItemIds);
    final initialVal = entry.value;
    _valueCtrl = TextEditingController(
      text: initialVal == 0 ? '' : formatNumberPt(initialVal),
    );
    _noteCtrl = TextEditingController(text: entry.note);
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double _parsedValue() {
    final normalized = _valueCtrl.text.trim().replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0;
  }

  void _applyStep(double delta) {
    final next = (_parsedValue() + delta).clamp(0.0, 9999999.0);
    setState(() {
      _valueCtrl.text = next == 0 ? '' : formatNumberPt(next);
      if (widget.goal.type == GoalType.dailyTarget) {
        _completed = next >= (widget.goal.targetValue <= 0 ? 1 : widget.goal.targetValue);
      } else if (widget.goal.type == GoalType.cumulative) {
        _completed = next > 0;
      }
    });
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    final val = widget.goal.type == GoalType.check
        ? (_completed ? 1.0 : 0.0)
        : _parsedValue();
    final finalCompleted = widget.goal.type == GoalType.check
        ? _completed
        : (widget.goal.type == GoalType.dailyTarget
            ? (_completed ||
                val >= (widget.goal.targetValue <= 0 ? 1 : widget.goal.targetValue))
            : (_completed || val > 0));

    await widget.store.saveDailyEntry(
      widget.goal.id,
      widget.day,
      completed: finalCompleted,
      value: val,
      note: _noteCtrl.text,
      checkedItemIds: _checkedIds.toList(),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _clearDay() async {
    await widget.store.saveDailyEntry(
      widget.goal.id,
      widget.day,
      completed: false,
      value: 0,
      note: '',
      checkedItemIds: const [],
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final goal = widget.goal;
    final accent = Color(goal.colorValue);
    final step = goal.stepValue <= 0 ? 1.0 : goal.stepValue;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(iconForKey(goal.iconKey), color: accent),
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
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDayRelative(widget.day, DateTime.now())} • ${formatNumericDatePt(widget.day)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (goal.type == GoalType.check) ...[
              InkWell(
                onTap: () => setState(() => _completed = !_completed),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _completed
                        ? accent.withValues(alpha: 0.14)
                        : scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _completed ? accent : scheme.outlineVariant,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _completed
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: _completed ? accent : scheme.onSurfaceVariant,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _completed
                              ? 'Meta concluída neste dia!'
                              : 'Toque para marcar como concluída',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: _completed ? accent : scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Text(
                goal.type == GoalType.dailyTarget
                    ? 'Quanto você fez hoje? (meta: ${goal.formatValue(goal.targetValue)})'
                    : 'Quanto você quer registrar neste dia?',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _valueCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        prefixText: goal.valuePrefix.trim().isEmpty
                            ? null
                            : '${goal.valuePrefix.trim()} ',
                        suffixText: goal.unit.trim().isEmpty
                            ? null
                            : goal.unit.trim(),
                      ),
                      onChanged: (_) {
                        final val = _parsedValue();
                        setState(() {
                          _completed = goal.type == GoalType.dailyTarget
                              ? val >= (goal.targetValue <= 0 ? 1 : goal.targetValue)
                              : val > 0;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: Text('-${formatNumberPt(step)}'),
                    onPressed: () => _applyStep(-step),
                  ),
                  ActionChip(
                    label: Text('+${formatNumberPt(step)}'),
                    onPressed: () => _applyStep(step),
                  ),
                  ActionChip(
                    label: Text('+${formatNumberPt(step * 2)}'),
                    onPressed: () => _applyStep(step * 2),
                  ),
                  if (goal.type == GoalType.dailyTarget)
                    ActionChip(
                      label: Text('Meta (${formatNumberPt(goal.targetValue)})'),
                      onPressed: () {
                        setState(() {
                          _valueCtrl.text = formatNumberPt(goal.targetValue);
                          _completed = true;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _completed,
                onChanged: (v) => setState(() => _completed = v),
                activeThumbColor: accent,
                title: const Text('Marcar dia como cumprido'),
              ),
            ],
            if (goal.checklist.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Checklist do dia',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              ...goal.checklist.map((item) {
                final isChecked = _checkedIds.contains(item.id);
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeColor: accent,
                  value: isChecked,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _checkedIds.add(item.id);
                      } else {
                        _checkedIds.remove(item.id);
                      }
                    });
                  },
                  title: Text(item.title),
                );
              }),
            ],
            const SizedBox(height: 12),
            Text(
              'Anotação do dia (opcional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Como foi hoje? Alguma observação ou aprendizado?',
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _clearDay,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.error,
                  ),
                  child: const Text('Limpar dia'),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FilledButton.icon(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: const Text(
                      'Salvar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
