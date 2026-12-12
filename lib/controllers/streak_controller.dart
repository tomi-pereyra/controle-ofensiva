import 'package:flutter/material.dart';
import '../models/badge_model.dart';
import '../models/daily_goal_model.dart';
import '../models/day_history_model.dart';
import '../models/reward_model.dart';
import '../services/storage_service.dart';

class GoalToggleResult {
  final bool isCompleted;
  final bool streakAutoIncremented;
  final bool streakAutoReverted;
  final List<BadgeModel> newlyUnlockedBadges;

  const GoalToggleResult({
    required this.isCompleted,
    this.streakAutoIncremented = false,
    this.streakAutoReverted = false,
    this.newlyUnlockedBadges = const [],
  });
}

class StreakController extends ChangeNotifier {
  final StorageService _storage;
  final DateTime Function() _now;

  int _streak = 0;
  DateTime? _lastCheckInDate;
  bool _isCompletedToday = false;
  bool _autoCompletedToday = false;
  List<RewardModel> _customRewards = [];
  Set<String> _unlockedBadgeIds = {};
  List<DailyGoalModel> _dailyGoals = [];
  Set<String> _completedGoalIdsToday = {};
  DateTime? _completedGoalsDate;
  Map<String, DayHistoryRecord> _historyByDate = {};
  int _idCounter = 0;

  StreakController(
    this._storage, {
    DateTime Function()? nowProvider,
  }) : _now = nowProvider ?? DateTime.now;

  int get streak => _streak;
  bool get isCompletedToday => _isCompletedToday;
  bool get autoCompletedToday => _autoCompletedToday;
  DateTime? get lastCheckInDate => _lastCheckInDate;
  DateTime get currentDate => _normalizeDate(_now());
  List<RewardModel> get customRewards => List.unmodifiable(_customRewards);
  Set<String> get unlockedBadgeIds => Set.unmodifiable(_unlockedBadgeIds);
  List<DailyGoalModel> get allDailyGoals => List.unmodifiable(_dailyGoals);
  List<DailyGoalModel> get todayGoals => goalsForWeekday(currentDate.weekday);
  Set<String> get completedGoalIdsToday =>
      Set.unmodifiable(_completedGoalIdsToday);
  Map<String, DayHistoryRecord> get historyByDate =>
      Map.unmodifiable(_historyByDate);

  List<DailyGoalModel> goalsForWeekday(int weekday) =>
      _dailyGoals.where((goal) => goal.isScheduledForWeekday(weekday)).toList();

  bool isGoalCompletedToday(String goalId) =>
      _completedGoalIdsToday.contains(goalId);

  int get completedTodayGoalsCount =>
      todayGoals.where((goal) => _completedGoalIdsToday.contains(goal.id)).length;

  bool get areAllTodayGoalsCompleted {
    final goals = todayGoals;
    return goals.isNotEmpty &&
        goals.every((goal) => _completedGoalIdsToday.contains(goal.id));
  }

  /// Verifica se a ofensiva foi cumprida com sucesso em uma data específica
  bool isStreakSucceededOn(DateTime date) {
    final normalized = _normalizeDate(date);
    if (normalized == currentDate) {
      return _isCompletedToday;
    }
    final key = DayHistoryRecord.formatDateKey(normalized);
    return _historyByDate[key]?.streakSucceeded ?? false;
  }

  /// Retorna o registro de histórico salvo para uma data específica.
  /// Para o dia atual, retorna sempre o estado ao vivo.
  DayHistoryRecord? getHistoryForDate(DateTime date) {
    final normalized = _normalizeDate(date);
    final key = DayHistoryRecord.formatDateKey(normalized);
    if (normalized == currentDate) {
      return _buildTodayHistoryRecord(normalized);
    }
    return _historyByDate[key];
  }

