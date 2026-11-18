import 'package:flutter/material.dart';

import '../stores/diary.dart';
import '../utils.dart';

class DaySelector extends StatelessWidget {
  const DaySelector({super.key});

  String _label(BuildContext context) {
    final selected = diary.selectedDate;
    final today = dateOnly(DateTime.now());

    if (selected == today) return 'Hoy';
    if (selected == addDays(today, -1)) return 'Ayer';
    if (selected == addDays(today, 1)) return 'Mañana';
    return MaterialLocalizations.of(context).formatMediumDate(selected);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: diary,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => diary.changeDay(-1),
            ),
            TextButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: diary.selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) diary.selectDate(picked);
              },
              child: Text(
                _label(context),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => diary.changeDay(1),
            ),
          ],
        );
      },
    );
  }
}
