import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import '../models/food_stat.dart';
import '../models/week_summary.dart';
import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import '../stores/water_store.dart';
import '../utils.dart';
import '../widgets/week_bars_card.dart';
import '../widgets/week_food_list_card.dart';
import '../widgets/week_selector.dart';
import '../widgets/week_stats_cards.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  DateTime monday = startOfWeek(DateTime.now());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: menuButton(context), title: const Text('Progreso')),
      body: ListenableBuilder(
        listenable: Listenable.merge([diary, goalsStore, mealsStore, waterStore]),
        builder: (context, _) {
          final goals = goalsStore.goals;
          final week = diary.weekTotals(monday);
          final entries = diary.entriesInWeek(monday);
          final summary = WeekSummary.fromDays(week);
          final dates = [for (final d in week) d.date];

          // El agua de cada día, y su media (solo de los días con registros).
          final waterByDay = [for (final d in dates) waterStore.totalOn(d)];
          final waterLogged = waterByDay.where((ml) => ml > 0).toList();
          final waterAverage = waterLogged.isEmpty
              ? 0
              : (waterLogged.fold(0, (a, b) => a + b) / waterLogged.length)
                  .round();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WeekSelector(
                monday: monday,
                onChanged: (value) => setState(() => monday = value),
              ),
              const SizedBox(height: 8),
              WeekBarsCard(
                title: 'Calorías por día',
                dates: dates,
                values: [
                  for (final d in week)
                    d.hasEntries ? d.calories.toDouble() : null,
                ],
                goal: goals.calories,
                unit: 'kcal',
                highlightOverGoal: true,
              ),
              const SizedBox(height: 16),
              WeekSummaryCard(summary: summary),
              const SizedBox(height: 16),
              WeekBarsCard(
                title: 'Agua por día',
                dates: dates,
                values: [
                  for (final ml in waterByDay) ml > 0 ? ml.toDouble() : null,
                ],
                goal: goals.water,
                unit: 'ml',
                summary: waterLogged.isEmpty
                    ? 'Sin registros esta semana'
                    : 'Media: $waterAverage ml al día · '
                        '${waterLogged.length}/7 días registrados',
              ),
              const SizedBox(height: 16),
              TopFoodsCard(foods: FoodStat.top(entries)),
              const SizedBox(height: 16),
              WeekFoodListCard(
                days: week,
                entries: entries,
                meals: mealsStore.meals,
              ),
            ],
          );
        },
      ),
    );
  }
}