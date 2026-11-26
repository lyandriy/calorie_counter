import 'package:flutter/material.dart';

import '../utils.dart';

// Gráfico de barras de una semana: un valor por día y una línea con el objetivo.
class WeekBarsCard extends StatelessWidget {
  const WeekBarsCard({
    super.key,
    required this.title,
    required this.dates,
    required this.values,
    required this.goal,
    required this.unit,
    this.highlightOverGoal = false,
    this.summary,
  });

  final String title;
  final List<DateTime> dates; // los 7 días, de lunes a domingo
  final List<double?> values; // uno por día; null = sin registros
  final int goal;
  final String unit;
  final bool highlightOverGoal; // en rojo los días que superan el objetivo
  final String? summary; // una línea de resumen bajo el título

  static const double _chartHeight = 160;
  static const List<String> _weekdayLetters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());

    // El valor más alto que hay que poder dibujar: el mayor entre el objetivo
    // y el mejor día. Dejamos un 20 % de margen por arriba.
    var highest = goal.toDouble();
    for (final v in values) {
      if (v != null && v > highest) highest = v;
    }
    final scale = highest * 1.2;

    final note = highlightOverGoal
        ? 'La línea marca tu objetivo ($goal $unit). '
            'En rojo, los días que lo superas.'
        : 'La línea marca tu objetivo ($goal $unit).';
    final summaryText = summary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleMedium),
            if (summaryText != null) ...[
              const SizedBox(height: 2),
              Text(summaryText, style: textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: _chartHeight,
              child: Stack(
                children: [
                  // Las 7 barras.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final value in values)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (value != null)
                                Text(
                                  '${value.round()}',
                                  style: textTheme.labelSmall,
                                ),
                              const SizedBox(height: 2),
                              Container(
                                // Altura proporcional al valor.
                                height: value != null
                                    ? _chartHeight * value / scale
                                    : 3,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: value == null
                                      ? colors.surfaceContainerHighest
                                      : (highlightOverGoal && value > goal)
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
                for (var i = 0; i < dates.length; i++)
                  Expanded(
                    child: Text(
                      _weekdayLetters[i],
                      textAlign: TextAlign.center,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight:
                            dates[i] == today ? FontWeight.bold : null,
                        color: dates[i] == today ? colors.primary : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(note, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}