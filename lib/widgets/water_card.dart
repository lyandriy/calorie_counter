import 'package:flutter/material.dart';

import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/water_store.dart';
import '../theme.dart';
import '../utils.dart';
import 'icon_tile.dart';
import 'water_amount_dialog.dart';

class WaterCard extends StatelessWidget {
  const WaterCard({super.key});

  static const int _glassMl = 250; // cada vaso del dibujo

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

  Widget _quickButton(String label, VoidCallback onPressed) {
    return Expanded(
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          backgroundColor: AppColors.water.withValues(alpha: 0.18),
          foregroundColor: const Color(0xFFA9CBFF),
          textStyle: const TextStyle(fontFamily: 'IBMPlexSans', fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // El agua sigue al día que estés viendo, y al objetivo.
      listenable: Listenable.merge([diary, waterStore, goalsStore]),
      builder: (context, _) {
        final date = diary.selectedDate;
        final total = waterStore.totalOn(date);
        final goal = goalsStore.goals.water;

        // Un vaso por cada 250 ml del objetivo (entre 1 y 12, para que quepan).
        final glasses = (goal / _glassMl).round().clamp(1, 12);
        final full = (total / _glassMl).floor().clamp(0, glasses);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                SectionHeader(
                  icon: Icons.water_drop_rounded,
                  color: AppColors.water,
                  title: 'Agua',
                  trailing: Text(
                    '${formatThousands(total)}/${formatThousands(goal)} ml',
                    style: monoStyle(),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  label: '$full de $glasses vasos',
                  child: Row(
                    children: [
                      for (var i = 0; i < glasses; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 28,
                            decoration: BoxDecoration(
                              color: i < full ? AppColors.water : AppColors.track,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _quickButton('+250 ml', () => waterStore.add(date, 250)),
                    const SizedBox(width: 8),
                    _quickButton('+500 ml', () => waterStore.add(date, 500)),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Otra cantidad',
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      onPressed: () => _addCustom(context),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Deshacer el último',
                      icon: const Icon(Icons.undo_rounded, size: 20),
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
