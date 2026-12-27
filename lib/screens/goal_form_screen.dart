import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../models/goal_icons.dart';
import '../state/goals_store.dart';
import '../utils/date_utils_pt.dart';

class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({
    super.key,
    required this.store,
    this.existingGoal,
    this.template,
  });

  final GoalsStore store;
  final Goal? existingGoal;
  final GoalTemplate? template;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _prefixCtrl;
  late final TextEditingController _stepCtrl;
  late final TextEditingController _customCategoryCtrl;
  late final TextEditingController _checklistInputCtrl;

  late String _category;
  late String _iconKey;
  late int _colorValue;
  late GoalType _type;
  late DateTime _startDate;
  late int _durationDays;
  late Set<int> _activeWeekdays;
  late GoalPriority _priority;
  String? _reminderTime;
  late List<GoalChecklistItem> _checklist;

  static const List<int> _quickDurations = [7, 14, 21, 30, 60, 90, 180, 365];

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final g = widget.existingGoal;
    final t = widget.template;
    final today = dateOnly(DateTime.now());

    _titleCtrl = TextEditingController(text: g?.title ?? t?.title ?? '');
    _descCtrl = TextEditingController(text: g?.description ?? t?.description ?? '');
    _durationDays = g?.durationDays ?? t?.durationDays ?? 30;
    _durationCtrl = TextEditingController(text: '$_durationDays');
    _targetCtrl = TextEditingController(
      text: formatNumberPt(g?.targetValue ?? t?.targetValue ?? 1),
    );
    _unitCtrl = TextEditingController(text: g?.unit ?? t?.unit ?? '');
    _prefixCtrl = TextEditingController(text: g?.valuePrefix ?? t?.valuePrefix ?? '');
    _stepCtrl = TextEditingController(
      text: formatNumberPt(g?.stepValue ?? t?.stepValue ?? 1),
    );
    _customCategoryCtrl = TextEditingController();
    _checklistInputCtrl = TextEditingController();

    _category = g?.category ?? t?.category ?? 'Pessoal';
    _iconKey = g?.iconKey ?? t?.iconKey ?? 'flag';
    _colorValue = g?.colorValue ?? t?.colorValue ?? kGoalColors.first.colorValue;
    _type = g?.type ?? GoalTypeX.fromKey(t?.typeKey);
    _startDate = g?.startDateOnly ?? today;
    _activeWeekdays = Set<int>.from(
      g?.activeWeekdays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _priority = g?.priority ?? GoalPriority.medium;
    _reminderTime = g?.reminderTime;
    _checklist = List<GoalChecklistItem>.from(g?.checklist ?? const []);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    _targetCtrl.dispose();
    _unitCtrl.dispose();
    _prefixCtrl.dispose();
    _stepCtrl.dispose();
    _customCategoryCtrl.dispose();
    _checklistInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
      helpText: 'Data de início da meta',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (picked != null) {
      setState(() => _startDate = dateOnly(picked));
    }
  }

  Future<void> _pickEndDate() async {
    final currentEnd =
        _startDate.add(Duration(days: (_durationDays - 1).clamp(0, 3650)));
    final picked = await showDatePicker(
      context: context,
      initialDate: currentEnd.isBefore(_startDate) ? _startDate : currentEnd,
      firstDate: _startDate,
      lastDate: _startDate.add(const Duration(days: 3650)),
      helpText: 'Data final da meta',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (picked != null) {
      final days = dateOnly(picked).difference(_startDate).inDays + 1;
      setState(() {
        _durationDays = days.clamp(1, 3650);
        _durationCtrl.text = '$_durationDays';
      });
    }
  }

  Future<void> _pickReminderTime() async {
    TimeOfDay initial = const TimeOfDay(hour: 8, minute: 0);
    if (_reminderTime != null && _reminderTime!.contains(':')) {
      final parts = _reminderTime!.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        initial = TimeOfDay(hour: h, minute: m);
      }
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Horário planejado',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() => _reminderTime = '$hh:$mm');
    }
  }

  Future<void> _addCustomCategory() async {
    final text = _customCategoryCtrl.text.trim();
    if (text.isEmpty) return;
    await widget.store.addCustomCategory(text);
    setState(() {
      _category = text;
      _customCategoryCtrl.clear();
    });
  }

  void _addChecklistItem() {
    final text = _checklistInputCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklist.add(
        GoalChecklistItem(
          id: 'ck_${DateTime.now().microsecondsSinceEpoch}',
          title: text,
        ),
      );
      _checklistInputCtrl.clear();
    });
  }

  double _parseDouble(String raw, double fallback) {
    final clean = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(clean);
    if (parsed == null || parsed <= 0) return fallback;
    return parsed;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_activeWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha pelo menos um dia da semana ativo.'),
        ),
      );
      return;
    }

    final duration = (int.tryParse(_durationCtrl.text.trim()) ?? _durationDays)
        .clamp(1, 3650);
    final sortedDays = _activeWeekdays.toList()..sort();
    final targetVal = _type == GoalType.check
        ? 1.0
        : _parseDouble(_targetCtrl.text, 1.0);
    final stepVal = _type == GoalType.check
        ? 1.0
        : _parseDouble(_stepCtrl.text, 1.0);

    final existing = widget.existingGoal;
    final goal = Goal(
      id: existing?.id ?? widget.store.generateId(),
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category.trim().isEmpty ? 'Pessoal' : _category.trim(),
      iconKey: _iconKey,
      colorValue: _colorValue,
      type: _type,
      targetValue: targetVal,
      unit: _type == GoalType.check ? '' : _unitCtrl.text.trim(),
      valuePrefix: _type == GoalType.check ? '' : _prefixCtrl.text.trim(),
      stepValue: stepVal,
      startDate: _startDate,
      durationDays: duration,
      activeWeekdays: sortedDays,
      priority: _priority,
      reminderTime: _reminderTime,
      checklist: _checklist,
      entries: existing?.entries ?? const {},
      archived: existing?.archived ?? false,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    if (_isEditing) {
      await widget.store.updateGoal(goal);
    } else {
      await widget.store.addGoal(goal);
    }
    if (mounted) Navigator.of(context).pop(goal);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = Color(_colorValue);
    final categories = widget.store.availableCategories;
    final endDate = _startDate.add(
      Duration(days: (_durationDays - 1).clamp(0, 3650)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar meta' : 'Nova meta'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Salvar'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
          children: [
            // Live preview card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      iconForKey(_iconKey),
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _titleCtrl.text.trim().isEmpty
                              ? 'Nome da sua meta'
                              : _titleCtrl.text.trim(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$_category • $_durationDays ${_durationDays == 1 ? "dia" : "dias"} • ${_type.shortLabel}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionTitle('O que é esta meta?'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título da meta *',
                hintText: 'Ex.: Ler 20 páginas por dia, Correr 5 km...',
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Digite o nome da meta.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição / motivação (opcional)',
                hintText: 'Explique o que essa meta significa ou por que é importante...',
              ),
            ),
            const SizedBox(height: 22),
            _SectionTitle('Categoria personalizada'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _category == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customCategoryCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Criar nova categoria...',
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addCustomCategory(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _addCustomCategory,
                  icon: const Icon(Icons.add_rounded),
                  tooltip: 'Adicionar categoria',
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionTitle('Como você quer acompanhar?'),
            const SizedBox(height: 10),
            ...GoalType.values.map((type) {
              final selected = _type == type;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() => _type = type),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.1)
                          : scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? accent : scheme.outlineVariant,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected ? accent : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                type.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                type.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (_type != GoalType.check) ...[
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _type == GoalType.dailyTarget
                            ? 'Configuração da meta diária'
                            : 'Configuração da meta total',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _targetCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: _type == GoalType.dailyTarget
                                    ? 'Alvo/dia'
                                    : 'Alvo total',
                                hintText: 'Ex.: 2000',
                              ),
                              validator: (v) {
                                final parsed = double.tryParse(
                                  (v ?? '').replaceAll(',', '.'),
                                );
                                if (parsed == null || parsed <= 0) {
                                  return 'Valor > 0';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _stepCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Passo (+/-)',
                                hintText: 'Ex.: 250',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _prefixCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Prefixo (opcional)',
                                hintText: 'Ex.: R\$',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _unitCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Unidade (opcional)',
                                hintText: 'ml, min, km, pág...',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            _SectionTitle('Duração e datas'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickDurations.map((d) {
                final selected = _durationDays == d;
                return ChoiceChip(
                  label: Text('$d dias'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _durationDays = d;
                      _durationCtrl.text = '$d';
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _durationCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantidade personalizada de dias',
                suffixText: 'dias',
              ),
              onChanged: (v) {
                final parsed = int.tryParse(v.trim());
                if (parsed != null && parsed >= 1 && parsed <= 3650) {
                  setState(() => _durationDays = parsed);
                }
              },
              validator: (v) {
                final parsed = int.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 1 || parsed > 3650) {
                  return 'Informe entre 1 e 3650 dias.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 17),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Início: ${formatNumericDatePt(_startDate)}',
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickEndDate,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.flag_rounded, size: 17),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Fim: ${formatNumericDatePt(endDate)}',
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionTitle('Dias ativos na semana'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Todos'),
                  onPressed: () =>
                      setState(() => _activeWeekdays = {1, 2, 3, 4, 5, 6, 7}),
                ),
                ActionChip(
                  label: const Text('Dias úteis'),
                  onPressed: () =>
                      setState(() => _activeWeekdays = {1, 2, 3, 4, 5}),
                ),
                ActionChip(
                  label: const Text('Fim de semana'),
                  onPressed: () => setState(() => _activeWeekdays = {6, 7}),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: List.generate(7, (i) {
                final wd = i + 1;
                final active = _activeWeekdays.contains(wd);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          if (active && _activeWeekdays.length > 1) {
                            _activeWeekdays.remove(wd);
                          } else {
                            _activeWeekdays.add(wd);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: active ? accent : scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? accent : scheme.outlineVariant,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            weekdayShortPt(wd),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),
            _SectionTitle('Cor e ícone'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: kGoalColors.map((c) {
                final selected = _colorValue == c.colorValue;
                return InkWell(
                  onTap: () => setState(() => _colorValue = c.colorValue),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: c.color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: scheme.onSurface, width: 3)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: kGoalIcons.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final option = kGoalIcons[index];
                final selected = _iconKey == option.key;
                return InkWell(
                  onTap: () => setState(() => _iconKey = option.key),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.16)
                          : scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? accent : scheme.outlineVariant,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Icon(
                      option.icon,
                      color: selected ? accent : scheme.onSurfaceVariant,
                      size: 22,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            _SectionTitle('Prioridade e horário planejado'),
            const SizedBox(height: 10),
            SegmentedButton<GoalPriority>(
              segments: GoalPriority.values
                  .map(
                    (p) => ButtonSegment<GoalPriority>(
                      value: p,
                      label: Text(p.label),
                    ),
                  )
                  .toList(),
              selected: {_priority},
              onSelectionChanged: (set) {
                setState(() => _priority = set.first);
              },
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(Icons.schedule_rounded, color: accent),
                title: const Text(
                  'Horário ideal (lembrete pessoal)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _reminderTime ?? 'Nenhum horário definido',
                ),
                trailing: _reminderTime == null
                    ? const Icon(Icons.chevron_right_rounded)
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _reminderTime = null),
                      ),
                onTap: _pickReminderTime,
              ),
            ),
            const SizedBox(height: 22),
            _SectionTitle('Checklist / sub-passos diários (opcional)'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _checklistInputCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Ex.: Separar material, Aquecer 5 min...',
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addChecklistItem(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _addChecklistItem,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (_checklist.isNotEmpty) ...[
              const SizedBox(height: 8),
              ..._checklist.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.check_box_outline_blank_rounded,
                        color: accent),
                    title: Text(item.title),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () => setState(() => _checklist.removeAt(idx)),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text(
                _isEditing ? 'Salvar alterações' : 'Criar meta',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.1,
          ),
    );
  }
}
