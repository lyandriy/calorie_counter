import 'package:flutter/material.dart';

import '../models/day_totals.dart';
import '../models/diary_entry.dart';
import '../models/meal.dart';
import '../utils.dart';

class WeekFoodListCard extends StatelessWidget {
  const WeekFoodListCard({
    super.key,
    required this.days,
    required this.entries,
    required this.meals,
  });

  final List<DayTotals> days; // los 7 días de la semana
  final List<DiaryEntry> entries; // todas las entradas de la semana
  final List<Meal> meals; // para ordenar por comida y mostrar su nombre

  static const List<String> _weekdayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final loggedDays = days.where((d) => d.hasEntries).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Todo lo que has comido', style: textTheme.titleMedium),
            if (loggedDays.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Aún no hay alimentos registrados esta semana.',
                style: textTheme.bodyMedium,
              ),
            ] else
              for (final day in loggedDays) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_weekdayNames[day.date.weekday - 1]} ${day.date.day}',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    Text('${day.calories} kcal', style: textTheme.labelLarge),
                  ],
                ),
                const Divider(height: 16),
                // Por cada comida (en su orden), los alimentos de ese día.
                for (final meal in meals)
                  for (final entry in entries.where(
                    (e) => dateOnly(e.date) == day.date && e.mealId == meal.id,
                  ))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(entry.food.name),
                      subtitle: Text(_detail(entry, meal)),
                      trailing: Text('${entry.calories} kcal'),
                    ),
              ],
          ],
        ),
      ),
    );
  }

  // "2 ud. · Frito · Desayuno"
  String _detail(DiaryEntry entry, Meal meal) {
    final state = entry.food.states.length > 1 ? ' · ${entry.state}' : '';
    return '${formatAmount(entry.amount)} ${entry.unit.label}$state · ${meal.name}';
  }
}