import 'package:flutter/material.dart';

import '../models/food.dart';
import '../models/pantry_item.dart';
import '../stores/pantry_store.dart';
import '../utils.dart';
import 'food_picker_screen.dart';

// Añadir o editar algo de la despensa.
class PantryItemScreen extends StatefulWidget {
  const PantryItemScreen({super.key, this.item});

  final PantryItem? item; // null = producto nuevo

  @override
  State<PantryItemScreen> createState() => _PantryItemScreenState();
}

class _PantryItemScreenState extends State<PantryItemScreen> {
  late final String id;
  late final TextEditingController nameController;
  late final TextEditingController quantityController;
  DateTime? expiry;
  Food? food;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    id = item?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    nameController = TextEditingController(text: item?.name ?? '');
    quantityController = TextEditingController(text: item?.quantity ?? '');
    expiry = item?.expiry;
    food = item?.food;
  }

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  bool get _canSave => nameController.text.trim().isNotEmpty;

  Future<void> _pickFood() async {
    final picked = await Navigator.push<Food>(
      context,
      MaterialPageRoute(builder: (context) => const FoodPickerScreen()),
    );
    if (picked == null) return;
    setState(() {
      food = picked;
      nameController.text = picked.name;
    });
  }

  Future<void> _pickExpiry() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: expiry ?? addDays(today, 7),
      firstDate: addDays(today, -365),
      lastDate: addDays(today, 365 * 5),
      helpText: 'Fecha de caducidad',
    );
    if (picked != null) setState(() => expiry = dateOnly(picked));
  }

  void _save() {
    final name = nameController.text.trim();
    final quantity = quantityController.text.trim();
    pantryStore.save(
      PantryItem(
        id: id,
        name: name,
        quantity: quantity.isEmpty ? null : quantity,
        expiry: expiry,
        // Si se cambió el nombre a mano, ya no es ese alimento.
        food: food != null && food!.name == name ? food : null,
      ),
    );
    Navigator.pop(context);
  }

  void _delete() {
    final old = widget.item!;
    pantryStore.remove(old.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${old.name} quitado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => pantryStore.save(old),
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final editing = widget.item != null;
    final date = expiry;

    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Editar producto' : 'Añadir a la despensa')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: nameController,
            autofocus: !editing,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nombre',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Elegir de mis alimentos',
                icon: const Icon(Icons.search),
                onPressed: _pickFood,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: quantityController,
            decoration: const InputDecoration(
              labelText: 'Cantidad (opcional)',
              hintText: 'Por ejemplo: 2 bricks, 500 g, media bolsa',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(
              date == null
                  ? 'Sin fecha de caducidad'
                  : 'Caduca el ${localizations.formatMediumDate(date)}',
            ),
            subtitle: const Text('Toca para elegir la fecha'),
            trailing: date == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: 'Quitar fecha',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => expiry = null),
                  ),
            onTap: _pickExpiry,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: Text(editing ? 'Guardar cambios' : 'Añadir'),
          ),
          if (editing)
            TextButton.icon(
              onPressed: _delete,
              icon: Icon(Icons.delete_outline, color: colors.error),
              label: Text(
                'Quitar de la despensa',
                style: TextStyle(color: colors.error),
              ),
            ),
        ],
      ),
    );
  }
}
