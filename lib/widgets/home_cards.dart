import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../models/food.dart';
import '../models/meal.dart';
import '../screens/add_food_screen.dart';
import '../screens/manage_meals_screen.dart';
import '../screens/meal_detail_screen.dart';
import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import '../theme.dart';
import '../utils.dart';
import 'icon_tile.dart';

// Las tarjetas de "Mi diario" (estilo oscuro y compacto, iconos en baldosas).

class CaloriesSummaryCard extends StatelessWidget {
  const CaloriesSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([diary, goalsStore, mealsStore]),
      builder: (context, _) {
        final int goal = goalsStore.goals.calories;
        final int consumed = diary.totalCalories;
        final int remaining = goal - consumed;
        final bool over = remaining < 0;

        // La barra se reparte por comidas, cada una con su color.
        // Si te pasas del objetivo, la barra entera representa lo consumido.
        final int scale = consumed > goal ? consumed : goal;
        final parts = [
          for (final meal in mealsStore.meals)
            (color: meal.color, kcal: diary.caloriesFor(meal)),
        ].where((p) => p.kcal > 0).toList();
        final int empty = scale - parts.fold(0, (sum, p) => sum + p.kcal);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    const IconTile(
                      icon: Icons.local_fire_department_rounded,
                      color: AppColors.carbs,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CALORÍAS', style: sectionLabelStyle),
                          Text.rich(
                            TextSpan(
                              text: formatThousands(consumed),
                              style: monoStyle(size: 30, weight: FontWeight.w600),
                              children: [
                                TextSpan(
                                  text: ' / ${formatThousands(goal)}',
                                  style: monoStyle(size: 15, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          over ? 'Te pasas' : 'Quedan',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        Text(
                          formatThousands(remaining.abs()),
                          style: monoStyle(
                            size: 20,
                            weight: FontWeight.w600,
                            color: over ? AppColors.error : AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 12,
                    child: ColoredBox(
                      color: AppColors.border,
                      child: Row(
                        children: [
                          for (var i = 0; i < parts.length; i++) ...[
                            if (i > 0) const SizedBox(width: 2),
                            Expanded(
                              flex: parts[i].kcal,
                              child: ColoredBox(color: parts[i].color),
                            ),
                          ],
                          if (empty > 0) Expanded(flex: empty, child: const SizedBox()),
                        ],
                      ),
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
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Column(
              children: [
                const SectionHeader(
                  icon: Icons.pie_chart_rounded,
                  color: AppColors.violet,
                  title: 'Macros',
                ),
                const SizedBox(height: 8),
                MacroRow(
                  label: 'Proteínas',
                  value: diary.totalProtein,
                  goal: goals.protein,
                  color: AppColors.protein,
                ),
                MacroRow(
                  label: 'Hidratos',
                  value: diary.totalCarbs,
                  goal: goals.carbs,
                  color: AppColors.carbs,
                  below: CarbSplitRow(split: diary.totalCarbSplit),
                ),
                MacroRow(
                  label: 'Grasas',
                  value: diary.totalFat,
                  goal: goals.fat,
                  color: AppColors.fat,
                ),
                MacroRow(
                  label: 'Fibra',
                  value: diary.totalFiber,
                  goal: goals.fiber,
                  color: AppColors.fiber,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Una fila de la tabla de macros: nombre · barra fina · "92/140 g".
class MacroRow extends StatelessWidget {
  const MacroRow({
    super.key,
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
    this.below,
  });

  final String label;
  final double value; // gramos
  final int goal;
  final Color color;
  final Widget? below; // una línea extra debajo (los azúcares, en los hidratos)

  @override
  Widget build(BuildContext context) {
    final consumed = value.round();
    final fraction = goal <= 0 ? 0.0 : (value / goal).clamp(0.0, 1.0).toDouble();

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 84,
                child: Text(label, style: const TextStyle(fontSize: 14)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 4,
                    color: color,
                    backgroundColor: AppColors.track,
                  ),
                ),
              ),
              SizedBox(
                width: 84,
                child: Text(
                  '$consumed/$goal g',
                  textAlign: TextAlign.right,
                  style: monoStyle(
                    color: consumed > goal ? AppColors.error : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          ?below,
        ],
      ),
    );
  }
}

// Debajo de los hidratos: "azúcares 38 · complejos 110 · 1 sin dato".
class CarbSplitRow extends StatelessWidget {
  const CarbSplitRow({super.key, required this.split});

  final CarbSplit split;

  @override
  Widget build(BuildContext context) {
    if (!split.hasData && split.missing == 0) return const SizedBox.shrink();

    const style = TextStyle(fontSize: 12, color: AppColors.textMuted);
    final missing = split.missing;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          const SizedBox(width: 84),
          Expanded(
            child: Text(
              split.hasData
                  ? 'azúcares ${split.sugars.round()} · complejos ${split.complex.round()}'
                  : 'azúcares: sin datos',
              style: style,
            ),
          ),
          if (split.hasData && missing > 0)
            Text('$missing sin dato${missing == 1 ? '' : 's'}', style: style),
        ],
      ),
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
            padding: const EdgeInsets.fromLTRB(18, 4, 6, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('COMIDAS', style: sectionLabelStyle)),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, size: 20),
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
    final entries = diary.entriesFor(meal);
    final int consumed = diary.caloriesFor(meal);
    final bool overGoal = consumed > meal.goalCalories;

    String grams(double Function(DiaryEntry e) of) =>
        entries.fold(0.0, (sum, e) => sum + of(e)).round().toString();

    final subtitle = entries.isEmpty
        ? 'Sin alimentos'
        : '${entries.length} ${entries.length == 1 ? 'alimento' : 'alimentos'} · '
            'P ${grams((e) => e.protein)} · H ${grams((e) => e.carbs)} · '
            'G ${grams((e) => e.fat)}';

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MealDetailScreen(meal: meal)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              IconTile(icon: meal.icon, color: meal.color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Text(
                '$consumed/${meal.goalCalories}',
                style: monoStyle(color: overGoal ? AppColors.error : AppColors.text),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_rounded, color: AppColors.accent),
                tooltip: 'Añadir a ${meal.name}',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => AddFoodScreen(meal: meal)),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
