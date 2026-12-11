import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/streak_controller.dart';
import '../models/badge_model.dart';
import '../models/daily_goal_model.dart';
import 'widgets/celebration_dialog.dart';
import 'widgets/daily_goal_dialog.dart';
import 'widgets/flame_icon.dart';
import 'widgets/initial_streak_dialog.dart';

class HomeScreen extends StatefulWidget {
  final StreakController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _playCheckInAnimation = false;
  bool _showAllGoals = false;

  Future<void> _triggerFlameAndBadges(List<BadgeModel> unlockedBadges) async {
    setState(() => _playCheckInAnimation = true);

    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) {
      setState(() => _playCheckInAnimation = false);
    }

    if (unlockedBadges.isNotEmpty && mounted) {
      for (final badge in unlockedBadges) {
        await CelebrationDialog.show(context, badge);
      }
    }
  }

  Future<void> _handleCheckIn() async {
    final unlockedBadges = await widget.controller.performCheckIn();
    await _triggerFlameAndBadges(unlockedBadges);
  }

  Future<void> _handleToggleGoal(DailyGoalModel goal) async {
    final result = await widget.controller.toggleDailyGoal(goal.id);
    if (!mounted) return;

    if (result.streakAutoIncremented) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Todos os objetivos concluídos! Ofensiva aumentada automaticamente.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      await _triggerFlameAndBadges(result.newlyUnlockedBadges);
    } else if (result.streakAutoReverted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Objetivo desmarcado — aumento automático de hoje revertido.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  void _openInitialStreakDialog() {
    InitialStreakDialog.show(
      context,
      currentStreak: widget.controller.streak,
      currentCompletedToday: widget.controller.isCompletedToday,
      onSave: (days, completedToday) async {
        await widget.controller.setInitialStreak(
          days,
          completedToday: completedToday,
        );
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  days == 1
                      ? 'Ofensiva definida para 1 dia.'
                      : 'Ofensiva definida para $days dias.',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
        }
      },
    );
  }

  void _openDailyGoalDialog({DailyGoalModel? existingGoal}) {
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
        content: Text('Deseja remover "${goal.title}" da sua lista?'),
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

  Future<void> _confirmUndoCheckIn() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desfazer check-in de hoje?'),
        content: const Text(
          'Se você registrou sem querer, isso voltará a contagem em 1 dia e liberará o botão para registrar novamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Desfazer'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.controller.undoTodayCheckIn();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registro de hoje desfeito com sucesso.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _confirmResetStreak() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Zerar ofensiva?'),
        content: const Text(
          'Tem certeza que deseja zerar sua ofensiva para 0? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sim, Zerar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.controller.resetStreak();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ofensiva zerada para 0.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final streak = widget.controller.streak;
        final isCompleted = widget.controller.isCompletedToday;
        final allGoals = widget.controller.allDailyGoals;
        final todayGoals = widget.controller.todayGoals;
        final completedCount = widget.controller.completedTodayGoalsCount;
        final allTodayCompleted = widget.controller.areAllTodayGoalsCompleted;
        final displayedGoals = _showAllGoals ? allGoals : todayGoals;
        final todayWeekdayLabel = DailyGoalModel
            .weekdayFullLabels[widget.controller.currentDate.weekday]!;

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // Cabeçalho minimalista com menu de opções
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 48),
                      Text(
                        'OFENSIVA DIÁRIA',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 3.0,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.labelMedium?.color
                              ?.withOpacity(0.6),
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        onSelected: (val) {
                          if (val == 'initial_streak') {
                            _openInitialStreakDialog();
                          } else if (val == 'undo') {
                            _confirmUndoCheckIn();
                          } else if (val == 'reset') {
                            _confirmResetStreak();
                          }
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'initial_streak',
                            child: Row(
                              children: [
                                Icon(Icons.edit_rounded, size: 20),
                                SizedBox(width: 12),
                                Text('Definir ofensiva inicial'),
                              ],
                            ),
                          ),
                          if (isCompleted)
                            const PopupMenuItem(
                              value: 'undo',
                              child: Row(
                                children: [
                                  Icon(Icons.undo_rounded, size: 20),
                                  SizedBox(width: 12),
                                  Text('Desfazer check-in de hoje'),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'reset',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.restart_alt_rounded,
                                  size: 20,
                                  color: Colors.red,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Zerar ofensiva',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Conteúdo rolável: Ofensiva + Objetivos Diários
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 8, bottom: 16),
                      child: Column(
                        children: [
                          // Chama animada central
                          FlameIcon(
                            isActive: isCompleted,
                            triggerAnimation: _playCheckInAnimation,
                            size: 112,
                          ),

                          const SizedBox(height: 16),

                          // Número Gigante da Ofensiva (toque para editar ofensiva inicial)
                          Tooltip(
                            message: 'Toque para definir a ofensiva inicial',
                            child: InkWell(
                              onTap: _openInitialStreakDialog,
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 2,
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(
                                    scale: anim,
                                    child: FadeTransition(
                                      opacity: anim,
                                      child: child,
                                    ),
                                  ),
                                  child: Text(
                                    '$streak',
                                    key: ValueKey<int>(streak),
                                    style:
                                        theme.textTheme.displayLarge?.copyWith(
                                      fontSize: 68,
                                      fontWeight: FontWeight.w900,
                                      color: isCompleted
                                          ? const Color(0xFFFF5400)
                                          : theme.colorScheme.onSurface
                                              .withOpacity(0.45),
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            streak == 1
                                ? 'DIA CONSECUTIVO'
                                : 'DIAS CONSECUTIVOS',
                            style: theme.textTheme.titleSmall?.copyWith(
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                              color: isCompleted
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurface
                                      .withOpacity(0.5),
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Texto de status sutil
                          Text(
                            isCompleted
                                ? 'Você garantiu a ofensiva de hoje!'
                                : (todayGoals.isNotEmpty
                                    ? 'Conclua todos os objetivos de hoje ou use o botão abaixo.'
                                    : (streak > 0
                                        ? 'Mantenha sua chama acesa antes da meia-noite.'
                                        : 'Inicie sua nova sequência hoje.')),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),

                          if (streak == 0 && !isCompleted) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _openInitialStreakDialog,
                              icon: const Icon(Icons.flag_outlined, size: 16),
                              label: const Text(
                                'Definir ofensiva inicial',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: const Color(0xFFFF5400),
                                side: BorderSide(
                                  color:
                                      const Color(0xFFFF5400).withOpacity(0.45),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 22),

                          // Seção de Objetivos Diários
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Objetivos Diários',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (todayGoals.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: allTodayCompleted
                                              ? const Color(0xFF2E7D32)
                                                  .withOpacity(0.15)
                                              : const Color(0xFFFF5400)
                                                  .withOpacity(0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '$completedCount/${todayGoals.length}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: allTodayCompleted
                                                ? const Color(0xFF2E7D32)
                                                : const Color(0xFFFF5400),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _openDailyGoalDialog(),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text(
                                  'Novo',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFFF5400),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),

                          if (allGoals.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _FilterChipButton(
                                  label: 'Hoje (${todayGoals.length})',
                                  selected: !_showAllGoals,
                                  onTap: () =>
                                      setState(() => _showAllGoals = false),
                                ),
                                const SizedBox(width: 8),
                                _FilterChipButton(
                                  label: 'Todos (${allGoals.length})',
                                  selected: _showAllGoals,
                                  onTap: () =>
                                      setState(() => _showAllGoals = true),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 12),

                          if (allGoals.isEmpty)
                            _EmptyGoalsCard(
                              onAddPressed: () => _openDailyGoalDialog(),
                            )
                          else if (!_showAllGoals && todayGoals.isEmpty)
                            _NoGoalsTodayCard(
                              weekdayLabel: todayWeekdayLabel,
                              totalGoals: allGoals.length,
                              onViewAll: () =>
                                  setState(() => _showAllGoals = true),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: displayedGoals.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final goal = displayedGoals[index];
                                final isScheduledToday = goal
                                    .isScheduledForDate(
                                        widget.controller.currentDate);
                                final isGoalDone = widget.controller
                                    .isGoalCompletedToday(goal.id);

                                return _DailyGoalCard(
                                  goal: goal,
                                  isScheduledToday: isScheduledToday,
                                  isCompleted: isGoalDone,
                                  onToggle: isScheduledToday
                                      ? () => _handleToggleGoal(goal)
                                      : null,
                                  onEdit: () =>
                                      _openDailyGoalDialog(existingGoal: goal),
                                  onDelete: () => _confirmDeleteGoal(goal),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Botão de Ação Manual Diária (sempre disponível quando hoje não foi concluído)
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: isCompleted
                        ? OutlinedButton.icon(
                            onPressed: null, // Desabilitado até 00:00 do dia seguinte
                            icon: const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF2E7D32),
                            ),
                            label: const Text(
                              'Concluído por hoje',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFF2E7D32),
                                width: 1.8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          )
                        : FilledButton(
                            onPressed: _handleCheckIn,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFF5400),
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: const Color(0x66FF5400),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 24,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Aumentar Ofensiva',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          )
                            .animate(
                              onPlay: (controller) =>
                                  controller.repeat(reverse: true),
                            )
                            .scale(
                              begin: const Offset(1.0, 1.0),
                              end: const Offset(1.02, 1.02),
                              duration: 1200.ms,
                              curve: Curves.easeInOut,
                            ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFF5400).withOpacity(0.14)
              : theme.colorScheme.surfaceVariant.withOpacity(0.35),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFFFF5400)
                : theme.dividerColor.withOpacity(0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected
                ? const Color(0xFFFF5400)
                : theme.colorScheme.onSurface.withOpacity(0.65),
          ),
        ),
      ),
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  final DailyGoalModel goal;
  final bool isScheduledToday;
  final bool isCompleted;
  final VoidCallback? onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DailyGoalCard({
    required this.goal,
    required this.isScheduledToday,
    required this.isCompleted,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isCompleted && isScheduledToday
          ? (isDark
              ? const Color(0xFF1A2A1C)
              : const Color(0xFFF1F8F2))
          : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted && isScheduledToday
              ? const Color(0xFF2E7D32).withOpacity(0.4)
              : theme.dividerColor.withOpacity(0.18),
        ),
      ),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              // Quadrado para marcar como completado
              Checkbox(
                value: isScheduledToday ? isCompleted : false,
                onChanged: onToggle != null ? (_) => onToggle!() : null,
                activeColor: const Color(0xFF2E7D32),
                checkColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                side: BorderSide(
                  color: isScheduledToday
                      ? const Color(0xFFFF5400).withOpacity(0.75)
                      : theme.disabledColor,
                  width: 2,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: isCompleted && isScheduledToday
                            ? TextDecoration.lineThrough
                            : null,
                        color: !isScheduledToday
                            ? theme.colorScheme.onSurface.withOpacity(0.5)
                            : (isCompleted
                                ? theme.colorScheme.onSurface.withOpacity(0.55)
                                : null),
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
                            isScheduledToday
                                ? goal.repeatLabel
                                : '${goal.repeatLabel} • Outro dia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.55),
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
      ),
    );
  }
}

class _EmptyGoalsCard extends StatelessWidget {
  final VoidCallback onAddPressed;

  const _EmptyGoalsCard({required this.onAddPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF6F6F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.check_box_outlined,
            size: 34,
            color: const Color(0xFFFF5400).withOpacity(0.8),
          ),
          const SizedBox(height: 8),
          Text(
            'Nenhum objetivo diário ainda',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Crie objetivos para repetir todo dia ou em dias específicos da semana. Ao marcar todos de hoje, sua ofensiva sobe automaticamente!',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: onAddPressed,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Adicionar Objetivo'),
            style: FilledButton.styleFrom(
              foregroundColor: const Color(0xFFFF5400),
              backgroundColor: const Color(0xFFFF5400).withOpacity(0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoGoalsTodayCard extends StatelessWidget {
  final String weekdayLabel;
  final int totalGoals;
  final VoidCallback onViewAll;

  const _NoGoalsTodayCard({
    required this.weekdayLabel,
    required this.totalGoals,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF6F6F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Text(
            'Nenhum objetivo para $weekdayLabel',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            totalGoals == 1
                ? 'Você tem 1 objetivo agendado para outros dias. Ainda pode aumentar sua ofensiva pelo botão abaixo.'
                : 'Você tem $totalGoals objetivos agendados para outros dias. Ainda pode aumentar sua ofensiva pelo botão abaixo.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onViewAll,
            child: const Text('Ver todos os objetivos'),
          ),
        ],
      ),
    );
  }
}
