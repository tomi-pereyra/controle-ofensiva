import 'package:flutter/material.dart';
import '../controllers/streak_controller.dart';
import '../models/daily_goal_model.dart';
import 'widgets/daily_goal_dialog.dart';

class WeekScreen extends StatefulWidget {
  final StreakController controller;

  const WeekScreen({super.key, required this.controller});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

enum _WeekViewMode { fullWeek, allGoals, singleDay }

class _WeekScreenState extends State<WeekScreen> {
  _WeekViewMode _viewMode = _WeekViewMode.fullWeek;
  int _selectedWeekday = DateTime.monday;

  void _openGoalDialog({DailyGoalModel? existingGoal}) {
    DailyGoalDialog.show(
      context,
      existingGoal: existingGoal,
      onSave: (title, repeatDays) {
        if (existingGoal == null) {
          widget.controller.addDailyGoal(
            title: title,
            repeatDays: repeatDays,
          );
        } else {
          widget.controller.updateDailyGoal(
            id: existingGoal.id,
            title: title,
            repeatDays: repeatDays,
          );
        }
      },
    );
  }

  Future<void> _confirmDeleteGoal(DailyGoalModel goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover objetivo?'),
        content: Text('Deseja remover "${goal.title}" da sua semana?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.controller.removeDailyGoal(goal.id);
    }
  }

