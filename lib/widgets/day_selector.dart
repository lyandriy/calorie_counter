import 'package:flutter/material.dart';

import '../stores/diary.dart';
import '../theme.dart';
import '../utils.dart';

// El día que se está viendo, con flechas para cambiarlo: "‹ HOY · 29 NOV ›".
// Va en la barra superior de "Mi diario". Tocando la fecha se abre el calendario.
class DaySelector extends StatelessWidget {
  const DaySelector({super.key});

  static const List<String> _weekdays = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];

  String _label(BuildContext context) {
    final selected = diary.selectedDate;
    final today = dateOnly(DateTime.now());

    final String day;
    if (selected == today) {
      day = 'HOY';
    } else if (selected == addDays(today, -1)) {
      day = 'AYER';
    } else if (selected == addDays(today, 1)) {
      day = 'MAÑANA';
    } else {
      day = _weekdays[selected.weekday - 1];
    }

    var date = MaterialLocalizations.of(context).formatShortMonthDay(selected);
    if (selected.year != today.year) date = '$date ${selected.year}';
    return '$day · ${date.toUpperCase().replaceAll('.', '')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: diary,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Día anterior',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => diary.changeDay(-1),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.text,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 44),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: diary.selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) diary.selectDate(picked);
              },
              child: Text(_label(context), style: monoStyle(size: 14)),
            ),
            IconButton(
              tooltip: 'Día siguiente',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => diary.changeDay(1),
            ),
          ],
        );
      },
    );
  }
}
