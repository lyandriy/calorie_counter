import 'package:flutter/material.dart';

import '../models/food.dart';
import '../theme.dart';

// Colores de cada macro, compartidos por toda la app (definidos en theme.dart).
const Color proteinColor = AppColors.protein;
const Color carbsColor = AppColors.carbs;
const Color fatColor = AppColors.fat;
const Color fiberColor = AppColors.fiber;

// La línea que va debajo de la barra de hidratos:
// "De los cuales azúcares 32 g · complejos 80 g (sin datos en 2 alimentos)".
class CarbSplitText extends StatelessWidget {
  const CarbSplitText({super.key, required this.split});

  final CarbSplit split;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final String text;
    if (!split.hasData && split.missing == 0) {
      return const SizedBox.shrink(); // no hay hidratos que repartir
    } else if (!split.hasData) {
      text = 'Azúcares: sin datos';
    } else {
      final missing = split.missing;
      text = 'De los cuales azúcares ${split.sugars.round()} g · '
          'complejos ${split.complex.round()} g'
          '${missing == 0 ? '' : ' (sin datos en $missing '
              '${missing == 1 ? 'alimento' : 'alimentos'})'}';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text, style: textTheme.bodySmall),
    );
  }
}

// Una barra de macro individual. La escribimos UNA vez y la usamos para cada macro.
class MacroBar extends StatelessWidget {
  const MacroBar({
    super.key,
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
  });

  final String label;
  final int consumed;
  final int goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textTheme.titleSmall),
            Text('$consumed / $goal g', style: textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: consumed / goal,
            minHeight: 10,
            color: color,
            backgroundColor: color.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }
}