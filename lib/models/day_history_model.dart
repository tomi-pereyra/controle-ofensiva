class GoalHistoryEntry {
  final String goalId;
  final String title;
  final bool completed;

  const GoalHistoryEntry({
    required this.goalId,
    required this.title,
    required this.completed,
  });

  Map<String, dynamic> toMap() {
    return {
      'goalId': goalId,
      'title': title,
      'completed': completed,
    };
  }

  factory GoalHistoryEntry.fromMap(Map<String, dynamic> map) {
    return GoalHistoryEntry(
      goalId: map['goalId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      completed: map['completed'] as bool? ?? false,
    );
  }
}

class DayHistoryRecord {
  /// Chave da data no formato YYYY-MM-DD
  final String dateKey;

  /// Indica se a ofensiva foi concluída com sucesso nesse dia
  final bool streakSucceeded;

  /// Snapshot dos objetivos daquele dia e se cada um foi cumprido
  final List<GoalHistoryEntry> goals;

  const DayHistoryRecord({
    required this.dateKey,
    required this.streakSucceeded,
    required this.goals,
  });

  static String formatDateKey(DateTime date) {
    return "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  DayHistoryRecord copyWith({
    String? dateKey,
    bool? streakSucceeded,
    List<GoalHistoryEntry>? goals,
  }) {
    return DayHistoryRecord(
      dateKey: dateKey ?? this.dateKey,
      streakSucceeded: streakSucceeded ?? this.streakSucceeded,
      goals: goals ?? this.goals,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateKey': dateKey,
      'streakSucceeded': streakSucceeded,
      'goals': goals.map((g) => g.toMap()).toList(),
    };
  }

  factory DayHistoryRecord.fromMap(Map<String, dynamic> map) {
    final rawGoals = map['goals'];
    final parsedGoals = rawGoals is List
        ? rawGoals
            .whereType<Map>()
            .map(
              (item) =>
                  GoalHistoryEntry.fromMap(Map<String, dynamic>.from(item)),
            )
            .toList()
        : <GoalHistoryEntry>[];

    return DayHistoryRecord(
      dateKey: map['dateKey'] as String? ?? '',
      streakSucceeded: map['streakSucceeded'] as bool? ?? false,
      goals: parsedGoals,
    );
  }
}
