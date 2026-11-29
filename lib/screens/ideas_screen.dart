import 'package:flutter/material.dart';

import '../models/food.dart';
import '../models/meal.dart';
import '../models/meal_idea.dart';
import '../stores/ideas_store.dart';
import '../stores/meals_store.dart';
import '../utils.dart';
import '../widgets/quantity_sheet.dart';
import 'food_picker_screen.dart';

// Tu lista de ideas de comidas: lo que te gusta o te conviene comer.
// El plan semanal la usa para recomendarte.
class IdeasScreen extends StatelessWidget {
  const IdeasScreen({super.key});

  // Añadir: elegir alimento → cantidad → para qué comidas.
  Future<void> _add(BuildContext context) async {
    final food = await Navigator.push<Food>(
      context,
      MaterialPageRoute(
        builder: (context) => const FoodPickerScreen(showRecipes: true),
      ),
    );
    if (food == null || !context.mounted) return;

    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(food: food),
    );
    if (selection == null || !context.mounted) return;

    final idea = MealIdea(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      food: food,
      state: selection.state,
      unit: selection.unit,
      amount: selection.amount,
    );
    final mealIds = await _pickMeals(context, idea);
    if (mealIds == null) return;

    ideasStore.save(_copy(idea, mealIds: mealIds));
  }

  Future<void> _editAmount(BuildContext context, MealIdea idea) async {
    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(
        food: idea.food,
        initial: (state: idea.state, unit: idea.unit, amount: idea.amount),
      ),
    );
    if (selection == null) return;
    ideasStore.save(_copy(idea, selection: selection));
  }

  Future<void> _editMeals(BuildContext context, MealIdea idea) async {
    final mealIds = await _pickMeals(context, idea);
    if (mealIds != null) ideasStore.save(_copy(idea, mealIds: mealIds));
  }

  MealIdea _copy(MealIdea i, {Selection? selection, Set<String>? mealIds}) =>
      MealIdea(
        id: i.id,
        food: i.food,
        state: selection?.state ?? i.state,
        unit: selection?.unit ?? i.unit,
        amount: selection?.amount ?? i.amount,
        mealIds: mealIds ?? i.mealIds,
      );

  // null = cancelado; conjunto vacío = cualquier comida.
  Future<Set<String>?> _pickMeals(BuildContext context, MealIdea idea) {
    return showDialog<Set<String>>(
      context: context,
      builder: (context) => _MealsDialog(
        title: idea.food.name,
        initial: idea.mealIds,
      ),
    );
  }

  void _delete(BuildContext context, MealIdea idea) {
    ideasStore.remove(idea.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${idea.food.name} quitado de tus ideas'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => ideasStore.save(idea),
          ),
        ),
      );
  }

  static String mealsText(MealIdea idea, List<Meal> meals) {
    final names = [
      for (final m in meals)
        if (idea.mealIds.contains(m.id)) m.name,
    ];
    return names.isEmpty ? 'Cualquier comida' : names.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis ideas de comidas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('Añadir idea'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([ideasStore, mealsStore]),
        builder: (context, _) {
          final ideas = ideasStore.ideas;
          final meals = mealsStore.meals;

          if (ideas.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Apunta aquí lo que te gusta o te conviene comer, con la '
                  'cantidad que sueles tomar.\n\nCuando no sepas qué poner en '
                  'el plan semanal, la app te lo recomendará.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  'Toca una idea para cambiar la cantidad; el icono de la '
                  'derecha elige para qué comidas sirve.',
                  style: textTheme.bodySmall,
                ),
              ),
              for (final idea in ideas)
                ListTile(
                  title: Text(idea.food.name),
                  subtitle: Text(
                    '${formatAmount(idea.amount)} ${idea.unit.label}'
                    '${idea.food.states.length > 1 ? ' · ${idea.state}' : ''}'
                    ' · ${idea.calories} kcal\n${mealsText(idea, meals)}',
                  ),
                  isThreeLine: true,
                  onTap: () => _editAmount(context, idea),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Para qué comidas',
                        icon: const Icon(Icons.restaurant_menu),
                        onPressed: () => _editMeals(context, idea),
                      ),
                      IconButton(
                        tooltip: 'Quitar',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(context, idea),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// Elegir para qué comidas sirve una idea.
class _MealsDialog extends StatefulWidget {
  const _MealsDialog({required this.title, required this.initial});

  final String title;
  final Set<String> initial;

  @override
  State<_MealsDialog> createState() => _MealsDialogState();
}

class _MealsDialogState extends State<_MealsDialog> {
  late final Set<String> selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final meals = mealsStore.meals;

    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Para qué comidas te sirve?'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in meals)
                FilterChip(
                  avatar: Icon(m.icon, size: 18),
                  label: Text(m.name),
                  selected: selected.contains(m.id),
                  onSelected: (value) => setState(
                    () => value ? selected.add(m.id) : selected.remove(m.id),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            selected.isEmpty
                ? 'Sin marcar ninguna: vale para cualquier comida.'
                : 'Solo se recomendará en las comidas marcadas.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          // Guardamos solo las comidas que siguen existiendo.
          onPressed: () => Navigator.pop(context, {
            for (final m in meals)
              if (selected.contains(m.id)) m.id,
          }),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