  /// Conta quantos dias de um mês tiveram ofensiva concluída
  int succeededDaysInMonth(int year, int month) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    var count = 0;
    for (var day = 1; day <= daysInMonth; day++) {
      if (isStreakSucceededOn(DateTime(year, month, day))) {
        count++;
      }
    }
    return count;
  }

  String _generateId() {
    _idCounter++;
    return '${_now().microsecondsSinceEpoch}_$_idCounter';
  }

  DayHistoryRecord _buildTodayHistoryRecord(DateTime today) {
    final key = DayHistoryRecord.formatDateKey(today);
    final goals = _dailyGoals
        .where((goal) => goal.isScheduledForDate(today))
        .map(
          (goal) => GoalHistoryEntry(
            goalId: goal.id,
            title: goal.title,
            completed: _completedGoalIdsToday.contains(goal.id),
          ),
        )
        .toList();

    return DayHistoryRecord(
      dateKey: key,
      streakSucceeded: _isCompletedToday,
      goals: goals,
    );
  }

  Future<void> _syncTodayHistory() async {
    final today = currentDate;
    final record = _buildTodayHistoryRecord(today);
    _historyByDate[record.dateKey] = record;
    await _storage.saveDayHistory(_historyByDate);
  }

  void _backfillStreakHistory({
    required DateTime endDate,
    required int daysCount,
  }) {
    final limit = daysCount.clamp(0, 365);
    for (var i = 0; i < limit; i++) {
      final date = endDate.subtract(Duration(days: i));
      final key = DayHistoryRecord.formatDateKey(date);
      final existing = _historyByDate[key];
      if (existing == null) {
        _historyByDate[key] = DayHistoryRecord(
          dateKey: key,
          streakSucceeded: true,
          goals: const [],
        );
      } else if (!existing.streakSucceeded) {
        _historyByDate[key] = existing.copyWith(streakSucceeded: true);
      }
    }
  }

  /// Inicializa o controlador carregando os dados e validando o estado da ofensiva
  Future<void> initialize() async {
    _streak = _storage.getStreak();
    _lastCheckInDate = _storage.getLastCheckInDate();
    _unlockedBadgeIds = _storage.getUnlockedBadges().toSet();
    _customRewards = _storage.getRewards();
    _dailyGoals = _storage.getDailyGoals();
    _completedGoalIdsToday = _storage.getCompletedGoalIds().toSet();
    _completedGoalsDate = _storage.getCompletedGoalsDate();
    _autoCompletedToday = _storage.getAutoCompletedToday();
    _historyByDate = _storage.getDayHistory();

    _validateStreakStatus();

    // Migração suave: se já havia ofensiva salva antes da criação do calendário
    if (_historyByDate.isEmpty && _streak > 0 && _lastCheckInDate != null) {
      _backfillStreakHistory(
        endDate: _normalizeDate(_lastCheckInDate!),
        daysCount: _streak,
      );
    }

    await _syncTodayHistory();
    notifyListeners();
  }

  /// Normaliza uma data para o início do dia (00:00:00) no fuso local
  DateTime _normalizeDate(DateTime dateTime) {
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  /// Lógica de Reinício e Validação de Datas da Ofensiva e dos Objetivos Diários
  void _validateStreakStatus() {
    final today = _normalizeDate(_now());

    // Reinicia os objetivos marcados quando o dia muda
    if (_completedGoalsDate == null ||
        _normalizeDate(_completedGoalsDate!) != today) {
      if (_completedGoalIdsToday.isNotEmpty) {
        _completedGoalIdsToday.clear();
        _storage.saveCompletedGoalIds([]);
      }
      if (_autoCompletedToday) {
        _autoCompletedToday = false;
        _storage.saveAutoCompletedToday(false);
      }
      _completedGoalsDate = today;
      _storage.saveCompletedGoalsDate(today);
    }

    if (_lastCheckInDate == null) {
      _isCompletedToday = false;
      _autoCompletedToday = false;
      _streak = 0;
      _storage.saveStreak(0);
      _storage.saveAutoCompletedToday(false);
      return;
    }

    final last = _normalizeDate(_lastCheckInDate!);
    final differenceInDays = today.difference(last).inDays;

    if (differenceInDays == 0) {
      // Já registrado hoje
      _isCompletedToday = true;
    } else if (differenceInDays == 1) {
      // Registrado ontem: a ofensiva continua ativa aguardando o registro de hoje
      _isCompletedToday = false;
      if (_autoCompletedToday) {
        _autoCompletedToday = false;
        _storage.saveAutoCompletedToday(false);
      }
    } else if (differenceInDays > 1) {
      // Passou mais de 1 dia: quebra da sequência, reinicia para 0
      _streak = 0;
      _isCompletedToday = false;
      _autoCompletedToday = false;
      _storage.saveStreak(0);
      _storage.saveAutoCompletedToday(false);
    } else {
      // Relógio do dispositivo recuado
      _isCompletedToday = true;
    }
  }

  /// Define a ofensiva inicial (ou ajusta a contagem atual).
  /// Por padrão, [completedToday] é false para manter a ofensiva pronta para o check-in de hoje.
  Future<void> setInitialStreak(
    int initialStreak, {
    bool completedToday = false,
  }) async {
    final sanitized = initialStreak.clamp(0, 999999);
    final today = _normalizeDate(_now());

    _streak = sanitized;
    _autoCompletedToday = false;

    if (sanitized == 0) {
      _isCompletedToday = false;
      _lastCheckInDate = null;
      await _storage.saveStreak(0);
      await _storage.clearLastCheckInDate();
      await _storage.saveAutoCompletedToday(false);
    } else if (completedToday) {
      _isCompletedToday = true;
      _lastCheckInDate = today;
      await _storage.saveStreak(_streak);
      await _storage.saveLastCheckInDate(today);
      await _storage.saveAutoCompletedToday(false);
      if (sanitized > 1) {
        _backfillStreakHistory(
          endDate: today.subtract(const Duration(days: 1)),
          daysCount: sanitized - 1,
        );
      }
    } else {
      // Marca o último registro como ontem para preservar a ofensiva inicial
      // e ainda permitir aumentá-la hoje (+1).
      final yesterday = today.subtract(const Duration(days: 1));
      _isCompletedToday = false;
      _lastCheckInDate = yesterday;
      await _storage.saveStreak(_streak);
      await _storage.saveLastCheckInDate(yesterday);
      await _storage.saveAutoCompletedToday(false);
      _backfillStreakHistory(
        endDate: yesterday,
        daysCount: sanitized,
      );
    }

    // Sincroniza insígnias já alcançadas com a ofensiva informada
    var badgesUpdated = false;
    for (final badge in BadgeModel.defaultBadges) {
      if (_streak >= badge.requiredDays &&
          !_unlockedBadgeIds.contains(badge.id)) {
        _unlockedBadgeIds.add(badge.id);
        badgesUpdated = true;
      }
    }
    if (badgesUpdated) {
      await _storage.saveUnlockedBadges(_unlockedBadgeIds.toList());
    }

    await _syncTodayHistory();
    notifyListeners();
  }

  /// Executa o Check-in Diário (manual ou automático via objetivos)
  /// Retorna a lista de insígnias recém-desbloqueadas para celebrar na UI
  Future<List<BadgeModel>> performCheckIn({bool isAuto = false}) async {
    _validateStreakStatus();

    if (_isCompletedToday) {
      return [];
    }

    final today = _normalizeDate(_now());
    _streak++;
    _lastCheckInDate = today;
    _isCompletedToday = true;
    _autoCompletedToday = isAuto;

    // Salvar estado principal
    await _storage.saveStreak(_streak);
    await _storage.saveLastCheckInDate(today);
    await _storage.saveAutoCompletedToday(_autoCompletedToday);

    // Verificar desbloqueio de insígnias predefinidas
    final newlyUnlocked = <BadgeModel>[];
    for (final badge in BadgeModel.defaultBadges) {
      if (_streak >= badge.requiredDays && !_unlockedBadgeIds.contains(badge.id)) {
        _unlockedBadgeIds.add(badge.id);
        newlyUnlocked.add(badge);
      }
    }

    if (newlyUnlocked.isNotEmpty) {
      await _storage.saveUnlockedBadges(_unlockedBadgeIds.toList());
    }

    await _syncTodayHistory();
    notifyListeners();
    return newlyUnlocked;
  }

  /// Adiciona um novo objetivo diário (todos os dias ou dias específicos da semana)
  Future<void> addDailyGoal({
    required String title,
    required List<int> repeatDays,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    final goal = DailyGoalModel(
      id: _generateId(),
      title: trimmed,
      repeatDays: repeatDays,
    );

    _dailyGoals.add(goal);
    await _storage.saveDailyGoals(_dailyGoals);
    await _syncTodayHistory();
    notifyListeners();
  }

  /// Atualiza um objetivo diário existente
  Future<void> updateDailyGoal({
    required String id,
    required String title,
    required List<int> repeatDays,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    final index = _dailyGoals.indexWhere((g) => g.id == id);
    if (index == -1) return;

    final updated = _dailyGoals[index].copyWith(
      title: trimmed,
      repeatDays: repeatDays,
    );
    _dailyGoals[index] = updated;
    await _storage.saveDailyGoals(_dailyGoals);

    // Se o objetivo deixou de ser agendado para hoje, remove do conjunto de concluídos de hoje
    if (!updated.isScheduledForDate(currentDate) &&
        _completedGoalIdsToday.remove(id)) {
      await _storage.saveCompletedGoalIds(_completedGoalIdsToday.toList());
    }

    await _syncTodayHistory();
    notifyListeners();
  }

  /// Remove um objetivo diário
  Future<void> removeDailyGoal(String id) async {
    _dailyGoals.removeWhere((g) => g.id == id);
    final removedCompleted = _completedGoalIdsToday.remove(id);

    await _storage.saveDailyGoals(_dailyGoals);
    if (removedCompleted) {
      await _storage.saveCompletedGoalIds(_completedGoalIdsToday.toList());
    }

    await _syncTodayHistory();
    notifyListeners();
  }

  /// Reordena a prioridade global de todos os objetivos diários
  Future<void> reorderAllDailyGoals(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _dailyGoals.length) return;
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 ||
        newIndex >= _dailyGoals.length ||
        oldIndex == newIndex) {
      return;
    }

    final moved = _dailyGoals.removeAt(oldIndex);
    _dailyGoals.insert(newIndex, moved);

    await _storage.saveDailyGoals(_dailyGoals);
    await _syncTodayHistory();
    notifyListeners();
  }

  /// Reordena a prioridade dos objetivos ativos em um dia específico da semana,
  /// preservando a posição relativa dos objetivos de outros dias.
  Future<void> reorderDailyGoalsForWeekday(
    int weekday,
    int oldIndex,
    int newIndex,
  ) async {
    final matchingIndices = <int>[];
    for (var i = 0; i < _dailyGoals.length; i++) {
      if (_dailyGoals[i].isScheduledForWeekday(weekday)) {
        matchingIndices.add(i);
      }
    }

    if (oldIndex < 0 || oldIndex >= matchingIndices.length) return;
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 ||
        newIndex >= matchingIndices.length ||
        oldIndex == newIndex) {
      return;
    }

    final subset = [for (final idx in matchingIndices) _dailyGoals[idx]];
    final moved = subset.removeAt(oldIndex);
    subset.insert(newIndex, moved);

    for (var i = 0; i < matchingIndices.length; i++) {
      _dailyGoals[matchingIndices[i]] = subset[i];
    }

    await _storage.saveDailyGoals(_dailyGoals);
    await _syncTodayHistory();
    notifyListeners();
  }

  /// Marca ou desmarca um objetivo de hoje.
  /// Quando todos os objetivos de hoje são marcados, a ofensiva aumenta automaticamente.
  /// Se um objetivo for desmarcado após um aumento automático no mesmo dia, o aumento é revertido.
  Future<GoalToggleResult> toggleDailyGoal(String goalId) async {
    _validateStreakStatus();

    final isScheduledToday = todayGoals.any((g) => g.id == goalId);
    if (!isScheduledToday) {
      return const GoalToggleResult(isCompleted: false);
    }

    final today = _normalizeDate(_now());
    final bool nowCompleted;
    if (_completedGoalIdsToday.contains(goalId)) {
      _completedGoalIdsToday.remove(goalId);
      nowCompleted = false;
    } else {
      _completedGoalIdsToday.add(goalId);
      nowCompleted = true;
    }

    _completedGoalsDate = today;
    await _storage.saveCompletedGoalIds(_completedGoalIdsToday.toList());
    await _storage.saveCompletedGoalsDate(today);

    if (nowCompleted && areAllTodayGoalsCompleted && !_isCompletedToday) {
      final newlyUnlocked = await performCheckIn(isAuto: true);
      return GoalToggleResult(
        isCompleted: true,
        streakAutoIncremented: true,
        newlyUnlockedBadges: newlyUnlocked,
      );
    }

    if (!nowCompleted &&
        !areAllTodayGoalsCompleted &&
        _isCompletedToday &&
        _autoCompletedToday) {
      await undoTodayCheckIn();
      return const GoalToggleResult(
        isCompleted: false,
        streakAutoReverted: true,
      );
    }

    await _syncTodayHistory();
    notifyListeners();
    return GoalToggleResult(isCompleted: nowCompleted);
  }

  /// Adicionar nova recompensa personalizada
  Future<void> addCustomReward({
    required String title,
    required int targetDays,
    required IconData icon,
  }) async {
    final newReward = RewardModel(
      id: _generateId(),
      title: title,
      targetDays: targetDays,
      iconCodePoint: icon.codePoint,
      iconFontFamily: icon.fontFamily,
      iconFontPackage: icon.fontPackage,
    );

    _customRewards.add(newReward);
    // Ordena do menor alvo para o maior
    _customRewards.sort((a, b) => a.targetDays.compareTo(b.targetDays));

    await _storage.saveRewards(_customRewards);
    notifyListeners();
  }

  /// Remover uma recompensa personalizada
  Future<void> removeCustomReward(String id) async {
    _customRewards.removeWhere((r) => r.id == id);
    await _storage.saveRewards(_customRewards);
    notifyListeners();
  }

  /// Força revalidação (por exemplo, quando o app volta do background)
  void refreshStatus() {
    _validateStreakStatus();
    final today = currentDate;
    final record = _buildTodayHistoryRecord(today);
    _historyByDate[record.dateKey] = record;
    _storage.saveDayHistory(_historyByDate);
    notifyListeners();
  }

  /// Desfaz o check-in realizado hoje (caso tenha clicado sem querer)
  Future<void> undoTodayCheckIn() async {
    if (!_isCompletedToday) return;

    _streak = (_streak - 1).clamp(0, 999999);
    _isCompletedToday = false;
    _autoCompletedToday = false;

    if (_streak > 0) {
      // Volta o último registro para ontem para que a ofensiva continue viva
      final yesterday =
          _normalizeDate(_now().subtract(const Duration(days: 1)));
      _lastCheckInDate = yesterday;
      await _storage.saveLastCheckInDate(yesterday);
    } else {
      _lastCheckInDate = null;
      await _storage.clearLastCheckInDate();
    }

    await _storage.saveStreak(_streak);
    await _storage.saveAutoCompletedToday(false);
    await _syncTodayHistory();
    notifyListeners();
  }

  /// Reinicia a ofensiva manualmente para 0
  Future<void> resetStreak() async {
    _streak = 0;
    _lastCheckInDate = null;
    _isCompletedToday = false;
    _autoCompletedToday = false;

    await _storage.saveStreak(0);
    await _storage.clearLastCheckInDate();
    await _storage.saveAutoCompletedToday(false);
    await _syncTodayHistory();
    notifyListeners();
  }
}
