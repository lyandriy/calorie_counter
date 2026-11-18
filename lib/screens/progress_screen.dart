import 'package:flutter/material.dart';

import '../models/food_stat.dart';
import '../models/week_summary.dart';
import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import '../utils.dart';
import '../widgets/week_calories_card.dart';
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
      appBar: AppBar(title: const Text('Progreso')),
      body: ListenableBuilder(
        listenable: Listenable.merge([diary, goalsStore, mealsStore]),
        builder: (context, _) {
          final week = diary.weekTotals(monday);
          final entries = diary.entriesInWeek(monday);
          final summary = WeekSummary.fromDays(week);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WeekSelector(
                monday: monday,
                onChanged: (value) => setState(() => monday = value),
              ),
              const SizedBox(height: 8),
              WeekCaloriesCard(days: week, goal: goalsStore.goals.calories),
              const SizedBox(height: 16),
              WeekSummaryCard(summary: summary),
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