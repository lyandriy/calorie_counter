import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import '../models/pantry_item.dart';
import '../stores/pantry_store.dart';
import '../utils.dart';
import 'pantry_item_screen.dart';

// La pestaña "Despensa": lo que hay en casa.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  void _open(BuildContext context, {PantryItem? item}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PantryItemScreen(item: item)),
    );
  }

  void _delete(BuildContext context, PantryItem item) {
    pantryStore.remove(item.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.name} quitado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => pantryStore.save(item),
        ),
      ),
    );
  }

  // "Caduca hoy", "Caduca en 3 días", "Caducó hace 2 días"...
  static String _expiryText(BuildContext context, int days, DateTime date) {
    if (days < -1) return 'Caducó hace ${-days} días';
    if (days == -1) return 'Caducó ayer';
    if (days == 0) return 'Caduca hoy';
    if (days == 1) return 'Caduca mañana';
    if (days <= 7) return 'Caduca en $days días';
    return 'Caduca el ${MaterialLocalizations.of(context).formatMediumDate(date)}';
  }

  Widget _tile(BuildContext context, PantryItem item, DateTime today) {
    final colors = Theme.of(context).colorScheme;
    final days = item.daysLeft(today);
    final expiry = item.expiry;

    // Rojo si ya caducó, naranja (tertiary) si caduca en 3 días o menos.
    final Color? expiryColor = days == null
        ? null
        : days < 0
            ? colors.error
            : days <= 3
                ? colors.tertiary
                : null;

    final parts = <InlineSpan>[
      if (item.quantity != null) TextSpan(text: item.quantity),
      if (item.quantity != null && expiry != null) const TextSpan(text: ' · '),
      if (days != null && expiry != null)
        TextSpan(
          text: _expiryText(context, days, expiry),
          style: TextStyle(
            color: expiryColor,
            fontWeight: expiryColor != null ? FontWeight.bold : null,
          ),
        ),
    ];

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colors.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
      ),
      onDismissed: (_) => _delete(context, item),
      child: ListTile(
        leading: Icon(
          days != null && days < 0
              ? Icons.warning_amber_outlined
              : Icons.kitchen_outlined,
          color: expiryColor,
        ),
        title: Text(item.name),
        subtitle: parts.isEmpty ? null : Text.rich(TextSpan(children: parts)),
        onTap: () => _open(context, item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(leading: menuButton(context), title: const Text('Despensa')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('Añadir'),
      ),
      body: ListenableBuilder(
        listenable: pantryStore,
        builder: (context, _) {
          final items = pantryStore.items;
          final today = dateOnly(DateTime.now());

          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Apunta aquí lo que tienes en casa.\n'
                  'Si pones la fecha de caducidad, lo que caduca antes '
                  'saldrá primero.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  '${items.length} ${items.length == 1 ? 'producto' : 'productos'}'
                  ' · Desliza a la izquierda para quitar uno.',
                  style: textTheme.bodySmall,
                ),
              ),
              for (final item in items) _tile(context, item, today),
            ],
          );
        },
      ),
    );
  }
}
