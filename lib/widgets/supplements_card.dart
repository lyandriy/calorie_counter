import 'package:flutter/material.dart';

import '../screens/manage_supplements_screen.dart';
import '../stores/diary.dart';
import '../stores/supplements_store.dart';
import '../theme.dart';
import 'icon_tile.dart';

// La tarjeta del diario: marcar los suplementos tomados el día seleccionado.
class SupplementsCard extends StatelessWidget {
  const SupplementsCard({super.key});

  void _manage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ManageSupplementsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([diary, supplementsStore]),
      builder: (context, _) {
        final date = diary.selectedDate;
        final list = supplementsStore.supplements;
        final taken = supplementsStore.takenCount(date);
        final allTaken = list.isNotEmpty && taken == list.length;

        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 6, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  icon: Icons.medication_rounded,
                  color: AppColors.accent,
                  title: 'Suplementos',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (list.isNotEmpty)
                        Text(
                          '$taken/${list.length}',
                          style: monoStyle(
                            color: allTaken ? AppColors.accent : AppColors.text,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Editar mis suplementos',
                        icon: const Icon(Icons.edit_rounded, size: 20),
                        onPressed: () => _manage(context),
                      ),
                    ],
                  ),
                ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: TextButton.icon(
                      onPressed: () => _manage(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Añadir mis suplementos'),
                    ),
                  )
                else
                  for (final s in list)
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      padding: const EdgeInsets.only(right: 12),
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: supplementsStore.isTaken(date, s.id),
                        onChanged: (value) =>
                            supplementsStore.setTaken(date, s.id, value ?? false),
                        title: Text(s.name, style: const TextStyle(fontSize: 14)),
                        secondary: s.dose == null
                            ? null
                            : Text(
                                s.dose!,
                                style: monoStyle(size: 12, color: AppColors.textMuted),
                              ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}
