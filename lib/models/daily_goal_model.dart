class DailyGoalModel {
  final String id;
  final String title;

  /// Dias da semana em que o objetivo se repete, seguindo [DateTime.weekday]:
  /// 1 = Segunda, 2 = Terça, 3 = Quarta, 4 = Quinta, 5 = Sexta, 6 = Sábado, 7 = Domingo.
  final List<int> repeatDays;

  static const List<int> allDays = [
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
    DateTime.saturday,
    DateTime.sunday,
  ];

  /// Ordem de exibição para o seletor de dias (Domingo a Sábado).
  static const List<int> displayOrderDays = [
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
    DateTime.saturday,
  ];

  static const Map<int, String> weekdayShortLabels = {
    DateTime.monday: 'Seg',
    DateTime.tuesday: 'Ter',
    DateTime.wednesday: 'Qua',
    DateTime.thursday: 'Qui',
    DateTime.friday: 'Sex',
    DateTime.saturday: 'Sáb',
    DateTime.sunday: 'Dom',
  };

  static const Map<int, String> weekdayFullLabels = {
    DateTime.monday: 'Segunda-feira',
    DateTime.tuesday: 'Terça-feira',
    DateTime.wednesday: 'Quarta-feira',
    DateTime.thursday: 'Quinta-feira',
    DateTime.friday: 'Sexta-feira',
    DateTime.saturday: 'Sábado',
    DateTime.sunday: 'Domingo',
  };

  DailyGoalModel({
    required this.id,
    required this.title,
    required List<int> repeatDays,
  }) : repeatDays = _sanitizeDays(repeatDays);

  static List<int> _sanitizeDays(List<int> days) {
    final cleaned = days.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();
    return cleaned.isEmpty ? List<int>.from(allDays) : cleaned;
  }

  bool get isEveryDay => repeatDays.length == 7;

  bool isScheduledForWeekday(int weekday) => repeatDays.contains(weekday);

  bool isScheduledForDate(DateTime date) => isScheduledForWeekday(date.weekday);

  String get repeatLabel {
    if (isEveryDay) {
      return 'Todos os dias';
    }
    final daySet = repeatDays.toSet();
    if (daySet.length == 5 &&
        daySet.containsAll(const [
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
          DateTime.friday,
        ])) {
      return 'Seg a Sex';
    }
    if (daySet.length == 2 &&
        daySet.containsAll(const [DateTime.saturday, DateTime.sunday])) {
      return 'Fins de semana';
    }
    return allDays
        .where(daySet.contains)
        .map((day) => weekdayShortLabels[day]!)
        .join(', ');
  }

  DailyGoalModel copyWith({
    String? id,
    String? title,
    List<int>? repeatDays,
  }) {
    return DailyGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      repeatDays: repeatDays ?? this.repeatDays,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'repeatDays': repeatDays,
    };
  }

  factory DailyGoalModel.fromMap(Map<String, dynamic> map) {
    final rawDays = map['repeatDays'];
    final parsedDays = rawDays is List
        ? rawDays.whereType<num>().map((d) => d.toInt()).toList()
        : List<int>.from(allDays);

    return DailyGoalModel(
      id: map['id'] as String,
      title: map['title'] as String,
      repeatDays: parsedDays,
    );
  }
}
