import 'package:controle_racha/controllers/streak_controller.dart';
import 'package:controle_racha/main.dart';
import 'package:controle_racha/models/daily_goal_model.dart';
import 'package:controle_racha/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpAnimation(
    WidgetTester tester, [
    Duration duration = const Duration(milliseconds: 500),
  ]) async {
    await tester.pump();
    await tester.pump(duration);
  }

  Future<StreakController> setupController(DateTime now) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();
    final controller = StreakController(storage, nowProvider: () => now);
    await controller.initialize();
    return controller;
  }

  testWidgets('permite definir ofensiva inicial pela interface',
      (tester) async {
    setMobileViewport(tester);
    final controller = await setupController(DateTime(2026, 12, 11, 10, 0));

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    expect(find.text('0'), findsOneWidget);
    expect(find.text('Definir ofensiva inicial'), findsOneWidget);

    await tester.tap(find.text('Definir ofensiva inicial'));
    await pumpAnimation(tester);

    await tester.enterText(find.byType(TextFormField), '12');
    await tester.pump();
    await tester.tap(find.text('Salvar Ofensiva'));
    await pumpAnimation(tester);

    expect(controller.streak, 12);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Aumentar Ofensiva'), findsOneWidget);
  });

  testWidgets(
      'marca todos os objetivos de hoje e aumenta a ofensiva automaticamente',
      (tester) async {
    setMobileViewport(tester);
    // Sexta-feira
    final controller = await setupController(DateTime(2026, 12, 11, 10, 0));
    await controller.setInitialStreak(5);
    await controller.addDailyGoal(
      title: 'Beber água',
      repeatDays: DailyGoalModel.allDays,
    );
    await controller.addDailyGoal(
      title: 'Treinar',
      repeatDays: const [DateTime.friday],
    );

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    expect(find.text('Beber água'), findsOneWidget);
    expect(find.text('Treinar'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);

    final checkboxes = find.byType(Checkbox);
    expect(checkboxes, findsNWidgets(2));

    // Marca o primeiro objetivo -> ofensiva permanece 5
    await tester.ensureVisible(checkboxes.at(0));
    await tester.tap(checkboxes.at(0));
    await pumpAnimation(tester, const Duration(milliseconds: 200));
    expect(controller.streak, 5);
    expect(find.text('1/2'), findsOneWidget);

    // Marca o segundo objetivo -> ofensiva cresce automaticamente para 6
    await tester.ensureVisible(checkboxes.at(1));
    await tester.tap(checkboxes.at(1));
    await pumpAnimation(tester, const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));

    expect(controller.streak, 6);
    expect(controller.isCompletedToday, isTrue);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('Concluído por hoje'), findsOneWidget);
  });

  testWidgets(
      'permite aumentar ofensiva pelo botão manual mesmo sem marcar os objetivos',
      (tester) async {
    setMobileViewport(tester);
    final controller = await setupController(DateTime(2026, 12, 11, 10, 0));
    await controller.addDailyGoal(
      title: 'Ler 15 min',
      repeatDays: DailyGoalModel.allDays,
    );

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    await tester.tap(find.text('Aumentar Ofensiva'));
    await pumpAnimation(tester, const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));

    expect(controller.streak, 1);
    expect(controller.isCompletedToday, isTrue);
    expect(find.text('Concluído por hoje'), findsOneWidget);
  });

  testWidgets(
      'cria objetivo para dias específicos da semana e exibe corretamente nos filtros Hoje e Todos',
      (tester) async {
    setMobileViewport(tester);
    // Sexta-feira (weekday = 5)
    final controller = await setupController(DateTime(2026, 12, 11, 10, 0));

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    await tester.tap(find.text('Novo'));
    await pumpAnimation(tester);

    await tester.enterText(find.byType(TextFormField), 'Corrida de domingo');
    await tester.tap(find.text('Dias específicos'));
    await pumpAnimation(tester, const Duration(milliseconds: 300));

    // Padrão vem Seg, Qua, Sex selecionados — vamos desmarcar Seg, Qua, Sex e marcar Dom
    await tester.tap(find.text('Seg'));
    await tester.tap(find.text('Qua'));
    await tester.tap(find.text('Sex'));
    await tester.tap(find.text('Dom'));
    await pumpAnimation(tester, const Duration(milliseconds: 200));

    await tester.tap(find.text('Adicionar Objetivo').last);
    await pumpAnimation(tester);

    expect(controller.allDailyGoals.length, 1);
    expect(controller.allDailyGoals.first.repeatDays, [DateTime.sunday]);
    expect(controller.todayGoals, isEmpty);

    // Na aba Hoje, informa que não há objetivos para Sexta-feira
    expect(find.text('Nenhum objetivo para Sexta-feira'), findsOneWidget);

    // Alterna para Todos e vê o objetivo com indicação de outro dia
    await tester.tap(find.text('Todos (1)'));
    await pumpAnimation(tester, const Duration(milliseconds: 200));
    expect(find.text('Corrida de domingo'), findsOneWidget);
    expect(find.text('Dom • Outro dia'), findsOneWidget);
  });

  testWidgets(
      'aba Semana exibe objetivos ativos e permite arrastar mantendo apertado para ordenar por prioridade',
      (tester) async {
    setMobileViewport(tester);
    final controller = await setupController(DateTime(2026, 12, 12, 10, 0));
    await controller.addDailyGoal(
      title: 'Objetivo A',
      repeatDays: DailyGoalModel.allDays,
    );
    await controller.addDailyGoal(
      title: 'Objetivo B',
      repeatDays: DailyGoalModel.allDays,
    );

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    // Navega para a aba Semana
    await tester.tap(find.text('Semana'));
    await pumpAnimation(tester, const Duration(milliseconds: 200));

    expect(find.text('Semana Ativa'), findsOneWidget);
    expect(find.text('Domingo'), findsOneWidget);
    expect(find.text('Objetivo A'), findsWidgets);
    expect(find.text('Objetivo B'), findsWidgets);

    // Alterna para a lista de Prioridade para testar o gesto de manter apertado e arrastar
    await tester.tap(find.text('Prioridade (2)'));
    await pumpAnimation(tester, const Duration(milliseconds: 200));

    final firstPos = tester.getCenter(find.text('Objetivo A'));
    final secondPos = tester.getCenter(find.text('Objetivo B'));

    // Mantém apertado Objetivo B (kLongPressTimeout) e arrasta para cima de Objetivo A
    final gesture = await tester.startGesture(secondPos);
    await tester.pump(const Duration(milliseconds: 600));
    final totalDeltaY = (firstPos.dy - 40) - secondPos.dy;
    for (var step = 0; step < 5; step++) {
      await gesture.moveBy(Offset(0, totalDeltaY / 5));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await pumpAnimation(tester, const Duration(milliseconds: 400));

    expect(
      controller.allDailyGoals.map((g) => g.title),
      ['Objetivo B', 'Objetivo A'],
    );
  });

  testWidgets(
      'aba Histórico destaca em laranja o número do dia concluído e abre os objetivos ao clicar',
      (tester) async {
    setMobileViewport(tester);
    // Sábado, 12 de dezembro de 2026
    final controller = await setupController(DateTime(2026, 12, 12, 10, 0));
    await controller.addDailyGoal(
      title: 'Estudar Flutter',
      repeatDays: DailyGoalModel.allDays,
    );
    await controller.addDailyGoal(
      title: 'Fazer caminhada',
      repeatDays: DailyGoalModel.allDays,
    );

    // Cumpre apenas o primeiro objetivo e garante a ofensiva manualmente
    await controller.toggleDailyGoal(controller.todayGoals[0].id);
    await controller.performCheckIn();

    await tester.pumpWidget(StreakApp(controller: controller));
    await pumpAnimation(tester, const Duration(milliseconds: 100));

    // Abre a aba Histórico
    await tester.tap(find.text('Histórico'));
    await pumpAnimation(tester, const Duration(milliseconds: 250));

    expect(find.text('Dezembro 2026'), findsOneWidget);

    // Dia 12 (concluído) deve exibir o número na cor laranja (#FF5400)
    final day12Cell = find.byKey(const ValueKey('calendar_day_2026_12_12'));
    expect(day12Cell, findsOneWidget);
    final day12Text = tester.widget<Text>(
      find.descendant(of: day12Cell, matching: find.text('12')),
    );
    expect(day12Text.style?.color, const Color(0xFFFF5400));

    // Dia 10 (não concluído) não deve estar em laranja
    final day10Cell = find.byKey(const ValueKey('calendar_day_2026_12_10'));
    final day10Text = tester.widget<Text>(
      find.descendant(of: day10Cell, matching: find.text('10')),
    );
    expect(day10Text.style?.color, isNot(const Color(0xFFFF5400)));

    // Clica no dia 12 e confere os objetivos e status de cumprimento
    await tester.tap(day12Cell);
    await pumpAnimation(tester);

    expect(find.text('Ofensiva concluída neste dia'), findsOneWidget);
    expect(find.text('Estudar Flutter'), findsOneWidget);
    expect(find.text('Fazer caminhada'), findsOneWidget);
    expect(find.text('Cumprido'), findsOneWidget);
    expect(find.text('Não cumprido'), findsOneWidget);
  });
}
