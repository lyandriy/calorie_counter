import 'package:flutter/material.dart';

import '../screens/manage_supplements_screen.dart';
import '../stores/diary.dart';
import '../stores/supplements_store.dart';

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
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([diary, supplementsStore]),
      builder: (context, _) {
        final date = diary.selectedDate;
        final list = supplementsStore.supplements;
        final taken = supplementsStore.takenCount(date);
        final allTaken = list.isNotEmpty && taken == list.length;

        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.medication_outlined, color: colors.primary),
                    const SizedBox(width: 8),
                    Text('Suplementos', style: textTheme.titleMedium),
                    const Spacer(),
                    if (list.isNotEmpty)
                      Text(
                        '$taken / ${list.length}',
                        style: textTheme.titleSmall?.copyWith(
                          color: allTaken ? colors.primary : null,
                        ),
                      ),
                    IconButton(
                      tooltip: 'Editar mis suplementos',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _manage(context),
                    ),
                  ],
                ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 12, bottom: 4),
                    child: TextButton.icon(
                      onPressed: () => _manage(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir mis suplementos'),
                    ),
                  )
                else
                  for (final s in list)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: supplementsStore.isTaken(date, s.id),
                      onChanged: (value) =>
                          supplementsStore.setTaken(date, s.id, value ?? false),
                      title: Text(s.name),
                      subtitle: s.dose == null ? null : Text(s.dose!),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}
