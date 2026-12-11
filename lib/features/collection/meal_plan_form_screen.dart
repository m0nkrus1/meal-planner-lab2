import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

class MealPlanFormScreen extends StatefulWidget {
  const MealPlanFormScreen({
    required this.repository,
    this.initialPlan,
    super.key,
  });
  final MealPlanRepository repository;
  final MealPlan? initialPlan;
  @override
  State<MealPlanFormScreen> createState() => _MealPlanFormScreenState();
}

class _MealPlanFormScreenState extends State<MealPlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _recipeCtrl;
  late final TextEditingController _notesCtrl;
  late int _servings;
  late DateTime _day;
  late bool _isDirty;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPlan;
    _recipeCtrl = TextEditingController(text: initial?.recipe ?? '');
    _notesCtrl = TextEditingController(text: initial?.notes ?? '');
    _servings = initial?.servings ?? 2;
    _day = initial?.day ?? DateTime.now();
    _isDirty = false;
  }

  @override
  void dispose() {
    _recipeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _markDirty() => setState(() => _isDirty = true);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _day = picked;
        _isDirty = true;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final plan =
        (widget.initialPlan ??
                MealPlan(
                  id: null,
                  recipeId: '',
                  recipe: '',
                  day: _day,
                  servings: _servings,
                  done: false,
                ))
            .copyWith(
              recipe: _recipeCtrl.text.trim(),
              notes: () => _notesCtrl.text.trim().isEmpty
                  ? null
                  : _notesCtrl.text.trim(),
              servings: _servings,
              day: _day,
              // A plan added for a weekday keeps one that matches its date;
              // plans without one stay without (the date says it all).
              dayOfWeek: () =>
                  widget.initialPlan?.dayOfWeek == null ? null : _day.weekday,
            );
    try {
      final saved = widget.initialPlan == null
          ? await widget.repository.create(plan)
          : await widget.repository.update(plan);
      if (mounted) Navigator.pop(context, saved);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ErrorView.describe(e).$2)));
        setState(() => _saving = false);
      }
    } on Object catch (e) {
      debugPrint('save failed: $e');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось сохранить план. Попробуйте ещё раз.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Выйти без сохранения?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Остаться'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Выйти'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initialPlan == null ? 'Новый план' : 'Редактировать план',
          ),
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextFormField(
                  controller: _recipeCtrl,
                  decoration: const InputDecoration(labelText: 'Рецепт'),
                  onChanged: (_) => _markDirty(),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Введите название блюда'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Дата',
                    hintText: '${_day.day}/${_day.month}/${_day.year}',
                  ),
                  onTap: _pickDate,
                  controller: TextEditingController(
                    text:
                        '${_day.day.toString().padLeft(2, '0')}/${_day.month.toString().padLeft(2, '0')}/${_day.year}',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _servings,
                  decoration: const InputDecoration(labelText: 'Порции'),
                  items: [1, 2, 3, 4, 5, 6]
                      .map((i) => DropdownMenuItem(value: i, child: Text('$i')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _servings = v;
                        _isDirty = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(labelText: 'Заметки'),
                  maxLines: 3,
                  onChanged: (_) => _markDirty(),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Сохранить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
