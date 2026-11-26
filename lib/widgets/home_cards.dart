import 'package:flutter/material.dart';

import '../models/meal.dart';
import '../screens/add_food_screen.dart';
import '../screens/manage_meals_screen.dart';
import '../screens/meal_detail_screen.dart';
import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import 'macro_bar.dart';

class CaloriesSummaryCard extends StatelessWidget {
  const CaloriesSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([diary, goalsStore]),
      builder: (context, _) {
        final int goal = goalsStore.goals.calories;
        final int consumed = diary.totalCalories;
        final int remaining = goal - consumed;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: (consumed / goal).clamp(0.0, 1.0).toDouble(),
                          strokeWidth: 12,
                          strokeCap: StrokeCap.round,
                          backgroundColor: colors.primaryContainer,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$remaining',
                            style: textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text('kcal restantes', style: textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Objetivo', style: textTheme.bodySmall),
                    Text('$goal kcal', style: textTheme.titleMedium),
                    const SizedBox(height: 16),
                    Text('Consumido', style: textTheme.bodySmall),
                    Text('$consumed kcal', style: textTheme.titleMedium),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MacrosCard extends StatelessWidget {
  const MacrosCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([diary, goalsStore]),
      builder: (context, _) {
        final goals = goalsStore.goals;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                MacroBar(
                  label: 'Proteínas',
                  consumed: diary.totalProtein.round(),
                  goal: goals.protein,
                  color: const Color(0xFFE5574F),
                ),
                const SizedBox(height: 16),
                MacroBar(
                  label: 'Hidratos',
                  consumed: diary.totalCarbs.round(),
                  goal: goals.carbs,
                  color: const Color(0xFFF2A93B),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CarbSplitText(split: diary.totalCarbSplit),
                ),
                const SizedBox(height: 16),
                MacroBar(
                  label: 'Grasas',
                  consumed: diary.totalFat.round(),
                  goal: goals.fat,
                  color: const Color(0xFF4F8FE5),
                ),
                const SizedBox(height: 16),
                MacroBar(
                  label: 'Fibra',
                  consumed: diary.totalFiber.round(),
                  goal: goals.fiber,
                  color: fiberColor,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


class MealsCard extends StatelessWidget {
  const MealsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([diary, mealsStore]),
      builder: (context, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 24, right: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Comidas',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Gestionar comidas',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ManageMealsScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                for (final meal in mealsStore.meals) MealTile(meal: meal),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MealTile extends StatelessWidget {
  const MealTile({super.key, required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final int consumed = diary.caloriesFor(meal);
    final bool overGoal = consumed > meal.goalCalories;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        child: Icon(meal.icon, color: colors.onPrimaryContainer),
      ),
      title: Text(meal.name),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MealDetailScreen(meal: meal)),
        );
      },
      subtitle: Text(
        '$consumed / ${meal.goalCalories} kcal',
        style: TextStyle(color: overGoal ? colors.error : null),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.add_circle_outline),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddFoodScreen(meal: meal)),
          );
        },
      ),
    );
  }
}

