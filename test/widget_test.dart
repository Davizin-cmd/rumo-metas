import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rumo_metas/main.dart';
import 'package:rumo_metas/models/goal.dart';
import 'package:rumo_metas/state/goals_store.dart';
import 'package:rumo_metas/utils/date_utils_pt.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Goal serialization, progress and streak calculation', () {
    final start = DateTime(2026, 12, 1);
    final goal = Goal(
      id: 'g1',
      title: 'Ler todos os dias',
      description: 'Criar hábito de leitura',
      category: 'Leitura',
      iconKey: 'book',
      colorValue: 0xFF6366F1,
      type: GoalType.dailyTarget,
      targetValue: 20,
      unit: 'páginas',
      stepValue: 5,
      startDate: start,
      durationDays: 10,
      entries: {
        toDateKey(DateTime(2026, 12, 1)): DailyEntry(
          dateKey: toDateKey(DateTime(2026, 12, 1)),
          completed: true,
          value: 25,
          note: 'Capítulo 1',
        ),
        toDateKey(DateTime(2026, 12, 2)): DailyEntry(
          dateKey: toDateKey(DateTime(2026, 12, 2)),
          completed: true,
          value: 20,
        ),
        toDateKey(DateTime(2026, 12, 3)): DailyEntry(
          dateKey: toDateKey(DateTime(2026, 12, 3)),
          completed: false,
          value: 10,
        ),
      },
      createdAt: start,
    );

    final decoded = Goal.fromJson(goal.toJson());
    expect(decoded.title, 'Ler todos os dias');
    expect(decoded.completedScheduledDaysCount, 2);
    expect(decoded.bestStreak, 2);
    expect(decoded.currentStreak(DateTime(2026, 12, 3)), 2);
    expect(decoded.progressRatioOn(toDateKey(DateTime(2026, 12, 3))), 0.5);
  });

  test('GoalsStore backup export and import round-trip', () async {
    final store = GoalsStore();
    await store.load();
    final initialCount = store.allGoals.length;
    expect(initialCount, 3);

    final json = store.exportBackupJson();
    await store.clearAllGoals();
    expect(store.allGoals.isEmpty, isTrue);

    final restored = await store.importBackupJson(json);
    expect(restored, initialCount);
    expect(store.allGoals.length, initialCount);
  });

  testWidgets('All tabs and forms render cleanly on 360x800 screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = GoalsStore();
    await store.load();

    await tester.pumpWidget(RumoApp(initialStore: store));
    await tester.pumpAndSettle();

    // Hoje tab
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Caminhada de 30 min'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Beber 2L de água'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Beber 2L de água'), findsOneWidget);

    // Open log entry sheet
    await tester.tap(find.byTooltip('Atualizar manualmente').first);
    await tester.pumpAndSettle();
    expect(find.text('Salvar'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    // Open GoalDetailScreen
    final todayList = find.byType(CustomScrollView);
    final walkTitle = find.descendant(
      of: todayList,
      matching: find.text('Caminhada de 30 min'),
    );
    await tester.ensureVisible(walkTitle);
    await tester.pumpAndSettle();
    await tester.tap(walkTitle);
    await tester.pumpAndSettle();
    expect(find.text('Detalhes da meta'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open New Goal form and test creating a custom goal
    await tester.tap(find.text('Nova meta'));
    await tester.pumpAndSettle();
    expect(find.text('O que é esta meta?'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Estudar Flutter',
    );
    await tester.tap(find.text('Salvar').first);
    await tester.pumpAndSettle();
    expect(find.text('Estudar Flutter'), findsOneWidget);

    // Calendário tab
    await tester.tap(find.text('Calendário').last);
    await tester.pumpAndSettle();
    expect(find.text('Todas as metas'), findsOneWidget);

    // Progresso tab
    await tester.tap(find.text('Progresso').last);
    await tester.pumpAndSettle();
    expect(find.text('Desempenho nos últimos 7 dias'), findsOneWidget);

    // Ajustes tab
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    expect(find.text('Seu perfil'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Exportar backup (JSON)'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
