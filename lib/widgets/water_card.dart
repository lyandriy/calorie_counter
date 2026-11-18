import 'package:flutter/material.dart';

import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/water_store.dart';
import 'water_amount_dialog.dart';

class WaterCard extends StatelessWidget {
  const WaterCard({super.key});

  Future<void> _addCustom(BuildContext context) async {
    final ml = await showDialog<int>(
      context: context,
      builder: (context) => const WaterAmountDialog(),
    );
    if (ml != null) waterStore.add(diary.selectedDate, ml);
  }

  // Quita lo último que apuntaste y ofrece deshacerlo.
  void _undo(BuildContext context) {
    final date = diary.selectedDate;
    final removed = waterStore.removeLast(date);
    if (removed == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Quitados $removed ml'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => waterStore.add(date, removed),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      // El agua sigue al día que estés viendo, y al objetivo.
      listenable: Listenable.merge([diary, waterStore, goalsStore]),
      builder: (context, _) {
        final date = diary.selectedDate;
        final total = waterStore.totalOn(date);
        final goal = goalsStore.goals.water;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.water_drop_outlined, color: colors.primary),
                    const SizedBox(width: 8),
                    Text('Agua', style: textTheme.titleMedium),
                    const Spacer(),
                    Text('$total / $goal ml', style: textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (total / goal).clamp(0.0, 1.0).toDouble(),
                    minHeight: 10,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => waterStore.add(date, 250),
                      child: const Text('+250 ml'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => waterStore.add(date, 500),
                      child: const Text('+500 ml'),
                    ),
                    OutlinedButton(
                      onPressed: () => _addCustom(context),
                      child: const Text('Otra cantidad'),
                    ),
                    IconButton(
                      tooltip: 'Deshacer el último',
                      icon: const Icon(Icons.undo),
                      onPressed: total == 0 ? null : () => _undo(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}