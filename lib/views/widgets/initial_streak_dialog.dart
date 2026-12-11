import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InitialStreakDialog extends StatefulWidget {
  final int currentStreak;
  final bool currentCompletedToday;
  final void Function(int streakDays, bool completedToday) onSave;

  const InitialStreakDialog({
    super.key,
    required this.currentStreak,
    required this.currentCompletedToday,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required int currentStreak,
    required bool currentCompletedToday,
    required void Function(int streakDays, bool completedToday) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InitialStreakDialog(
        currentStreak: currentStreak,
        currentCompletedToday: currentCompletedToday,
        onSave: onSave,
      ),
    );
  }

  @override
  State<InitialStreakDialog> createState() => _InitialStreakDialogState();
}

class _InitialStreakDialogState extends State<InitialStreakDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _daysController;
  late bool _completedToday;

  @override
  void initState() {
    super.initState();
    _daysController = TextEditingController(
      text: widget.currentStreak > 0 ? '${widget.currentStreak}' : '',
    );
    _completedToday = widget.currentCompletedToday;
  }

  @override
  void dispose() {
    _daysController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final days = int.parse(_daysController.text.trim());
      widget.onSave(days, days > 0 ? _completedToday : false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                'Definir Ofensiva Inicial',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Informe com quantos dias de ofensiva você deseja começar.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _daysController,
                keyboardType: TextInputType.number,
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Dias de ofensiva',
                  hintText: 'Ex: 15',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  prefixIcon: const Icon(Icons.local_fire_department_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Informe a quantidade de dias';
                  }
                  final n = int.tryParse(val.trim());
                  if (n == null || n < 0) {
                    return 'Digite um número igual ou maior que zero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Já contei o dia de hoje',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _completedToday
                      ? 'Hoje já ficará marcado como concluído.'
                      : 'Você ainda poderá concluir os objetivos ou aumentar hoje (+1).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                ),
                activeColor: const Color(0xFFFF5400),
                value: _completedToday,
                onChanged: (value) {
                  setState(() => _completedToday = value);
                },
              ),
              const SizedBox(height: 20),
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
                  child: const Text(
                    'Salvar Ofensiva',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
