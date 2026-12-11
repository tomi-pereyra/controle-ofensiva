import 'package:flutter/material.dart';
import '../../models/daily_goal_model.dart';

class DailyGoalDialog extends StatefulWidget {
  final DailyGoalModel? existingGoal;
  final void Function(String title, List<int> repeatDays) onSave;

  const DailyGoalDialog({
    super.key,
    this.existingGoal,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    DailyGoalModel? existingGoal,
    required void Function(String title, List<int> repeatDays) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DailyGoalDialog(
        existingGoal: existingGoal,
        onSave: onSave,
      ),
    );
  }

  @override
  State<DailyGoalDialog> createState() => _DailyGoalDialogState();
}

class _DailyGoalDialogState extends State<DailyGoalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late bool _isEveryDay;
  late Set<int> _selectedDays;
  String? _daysError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    _titleController = TextEditingController(text: existing?.title ?? '');
    if (existing == null || existing.isEveryDay) {
      _isEveryDay = true;
      _selectedDays = {
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      };
    } else {
      _isEveryDay = false;
      _selectedDays = existing.repeatDays.toSet();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _toggleDay(int weekday) {
    setState(() {
      if (_selectedDays.contains(weekday)) {
        _selectedDays.remove(weekday);
      } else {
        _selectedDays.add(weekday);
      }
      if (_selectedDays.isNotEmpty) {
        _daysError = null;
      }
    });
  }

  void _submit() {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_isEveryDay && _selectedDays.isEmpty) {
      setState(() {
        _daysError = 'Selecione pelo menos um dia da semana';
      });
      return;
    }

    if (!formValid) return;

    final days = _isEveryDay
        ? List<int>.from(DailyGoalModel.allDays)
        : (_selectedDays.toList()..sort());

    widget.onSave(_titleController.text.trim(), days);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingGoal != null;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, bottomInset + 24),
        child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                isEditing ? 'Editar Objetivo Diário' : 'Novo Objetivo Diário',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                autofocus: !isEditing,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Qual é o objetivo?',
                  hintText: 'Ex: Beber 2L de água, Treinar 30 min...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  prefixIcon: const Icon(Icons.check_box_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Informe o nome do objetivo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Repetição',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FrequencyOptionTile(
                      label: 'Todos os dias',
                      icon: Icons.repeat_rounded,
                      selected: _isEveryDay,
                      onTap: () => setState(() {
                        _isEveryDay = true;
                        _daysError = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FrequencyOptionTile(
                      label: 'Dias específicos',
                      icon: Icons.calendar_view_week_rounded,
                      selected: !_isEveryDay,
                      onTap: () => setState(() {
                        _isEveryDay = false;
                      }),
                    ),
                  ),
                ],
              ),
              if (!_isEveryDay) ...[
                const SizedBox(height: 16),
                Text(
                  'Escolha os dias da semana',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: DailyGoalModel.displayOrderDays.map((weekday) {
                    final isSelected = _selectedDays.contains(weekday);
                    final label = DailyGoalModel.weekdayShortLabels[weekday]!;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.5),
                        child: InkWell(
                          onTap: () => _toggleDay(weekday),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFF5400)
                                  : theme.colorScheme.surfaceVariant
                                      .withOpacity(0.45),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFF5400)
                                    : theme.dividerColor.withOpacity(0.25),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : theme.colorScheme.onSurface
                                          .withOpacity(0.75),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_daysError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _daysError!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5400),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _submit,
                  child: Text(
                    isEditing ? 'Salvar Alterações' : 'Adicionar Objetivo',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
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

class _FrequencyOptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FrequencyOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFF5400).withOpacity(0.12)
              : theme.colorScheme.surfaceVariant.withOpacity(0.35),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFFFF5400)
                : theme.dividerColor.withOpacity(0.25),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? const Color(0xFFFF5400)
                  : theme.colorScheme.onSurface.withOpacity(0.65),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? const Color(0xFFFF5400)
                      : theme.colorScheme.onSurface.withOpacity(0.75),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
