import 'package:flutter/material.dart';

import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import 'meal_edit_screen.dart';

// Lista de comidas con botón para crear una nueva.
class ManageMealsScreen extends StatelessWidget {
  const ManageMealsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis comidas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MealEditScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Añadir comida'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([mealsStore, goalsStore]),
        builder: (context, _) {
          final meals = mealsStore.meals;
          final total = meals.fold(0, (sum, m) => sum + m.goalCalories);
          final daily = goalsStore.goals.calories;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Text(
                meals.isEmpty
                    ? 'No tienes ninguna comida. ¡Añade la primera!'
                    : 'Tus comidas suman $total kcal (objetivo diario: $daily kcal).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final meal in meals)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: Icon(meal.icon, color: colors.onPrimaryContainer),
                  ),
                  title: Text(meal.name),
                  subtitle: Text(
                    '${meal.goalCalories} kcal · P ${meal.goalProtein} g · '
                    'H ${meal.goalCarbs} g · G ${meal.goalFat} g · '
                    'F ${meal.goalFiber} g',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MealEditScreen(meal: meal),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

