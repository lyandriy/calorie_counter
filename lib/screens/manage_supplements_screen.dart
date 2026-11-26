import 'package:flutter/material.dart';

import '../models/supplement.dart';
import '../stores/supplements_store.dart';

// La lista de suplementos que tomas: añadir, editar, borrar y ordenar.
class ManageSupplementsScreen extends StatelessWidget {
  const ManageSupplementsScreen({super.key});

  Future<void> _edit(BuildContext context, {Supplement? supplement}) async {
    final result = await showDialog<Supplement>(
      context: context,
      builder: (context) => _SupplementDialog(supplement: supplement),
    );
    if (result != null) supplementsStore.save(result);
  }

  void _delete(BuildContext context, Supplement s, int index) {
    supplementsStore.remove(s.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${s.name} eliminado'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => supplementsStore.restore(s, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis suplementos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Añadir'),
      ),
      body: ListenableBuilder(
        listenable: supplementsStore,
        builder: (context, _) {
          final list = supplementsStore.supplements;

          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Añade los suplementos que tomas (vitaminas, minerales, '
                  'creatina…). Luego podrás marcarlos cada día en tu diario.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  'Toca uno para editarlo. Arrastra ≡ para cambiar el orden.',
                  style: textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: ReorderableListView(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: 88),
                  onReorderItem: supplementsStore.reorder,
                  children: [
                    for (var i = 0; i < list.length; i++)
                      ListTile(
                        key: ValueKey(list[i].id),
                        leading: ReorderableDragStartListener(
                          index: i,
                          child: const Icon(Icons.drag_handle),
                        ),
                        title: Text(list[i].name),
                        subtitle:
                            list[i].dose == null ? null : Text(list[i].dose!),
                        onTap: () => _edit(context, supplement: list[i]),
                        trailing: IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(context, list[i], i),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// El diálogo para crear o editar un suplemento.
class _SupplementDialog extends StatefulWidget {
  const _SupplementDialog({this.supplement});

  final Supplement? supplement;

  @override
  State<_SupplementDialog> createState() => _SupplementDialogState();
}

class _SupplementDialogState extends State<_SupplementDialog> {
  late final TextEditingController name =
      TextEditingController(text: widget.supplement?.name ?? '');
  late final TextEditingController dose =
      TextEditingController(text: widget.supplement?.dose ?? '');

  @override
  void dispose() {
    name.dispose();
    dose.dispose();
    super.dispose();
  }

  void _save() {
    final n = name.text.trim();
    if (n.isEmpty) return;
    final d = dose.text.trim();
    Navigator.pop(
      context,
      Supplement(
        id: widget.supplement?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: n,
        dose: d.isEmpty ? null : d,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.supplement == null ? 'Nuevo suplemento' : 'Editar suplemento',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              hintText: 'Por ejemplo: Vitamina D',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: dose,
            decoration: const InputDecoration(
              labelText: 'Dosis (opcional)',
              hintText: 'Por ejemplo: 1 cápsula, 2000 UI, 5 g',
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: name.text.trim().isEmpty ? null : _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
