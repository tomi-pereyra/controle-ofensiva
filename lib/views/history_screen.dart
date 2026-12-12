import 'package:flutter/material.dart';
import '../controllers/streak_controller.dart';
import '../models/daily_goal_model.dart';
import '../models/day_history_model.dart';

class HistoryScreen extends StatefulWidget {
  final StreakController controller;

  const HistoryScreen({super.key, required this.controller});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const List<String> _monthNames = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static const List<String> _weekdayHeaders = [
    'Dom',
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
  ];

  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final today = widget.controller.currentDate;
    _focusedMonth = DateTime(today.year, today.month, 1);
  }

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
    });
  }

  void _goToCurrentMonth() {
    final today = widget.controller.currentDate;
    setState(() {
      _focusedMonth = DateTime(today.year, today.month, 1);
    });
  }

  void _openDayDetails(DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DayDetailsBottomSheet(
        controller: widget.controller,
        date: date,
        monthName: _monthNames[date.month - 1],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final today = widget.controller.currentDate;
        final isCurrentMonth = _focusedMonth.year == today.year &&
            _focusedMonth.month == today.month;
        final monthTitle =
            '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}';
        final succeededThisMonth = widget.controller.succeededDaysInMonth(
          _focusedMonth.year,
          _focusedMonth.month,
        );

        final daysInMonth =
            DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
        // Sunday = 0, Monday = 1, ..., Saturday = 6
        final leadingEmptyCells = _focusedMonth.weekday % 7;
        final totalCells = leadingEmptyCells + daysInMonth;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Histórico',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              if (!isCurrentMonth)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton(
                    onPressed: _goToCurrentMonth,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFFF5400),
                    ),
                    child: const Text(
                      'Hoje',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Resumo mensal
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF231D18)
                        : const Color(0xFFFFF5EE),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFFF5400).withOpacity(0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5400).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Color(0xFFFF5400),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              succeededThisMonth == 1
                                  ? '1 dia com ofensiva no mês'
                                  : '$succeededThisMonth dias com ofensiva no mês',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Ofensiva atual: ${widget.controller.streak} ${widget.controller.streak == 1 ? 'dia' : 'dias'}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Cartão do calendário
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: theme.dividerColor.withOpacity(0.18),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Navegação de mês
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _previousMonth,
                            tooltip: 'Mês anterior',
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Text(
                            monthTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: _nextMonth,
                            tooltip: 'Próximo mês',
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Cabeçalho dos dias da semana
                      Row(
                        children: _weekdayHeaders.map((label) {
                          return Expanded(
                            child: Center(
                              child: Text(
                                label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.5),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 8),

                      // Grade de dias
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalCells,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 4,
                          childAspectRatio: 1.0,
                        ),
                        itemBuilder: (context, index) {
                          if (index < leadingEmptyCells) {
                            return const SizedBox.shrink();
                          }

                          final dayNumber = index - leadingEmptyCells + 1;
                          final cellDate = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month,
                            dayNumber,
                          );
                          final isToday = cellDate == today;
                          final isFuture = cellDate.isAfter(today);
                          final streakSucceeded =
                              widget.controller.isStreakSucceededOn(cellDate);

                          return _CalendarDayCell(
                            key: ValueKey(
                              'calendar_day_${cellDate.year}_${cellDate.month}_${cellDate.day}',
                            ),
                            dayNumber: dayNumber,
                            isToday: isToday,
                            isFuture: isFuture,
                            streakSucceeded: streakSucceeded,
                            onTap: () => _openDayDetails(cellDate),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Legenda
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFF5400).withOpacity(0.14),
                      ),
                      child: const Center(
                        child: Text(
                          '12',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFF5400),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ofensiva cumprida',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.onSurface.withOpacity(0.45),
                          width: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Hoje',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Center(
                  child: Text(
                    'Toque em um dia para ver os objetivos e se foram cumpridos.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.55),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final int dayNumber;
  final bool isToday;
  final bool isFuture;
  final bool streakSucceeded;
  final VoidCallback onTap;

  const _CalendarDayCell({
    super.key,
    required this.dayNumber,
    required this.isToday,
    required this.isFuture,
    required this.streakSucceeded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final Color textColor;
    if (streakSucceeded) {
      textColor = const Color(0xFFFF5400);
    } else if (isFuture) {
      textColor = theme.colorScheme.onSurface.withOpacity(0.32);
    } else {
      textColor = theme.colorScheme.onSurface.withOpacity(0.85);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: streakSucceeded
                ? const Color(0xFFFF5400).withOpacity(0.14)
                : Colors.transparent,
            border: isToday
                ? Border.all(
                    color: streakSucceeded
                        ? const Color(0xFFFF5400)
                        : theme.colorScheme.onSurface.withOpacity(0.45),
                    width: 1.8,
                  )
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$dayNumber',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      streakSucceeded || isToday ? FontWeight.w800 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (streakSucceeded) ...[
                const SizedBox(height: 1),
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFF5400),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DayDetailsBottomSheet extends StatelessWidget {
  final StreakController controller;
  final DateTime date;
  final String monthName;

  const _DayDetailsBottomSheet({
    required this.controller,
    required this.date,
    required this.monthName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = controller.currentDate;
    final isToday = date == today;
    final isFuture = date.isAfter(today);

    final record = controller.getHistoryForDate(date);
    final streakSucceeded = controller.isStreakSucceededOn(date);
    final weekdayName = DailyGoalModel.weekdayFullLabels[date.weekday]!;
    final formattedDate =
        '$weekdayName, ${date.day} de $monthName de ${date.year}';

    final List<GoalHistoryEntry> goalsToDisplay;
    final bool isFallbackSchedule;

    if (record != null) {
      goalsToDisplay = record.goals;
      isFallbackSchedule = false;
    } else {
      goalsToDisplay = controller
          .goalsForWeekday(date.weekday)
          .map(
            (g) => GoalHistoryEntry(
              goalId: g.id,
              title: g.title,
              completed: false,
            ),
          )
          .toList();
      isFallbackSchedule = true;
    }

    final completedCount = goalsToDisplay.where((g) => g.completed).length;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                Text(
                  formattedDate,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Badge de status da ofensiva nesse dia
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: streakSucceeded
                        ? const Color(0xFFFF5400).withOpacity(0.14)
                        : theme.colorScheme.surfaceVariant.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          streakSucceeded
                              ? Icons.local_fire_department_rounded
                              : (isFuture
                                  ? Icons.schedule_rounded
                                  : Icons.radio_button_unchecked_rounded),
                          size: 18,
                          color: streakSucceeded
                              ? const Color(0xFFFF5400)
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            streakSucceeded
                                ? 'Ofensiva concluída neste dia'
                                : (isFuture
                                    ? 'Dia futuro'
                                    : (isToday
                                        ? 'Ofensiva ainda pendente hoje'
                                        : 'Ofensiva não concluída')),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: streakSucceeded
                                  ? const Color(0xFFFF5400)
                                  : theme.colorScheme.onSurface
                                      .withOpacity(0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Objetivos do dia',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (goalsToDisplay.isNotEmpty && !isFuture) ...[
                      const SizedBox(width: 8),
                      Text(
                        '$completedCount de ${goalsToDisplay.length} cumpridos',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: completedCount == goalsToDisplay.length
                              ? const Color(0xFF2E7D32)
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ],
                ),

                if (isFallbackSchedule && !isFuture && goalsToDisplay.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Sem registro salvo nesta data — exibindo objetivos agendados para $weekdayName.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.55),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                if (goalsToDisplay.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1F1F1F)
                          : const Color(0xFFF6F6F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      streakSucceeded
                          ? 'Ofensiva registrada neste dia sem objetivos individuais salvos.'
                          : 'Nenhum objetivo cadastrado para este dia.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.65),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: goalsToDisplay.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = goalsToDisplay[index];
                        final isDone = !isFuture && entry.completed;

                        final Color statusColor;
                        final String statusLabel;
                        final IconData statusIcon;

                        if (isFuture) {
                          statusColor =
                              theme.colorScheme.onSurface.withOpacity(0.55);
                          statusLabel = 'Agendado';
                          statusIcon = Icons.event_note_rounded;
                        } else if (isDone) {
                          statusColor = const Color(0xFF2E7D32);
                          statusLabel = 'Cumprido';
                          statusIcon = Icons.check_box_rounded;
                        } else {
                          statusColor = const Color(0xFFC62828);
                          statusLabel = 'Não cumprido';
                          statusIcon = Icons.disabled_by_default_rounded;
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDone
                                ? (isDark
                                    ? const Color(0xFF1A2A1C)
                                    : const Color(0xFFF1F8F2))
                                : (isDark
                                    ? const Color(0xFF1F1F1F)
                                    : const Color(0xFFF7F7F9)),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDone
                                  ? const Color(0xFF2E7D32).withOpacity(0.35)
                                  : theme.dividerColor.withOpacity(0.16),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(statusIcon, color: statusColor, size: 22),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  entry.title,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
