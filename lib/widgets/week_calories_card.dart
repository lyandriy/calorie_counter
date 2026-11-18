import 'package:flutter/material.dart';

import '../models/day_totals.dart';
import '../utils.dart';

class WeekCaloriesCard extends StatelessWidget {
  const WeekCaloriesCard({super.key, required this.days, required this.goal});

  final List<DayTotals> days; // los 7 días, de lunes a domingo
  final int goal; // objetivo diario de calorías

  static const double _chartHeight = 160;
  static const List<String> _weekdayLetters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());

    // El valor más alto que hay que poder dibujar: el mayor entre el
    // objetivo y el mejor día. Dejamos un 20% de margen por arriba.
    var highest = goal;
    for (final d in days) {
      if (d.calories > highest) highest = d.calories;
    }
    final scale = highest * 1.2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Calorías por día', style: textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: _chartHeight,
              child: Stack(
                children: [
                  // Las 7 barras.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final day in days)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (day.hasEntries)
                                Text('${day.calories}',
                                    style: textTheme.labelSmall),
                              const SizedBox(height: 2),
                              Container(
                                // Altura proporcional a las calorías.
                                height: day.hasEntries
                                    ? _chartHeight * day.calories / scale
                                    : 3,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: !day.hasEntries
                                      ? colors.surfaceContainerHighest
                                      : day.calories > goal
                                          ? colors.error
                                          : colors.primary,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  // La línea del objetivo, a la altura que le corresponde.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: _chartHeight * goal / scale,
                    child: Container(height: 1.5, color: colors.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Las letras de los días (el de hoy, resaltado).
            Row(
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Text(
                      _weekdayLetters[i],
                      textAlign: TextAlign.center,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight:
                            days[i].date == today ? FontWeight.bold : null,
                        color: days[i].date == today ? colors.primary : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'La línea marca tu objetivo ($goal kcal). '
              'En rojo, los días que lo superas.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}