import 'package:flutter/material.dart';

import '../models/food_stat.dart';
import '../models/week_summary.dart';

// Tres números grandes: media diaria, total y días registrados.
class WeekSummaryCard extends StatelessWidget {
  const WeekSummaryCard({super.key, required this.summary});

  final WeekSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        child: Row(
          children: [
            _Stat(value: '${summary.avgCalories}', label: 'kcal de media\nal día'),
            _Stat(value: '${summary.totalCalories}', label: 'kcal en\nla semana'),
            _Stat(value: '${summary.loggedDays}/7', label: 'días\nregistrados'),
          ],
        ),
      ),
    );
  }
}

// Una cifra grande con su etiqueta. Solo se usa en este archivo (por el _).
class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

// Los alimentos más registrados de la semana.
class TopFoodsCard extends StatelessWidget {
  const TopFoodsCard({super.key, required this.foods});

  final List<FoodStat> foods;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lo que más has comido', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            if (foods.isEmpty)
              Text(
                'Aún no hay alimentos registrados esta semana.',
                style: textTheme.bodyMedium,
              )
            else
              for (var i = 0; i < foods.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: Text('${i + 1}'),
                  ),
                  title: Text(foods[i].name),
                  subtitle: Text('${foods[i].calories} kcal en total'),
                  trailing: Text(
                    foods[i].times == 1 ? '1 vez' : '${foods[i].times} veces',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}