  Widget _buildProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, childWidget) {
        return Material(
          elevation: 8,
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          shadowColor: const Color(0x55FF5400),
          child: childWidget,
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final allGoals = widget.controller.allDailyGoals;
        final todayWeekday = widget.controller.currentDate.weekday;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Semana Ativa',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  onPressed: () => _openGoalDialog(),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Novo',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFF5400),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Barra horizontal de filtro: Semana toda, Prioridade global (Todos) ou dia específico
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _WeekFilterChip(
                      label: 'Semana toda',
                      selected: _viewMode == _WeekViewMode.fullWeek,
                      onTap: () =>
                          setState(() => _viewMode = _WeekViewMode.fullWeek),
                    ),
                    const SizedBox(width: 8),
                    _WeekFilterChip(
                      label: 'Prioridade (${allGoals.length})',
                      selected: _viewMode == _WeekViewMode.allGoals,
                      onTap: () =>
                          setState(() => _viewMode = _WeekViewMode.allGoals),
                    ),
                    const SizedBox(width: 8),
                    ...DailyGoalModel.displayOrderDays.map((weekday) {
                      final count =
                          widget.controller.goalsForWeekday(weekday).length;
                      final isToday = weekday == todayWeekday;
                      final shortLabel =
                          DailyGoalModel.weekdayShortLabels[weekday]!;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _WeekFilterChip(
                          label: '$shortLabel ($count)',
                          selected: _viewMode == _WeekViewMode.singleDay &&
                              _selectedWeekday == weekday,
                          highlightDot: isToday,
                          onTap: () => setState(() {
                            _viewMode = _WeekViewMode.singleDay;
                            _selectedWeekday = weekday;
                          }),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              if (allGoals.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF231D18)
                          : const Color(0xFFFFF5EE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFF5400).withOpacity(0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.drag_indicator_rounded,
                          size: 18,
                          color: Color(0xFFFF5400),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Mantenha apertado um objetivo e arraste para cima ou para baixo para organizar por prioridade.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withOpacity(0.75),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 6),

              Expanded(
                child: allGoals.isEmpty
                    ? _EmptyWeekState(onAdd: () => _openGoalDialog())
                    : _buildContent(
                        context: context,
                        allGoals: allGoals,
                        todayWeekday: todayWeekday,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required List<DailyGoalModel> allGoals,
    required int todayWeekday,
  }) {
    if (_viewMode == _WeekViewMode.allGoals) {
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            sliver: SliverReorderableList(
              itemCount: allGoals.length,
              proxyDecorator: _buildProxyDecorator,
              onReorder: (oldIndex, newIndex) {
                widget.controller.reorderAllDailyGoals(oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final goal = allGoals[index];
                return ReorderableDelayedDragStartListener(
                  key: ValueKey('priority_all_${goal.id}'),
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _PriorityGoalTile(
                      goal: goal,
                      priorityRank: index + 1,
                      onEdit: () => _openGoalDialog(existingGoal: goal),
                      onDelete: () => _confirmDeleteGoal(goal),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    final daysToRender = _viewMode == _WeekViewMode.singleDay
        ? <int>[_selectedWeekday]
        : DailyGoalModel.displayOrderDays;

    return CustomScrollView(
      slivers: [
        for (final weekday in daysToRender) ..._buildDaySlivers(
          context: context,
          weekday: weekday,
          isToday: weekday == todayWeekday,
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  List<Widget> _buildDaySlivers({
    required BuildContext context,
    required int weekday,
    required bool isToday,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dayGoals = widget.controller.goalsForWeekday(weekday);
    final dayName = DailyGoalModel.weekdayFullLabels[weekday]!;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                dayName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isToday ? const Color(0xFFFF5400) : null,
                ),
              ),
              if (isToday) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF5400),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'HOJE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                dayGoals.isEmpty
                    ? 'Livre'
                    : (dayGoals.length == 1
                        ? '1 ativo'
                        : '${dayGoals.length} ativos'),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withOpacity(0.55),
                ),
              ),
            ],
          ),
        ),
      ),
      if (dayGoals.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF5F5F7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.dividerColor.withOpacity(0.14),
                ),
              ),
              child: Text(
                'Nenhum objetivo ativo neste dia.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverReorderableList(
            itemCount: dayGoals.length,
            proxyDecorator: _buildProxyDecorator,
            onReorder: (oldIndex, newIndex) {
              widget.controller.reorderDailyGoalsForWeekday(
                weekday,
                oldIndex,
                newIndex,
              );
            },
            itemBuilder: (context, index) {
              final goal = dayGoals[index];
              return ReorderableDelayedDragStartListener(
                key: ValueKey('week_${weekday}_${goal.id}'),
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PriorityGoalTile(
                    goal: goal,
                    priorityRank: index + 1,
                    onEdit: () => _openGoalDialog(existingGoal: goal),
                    onDelete: () => _confirmDeleteGoal(goal),
                  ),
                ),
              );
            },
          ),
        ),
    ];
  }
}

class _WeekFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool highlightDot;
  final VoidCallback onTap;

  const _WeekFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.highlightDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFFF5400)
                : theme.colorScheme.surfaceVariant.withOpacity(0.4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? const Color(0xFFFF5400)
                  : (highlightDot
                      ? const Color(0xFFFF5400).withOpacity(0.55)
                      : theme.dividerColor.withOpacity(0.2)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (highlightDot && !selected) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFF5400),
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : theme.colorScheme.onSurface.withOpacity(0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityGoalTile extends StatelessWidget {
  final DailyGoalModel goal;
  final int priorityRank;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PriorityGoalTile({
    required this.goal,
    required this.priorityRank,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isTopPriority = priorityRank == 1;

    return Material(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isTopPriority
              ? const Color(0xFFFF5400).withOpacity(0.35)
              : theme.dividerColor.withOpacity(0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.drag_indicator_rounded,
              size: 20,
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isTopPriority
                    ? const Color(0xFFFF5400).withOpacity(0.14)
                    : theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '#$priorityRank',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isTopPriority
                        ? const Color(0xFFFF5400)
                        : theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        goal.isEveryDay
                            ? Icons.repeat_rounded
                            : Icons.calendar_view_week_rounded,
                        size: 13,
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          goal.repeatLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
              onSelected: (action) {
                if (action == 'edit') {
                  onEdit();
                } else if (action == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (ctx) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Editar'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Colors.red,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Remover',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWeekState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyWeekState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.view_week_outlined,
              size: 68,
              color: theme.colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhum objetivo ativo na semana',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione objetivos diários ou semanais para visualizar toda a sua semana e organizar a prioridade arrastando os itens.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF5400),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar Objetivo'),
            ),
          ],
        ),
      ),
    );
  }
}
