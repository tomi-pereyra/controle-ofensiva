import 'package:controle_racha/controllers/streak_controller.dart';
import 'package:controle_racha/models/daily_goal_model.dart';
import 'package:controle_racha/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime fakeNow;
  late StorageService storage;
  late StreakController controller;

  Future<StreakController> createController() async {
    storage = StorageService();
    await storage.init();
    final ctrl = StreakController(storage, nowProvider: () => fakeNow);
    await ctrl.initialize();
    return ctrl;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // Sexta-feira, 11 de dezembro de 2026 (DateTime.friday == 5)
    fakeNow = DateTime(2026, 12, 11, 10, 0);
    controller = await createController();
  });

  group('Ofensiva inicial', () {
    test('define ofensiva inicial mantendo check-in de hoje disponível',
        () async {
      await controller.setInitialStreak(10);

      expect(controller.streak, 10);
      expect(controller.isCompletedToday, isFalse);
      expect(controller.unlockedBadgeIds, containsAll(['badge_3', 'badge_7']));
      expect(controller.unlockedBadgeIds, isNot(contains('badge_14')));

      // Recriar o controller no mesmo dia preserva a ofensiva inicial
      final reloaded = await createController();
      expect(reloaded.streak, 10);
      expect(reloaded.isCompletedToday, isFalse);

      // Aumentar manualmente hoje leva para 11
      await reloaded.performCheckIn();
      expect(reloaded.streak, 11);
      expect(reloaded.isCompletedToday, isTrue);
    });

    test('define ofensiva inicial com dia de hoje já contado', () async {
      await controller.setInitialStreak(15, completedToday: true);

      expect(controller.streak, 15);
      expect(controller.isCompletedToday, isTrue);
      expect(
        controller.unlockedBadgeIds,
        containsAll(['badge_3', 'badge_7', 'badge_14']),
      );
    });

    test('permite definir ofensiva inicial como 0', () async {
      await controller.setInitialStreak(5);
      await controller.setInitialStreak(0);

      expect(controller.streak, 0);
      expect(controller.isCompletedToday, isFalse);
      expect(controller.lastCheckInDate, isNull);
    });
  });

  group('Objetivos diários e repetição por dia da semana', () {
    test('filtra objetivos entre todos os dias e dias específicos da semana',
        () async {
      await controller.addDailyGoal(
        title: 'Beber 2L de água',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Academia',
        repeatDays: const [
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        ],
      );
      await controller.addDailyGoal(
        title: 'Corrida de fim de semana',
        repeatDays: const [DateTime.saturday, DateTime.sunday],
      );

      // Hoje é sexta-feira (5)
      expect(controller.allDailyGoals.length, 3);
      expect(controller.todayGoals.map((g) => g.title), [
        'Beber 2L de água',
        'Academia',
      ]);

      expect(controller.allDailyGoals[0].repeatLabel, 'Todos os dias');
      expect(controller.allDailyGoals[1].repeatLabel, 'Seg, Qua, Sex');
      expect(controller.allDailyGoals[2].repeatLabel, 'Fins de semana');

      // Avança para sábado (6)
      fakeNow = DateTime(2026, 12, 12, 9, 0);
      controller.refreshStatus();

      expect(controller.todayGoals.map((g) => g.title), [
        'Beber 2L de água',
        'Corrida de fim de semana',
      ]);
    });

    test('aumenta ofensiva automaticamente ao marcar todos os objetivos de hoje',
        () async {
      await controller.setInitialStreak(2);
      await controller.addDailyGoal(
        title: 'Ler 10 páginas',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Estudar inglês',
        repeatDays: const [DateTime.friday],
      );
      // Objetivo de outro dia não deve impedir o aumento automático de hoje
      await controller.addDailyGoal(
        title: 'Descanso ativo',
        repeatDays: const [DateTime.sunday],
      );

      final firstGoal = controller.todayGoals[0];
      final secondGoal = controller.todayGoals[1];

      final firstResult = await controller.toggleDailyGoal(firstGoal.id);
      expect(firstResult.isCompleted, isTrue);
      expect(firstResult.streakAutoIncremented, isFalse);
      expect(controller.streak, 2);
      expect(controller.isCompletedToday, isFalse);

      final secondResult = await controller.toggleDailyGoal(secondGoal.id);
      expect(secondResult.isCompleted, isTrue);
      expect(secondResult.streakAutoIncremented, isTrue);
      expect(secondResult.newlyUnlockedBadges.map((b) => b.id), ['badge_3']);
      expect(controller.streak, 3);
      expect(controller.isCompletedToday, isTrue);

      // Desmarcar um objetivo logo após o aumento automático reverte o aumento
      final revertResult = await controller.toggleDailyGoal(secondGoal.id);
      expect(revertResult.isCompleted, isFalse);
      expect(revertResult.streakAutoReverted, isTrue);
      expect(controller.streak, 2);
      expect(controller.isCompletedToday, isFalse);
    });

    test(
        'permite aumentar ofensiva manualmente mesmo com objetivos incompletos sem duplicar depois',
        () async {
      await controller.addDailyGoal(
        title: 'Meditar',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Treinar',
        repeatDays: DailyGoalModel.allDays,
      );

      // Marca apenas um objetivo
      await controller.toggleDailyGoal(controller.todayGoals[0].id);
      expect(controller.streak, 0);

      // Aumenta manualmente com o botão
      await controller.performCheckIn();
      expect(controller.streak, 1);
      expect(controller.isCompletedToday, isTrue);

      // Completar o restante depois não duplica a ofensiva do mesmo dia
      final result =
          await controller.toggleDailyGoal(controller.todayGoals[1].id);
      expect(result.streakAutoIncremented, isFalse);
      expect(controller.streak, 1);

      // Desmarcar não reverte check-in feito manualmente
      final uncheckResult =
          await controller.toggleDailyGoal(controller.todayGoals[1].id);
      expect(uncheckResult.streakAutoReverted, isFalse);
      expect(controller.streak, 1);
      expect(controller.isCompletedToday, isTrue);
    });

    test('reinicia marcações dos objetivos ao virar o dia mantendo a ofensiva',
        () async {
      await controller.addDailyGoal(
        title: 'Alongar',
        repeatDays: DailyGoalModel.allDays,
      );

      final goalId = controller.todayGoals.first.id;
      await controller.toggleDailyGoal(goalId);
      expect(controller.streak, 1);
      expect(controller.isGoalCompletedToday(goalId), isTrue);

      // Avança para o dia seguinte
      fakeNow = DateTime(2026, 12, 12, 8, 0);
      controller.refreshStatus();

      expect(controller.streak, 1);
      expect(controller.isCompletedToday, isFalse);
      expect(controller.isGoalCompletedToday(goalId), isFalse);

      // Completar novamente no novo dia eleva para 2
      final nextDayResult = await controller.toggleDailyGoal(goalId);
      expect(nextDayResult.streakAutoIncremented, isTrue);
      expect(controller.streak, 2);
    });

    test('edita e remove objetivos corretamente', () async {
      await controller.addDailyGoal(
        title: 'Caminhar',
        repeatDays: DailyGoalModel.allDays,
      );

      final goal = controller.allDailyGoals.first;
      await controller.toggleDailyGoal(goal.id);
      expect(controller.isGoalCompletedToday(goal.id), isTrue);

      // Edita para um dia que não é hoje (sábado)
      await controller.updateDailyGoal(
        id: goal.id,
        title: 'Caminhar no parque',
        repeatDays: const [DateTime.saturday],
      );

      expect(controller.allDailyGoals.first.title, 'Caminhar no parque');
      expect(controller.todayGoals, isEmpty);
      expect(controller.isGoalCompletedToday(goal.id), isFalse);

      await controller.removeDailyGoal(goal.id);
      expect(controller.allDailyGoals, isEmpty);
    });
  });

  group('Prioridade e ordenação semanal', () {
    test('reordena prioridade global e persiste no armazenamento', () async {
      await controller.addDailyGoal(
        title: 'Primeiro',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Segundo',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Terceiro',
        repeatDays: DailyGoalModel.allDays,
      );

      // Arrasta Terceiro (2) para o topo (0)
      await controller.reorderAllDailyGoals(2, 0);
      expect(
        controller.allDailyGoals.map((g) => g.title),
        ['Terceiro', 'Primeiro', 'Segundo'],
      );

      // Arrasta Terceiro (0) para o final (newIndex = 3 no padrão ReorderableList)
      await controller.reorderAllDailyGoals(0, 3);
      expect(
        controller.allDailyGoals.map((g) => g.title),
        ['Primeiro', 'Segundo', 'Terceiro'],
      );

      // Verifica persistência
      await controller.reorderAllDailyGoals(1, 0);
      final reloaded = await createController();
      expect(
        reloaded.allDailyGoals.map((g) => g.title),
        ['Segundo', 'Primeiro', 'Terceiro'],
      );
    });

    test(
        'reordena objetivos de um dia específico preservando objetivos de outros dias',
        () async {
      await controller.addDailyGoal(
        title: 'Seg A',
        repeatDays: const [DateTime.monday, DateTime.wednesday],
      );
      await controller.addDailyGoal(
        title: 'Ter B',
        repeatDays: const [DateTime.tuesday],
      );
      await controller.addDailyGoal(
        title: 'Seg C',
        repeatDays: const [DateTime.monday],
      );
      await controller.addDailyGoal(
        title: 'Seg D',
        repeatDays: const [DateTime.monday, DateTime.friday],
      );

      // Na segunda: [Seg A, Seg C, Seg D] -> move Seg D (2) para o topo (0)
      await controller.reorderDailyGoalsForWeekday(DateTime.monday, 2, 0);

      expect(
        controller.goalsForWeekday(DateTime.monday).map((g) => g.title),
        ['Seg D', 'Seg A', 'Seg C'],
      );
      // Ter B permanece exatamente no índice 1 global
      expect(controller.allDailyGoals[1].title, 'Ter B');
    });
  });

  group('Histórico de calendário', () {
    test(
        'registra dia com ofensiva concluída e preserva status dos objetivos ao mudar de dia',
        () async {
      await controller.addDailyGoal(
        title: 'Beber água',
        repeatDays: DailyGoalModel.allDays,
      );
      await controller.addDailyGoal(
        title: 'Ler 10 páginas',
        repeatDays: DailyGoalModel.allDays,
      );

      // Marca apenas o primeiro objetivo e faz check-in manual
      await controller.toggleDailyGoal(controller.todayGoals[0].id);
      await controller.performCheckIn();

      final day1 = DateTime(2026, 12, 11);
      expect(controller.isStreakSucceededOn(day1), isTrue);
      expect(controller.succeededDaysInMonth(2026, 12), 1);

      final day1Record = controller.getHistoryForDate(day1);
      expect(day1Record, isNotNull);
      expect(day1Record!.streakSucceeded, isTrue);
      expect(day1Record.goals.length, 2);
      expect(day1Record.goals[0].title, 'Beber água');
      expect(day1Record.goals[0].completed, isTrue);
      expect(day1Record.goals[1].title, 'Ler 10 páginas');
      expect(day1Record.goals[1].completed, isFalse);

      // Avança para o dia seguinte e remove um objetivo
      fakeNow = DateTime(2026, 12, 12, 9, 0);
      controller.refreshStatus();
      await controller.removeDailyGoal(controller.allDailyGoals[1].id);

      // Histórico do dia anterior permanece intacto mesmo após recarregar
      final reloaded = await createController();
      final persistedDay1 = reloaded.getHistoryForDate(day1);
      expect(persistedDay1, isNotNull);
      expect(persistedDay1!.streakSucceeded, isTrue);
      expect(persistedDay1.goals.length, 2);
      expect(persistedDay1.goals[0].completed, isTrue);
      expect(persistedDay1.goals[1].completed, isFalse);

      // Dia atual ainda não concluído
      expect(reloaded.isStreakSucceededOn(DateTime(2026, 12, 12)), isFalse);
    });

    test('preenche dias anteriores no histórico ao definir ofensiva inicial',
        () async {
      await controller.setInitialStreak(3);

      // Hoje é 11/12 (pendente); dias 10, 09 e 08 ficam marcados como concluídos
      expect(controller.isStreakSucceededOn(DateTime(2026, 12, 11)), isFalse);
      expect(controller.isStreakSucceededOn(DateTime(2026, 12, 10)), isTrue);
      expect(controller.isStreakSucceededOn(DateTime(2026, 12, 9)), isTrue);
      expect(controller.isStreakSucceededOn(DateTime(2026, 12, 8)), isTrue);
      expect(controller.isStreakSucceededOn(DateTime(2026, 12, 7)), isFalse);
      expect(controller.succeededDaysInMonth(2026, 12), 3);
    });
  });
}
