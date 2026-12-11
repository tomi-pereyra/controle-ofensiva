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
}
