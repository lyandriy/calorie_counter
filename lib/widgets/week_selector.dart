import 'package:flutter/material.dart';

import '../utils.dart';

class WeekSelector extends StatelessWidget {
  const WeekSelector({
    super.key,
    required this.monday,
    required this.onChanged,
  });

  final DateTime monday; // lunes de la semana que se muestra
  final ValueChanged<DateTime> onChanged; // avisa con el lunes de la nueva semana

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sunday = addDays(monday, 6);
    final isCurrentWeek = monday == startOfWeek(DateTime.now());

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(addDays(monday, -7)),
        ),
        SizedBox(
          width: 180,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${localizations.formatShortMonthDay(monday)} – '
                '${localizations.formatShortMonthDay(sunday)}',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (isCurrentWeek)
                Text('Esta semana', style: textTheme.bodySmall),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(addDays(monday, 7)),
        ),
      ],
    );
  }
}