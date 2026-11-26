import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/meal.dart';
import '../stores/diary.dart';
import '../stores/meals_store.dart';
import '../stores/plan_store.dart';

// Crear o editar una comida.
class MealEditScreen extends StatefulWidget {
  const MealEditScreen({super.key, this.meal});

  final Meal? meal; // null = crear una comida nueva

  @override
  State<MealEditScreen> createState() => _MealEditScreenState();
}

class _MealEditScreenState extends State<MealEditScreen> {
  late final TextEditingController name;
  late final TextEditingController calories;
  late final TextEditingController protein;
  late final TextEditingController carbs;
  late final TextEditingController fat;
  late final TextEditingController fiber;
  late String iconKey;

  @override
  void initState() {
    super.initState();
    final m = widget.meal;
    name = TextEditingController(text: m?.name ?? '');
    calories = TextEditingController(text: '${m?.goalCalories ?? 500}');
    protein = TextEditingController(text: '${m?.goalProtein ?? 35}');
    carbs = TextEditingController(text: '${m?.goalCarbs ?? 55}');
    fat = TextEditingController(text: '${m?.goalFat ?? 16}');
    fiber = TextEditingController(text: '${m?.goalFiber ?? 7}');
    iconKey = m?.iconKey ?? 'restaurant';
  }

  @override
  void dispose() {
    name.dispose();
    calories.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
    fiber.dispose();
    super.dispose();
  }

  int _value(TextEditingController c) => int.tryParse(c.text) ?? 0;

  bool get _isValid =>
      name.text.trim().isNotEmpty &&
      _value(calories) > 0 &&
      _value(protein) > 0 &&
      _value(carbs) > 0 &&
      _value(fat) > 0 &&
      _value(fiber) > 0;

  Widget _field(String label, String suffix, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  void _save() {
    final old = widget.meal;
    final meal = Meal(
      // Una comida nueva recibe un id único a partir de la hora actual.
      id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.text.trim(),
      iconKey: iconKey,
      goalCalories: _value(calories),
      goalProtein: _value(protein),
      goalCarbs: _value(carbs),
      goalFat: _value(fat),
      goalFiber: _value(fiber),
    );

    if (old == null) {
      mealsStore.add(meal);
    } else {
      mealsStore.update(meal);
    }
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final meal = widget.meal!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar comida?'),
        content: Text(
          'Se eliminarán también todos los alimentos registrados en '
          '"${meal.name}", de todos los días.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      diary.removeEntriesOfMeal(meal.id);
      planStore.removeEntriesOfMeal(meal.id);
      mealsStore.remove(meal.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.meal != null;

    final macroKcal =
        _value(protein) * 4 + _value(carbs) * 4 + _value(fat) * 9;
    final diff = macroKcal - _value(calories);
    final diffText = diff > 0 ? '+$diff' : '$diff';

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar comida' : 'Nueva comida')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Text('Icono', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in mealIcons.entries)
                ChoiceChip(
                  label: Icon(entry.value),
                  showCheckmark: false,
                  selected: entry.key == iconKey,
                  onSelected: (_) => setState(() => iconKey = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 24),
          _field('Calorías', 'kcal', calories),
          _field('Proteínas', 'g', protein),
          _field('Hidratos', 'g', carbs),
          _field('Grasas', 'g', fat),
          _field('Fibra', 'g', fiber),
          Text(
            'Tus macros suman $macroKcal kcal ($diffText respecto al objetivo de esta comida). '
            'La fibra no se cuenta en las calorías.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isValid ? _save : null,
            child: const Text('Guardar'),
          ),
          if (isEditing) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _delete,
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              label: Text(
                'Eliminar comida',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        ],
      ),
    );
  }
}