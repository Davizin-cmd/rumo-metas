import 'package:material_ui/material_ui.dart';

class GoalIconOption {
  const GoalIconOption(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

const List<GoalIconOption> kGoalIcons = [
  GoalIconOption('flag', 'Meta', Icons.flag_rounded),
  GoalIconOption('water', 'Água', Icons.water_drop_rounded),
  GoalIconOption('fitness', 'Treino', Icons.fitness_center_rounded),
  GoalIconOption('run', 'Corrida', Icons.directions_run_rounded),
  GoalIconOption('book', 'Leitura', Icons.menu_book_rounded),
  GoalIconOption('study', 'Estudo', Icons.school_rounded),
  GoalIconOption('savings', 'Dinheiro', Icons.savings_rounded),
  GoalIconOption('meditate', 'Mente', Icons.self_improvement_rounded),
  GoalIconOption('sleep', 'Sono', Icons.bedtime_rounded),
  GoalIconOption('food', 'Nutrição', Icons.restaurant_rounded),
  GoalIconOption('code', 'Código', Icons.code_rounded),
  GoalIconOption('work', 'Foco', Icons.work_rounded),
  GoalIconOption('heart', 'Saúde', Icons.favorite_rounded),
  GoalIconOption('star', 'Hábito', Icons.star_rounded),
  GoalIconOption('brush', 'Arte', Icons.brush_rounded),
  GoalIconOption('music', 'Música', Icons.music_note_rounded),
  GoalIconOption('language', 'Idiomas', Icons.translate_rounded),
  GoalIconOption('journal', 'Diário', Icons.edit_note_rounded),
  GoalIconOption('bike', 'Bike', Icons.pedal_bike_rounded),
  GoalIconOption('no_sugar', 'Controle', Icons.block_rounded),
  GoalIconOption('sun', 'Manhã', Icons.wb_sunny_rounded),
  GoalIconOption('home', 'Casa', Icons.home_rounded),
  GoalIconOption('people', 'Família', Icons.groups_rounded),
  GoalIconOption('bolt', 'Energia', Icons.bolt_rounded),
];

IconData iconForKey(String key) {
  for (final option in kGoalIcons) {
    if (option.key == key) return option.icon;
  }
  return Icons.flag_rounded;
}

class GoalColorOption {
  const GoalColorOption(this.name, this.colorValue);
  final String name;
  final int colorValue;
  Color get color => Color(colorValue);
}

const List<GoalColorOption> kGoalColors = [
  GoalColorOption('Esmeralda', 0xFF10B981),
  GoalColorOption('Oceano', 0xFF0EA5E9),
  GoalColorOption('Índigo', 0xFF6366F1),
  GoalColorOption('Violeta', 0xFF8B5CF6),
  GoalColorOption('Terracota', 0xFFEA580C),
  GoalColorOption('Âmbar', 0xFFD97706),
  GoalColorOption('Rosa', 0xFFE11D48),
  GoalColorOption('Petróleo', 0xFF0D9488),
  GoalColorOption('Cobalto', 0xFF2563EB),
  GoalColorOption('Grafite', 0xFF475569),
];

const List<String> kDefaultCategories = [
  'Saúde',
  'Fitness',
  'Estudos',
  'Finanças',
  'Hábitos',
  'Trabalho',
  'Bem-estar',
  'Leitura',
  'Projetos',
  'Pessoal',
];

class GoalTemplate {
  const GoalTemplate({
    required this.title,
    required this.description,
    required this.category,
    required this.iconKey,
    required this.colorValue,
    required this.typeKey,
    required this.targetValue,
    required this.unit,
    required this.stepValue,
    required this.durationDays,
    this.valuePrefix = '',
  });

  final String title;
  final String description;
  final String category;
  final String iconKey;
  final int colorValue;
  final String typeKey;
  final double targetValue;
  final String unit;
  final String valuePrefix;
  final double stepValue;
  final int durationDays;
}

const List<GoalTemplate> kQuickTemplates = [
  GoalTemplate(
    title: 'Beber água todos os dias',
    description: 'Manter boa hidratação ao longo do dia.',
    category: 'Saúde',
    iconKey: 'water',
    colorValue: 0xFF0EA5E9,
    typeKey: 'dailyTarget',
    targetValue: 2000,
    unit: 'ml',
    stepValue: 250,
    durationDays: 30,
  ),
  GoalTemplate(
    title: 'Ler 20 páginas',
    description: 'Criar o hábito constante da leitura antes de dormir.',
    category: 'Leitura',
    iconKey: 'book',
    colorValue: 0xFF6366F1,
    typeKey: 'dailyTarget',
    targetValue: 20,
    unit: 'páginas',
    stepValue: 5,
    durationDays: 21,
  ),
  GoalTemplate(
    title: 'Caminhar ou treinar',
    description: 'Pelo menos 30 minutos de movimento corporal.',
    category: 'Fitness',
    iconKey: 'run',
    colorValue: 0xFF10B981,
    typeKey: 'check',
    targetValue: 1,
    unit: '',
    stepValue: 1,
    durationDays: 30,
  ),
  GoalTemplate(
    title: 'Guardar dinheiro',
    description: 'Reserva pessoal construída aos poucos.',
    category: 'Finanças',
    iconKey: 'savings',
    colorValue: 0xFFD97706,
    typeKey: 'cumulative',
    targetValue: 1000,
    unit: '',
    valuePrefix: 'R\$',
    stepValue: 50,
    durationDays: 60,
  ),
];
