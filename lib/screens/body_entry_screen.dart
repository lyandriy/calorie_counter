import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/body_entry.dart';
import '../stores/body_store.dart';
import '../utils.dart';

// Apuntar (o corregir) las medidas de un día.
class BodyEntryScreen extends StatefulWidget {
  const BodyEntryScreen({super.key, this.date});

  final DateTime? date; // el día a editar; null = hoy

  @override
  State<BodyEntryScreen> createState() => _BodyEntryScreenState();
}

class _BodyEntryScreenState extends State<BodyEntryScreen> {
  // Un campo de texto por cada medida.
  final Map<BodyMetric, TextEditingController> controllers = {
    for (final m in BodyMetric.values) m: TextEditingController(),
  };
  late DateTime date;

  @override
  void initState() {
    super.initState();
    date = dateOnly(widget.date ?? DateTime.now());
    _loadFor(date);
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // Rellena los campos con el registro de ese día (o los deja vacíos).
  void _loadFor(DateTime day) {
    final existing = bodyStore.entryOn(day);
    for (final m in BodyMetric.values) {
      final v = existing?[m];
      controllers[m]!.text = v == null ? '' : formatDecimal(v);
    }
  }

  // El número escrito (acepta coma o punto). null = vacío o no válido.
  double? _value(BodyMetric m) {
    final text = controllers[m]!.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  // El aviso de un campo, o null si está vacío o bien.
  String? _error(BodyMetric m) {
    if (controllers[m]!.text.trim().isEmpty) return null;

    final v = _value(m);
    if (v == null) return 'Escribe un número';
    if (v < m.min || v > m.max) {
      return 'Revisa el valor (entre ${formatDecimal(m.min)} y '
          '${formatDecimal(m.max)} ${m.unit})';
    }
    return null;
  }

  // Se puede guardar si hay al menos una medida y ninguna tiene errores.
  bool get _canSave {
    var anyValue = false;
    for (final m in BodyMetric.values) {
      if (_error(m) != null) return false;
      if (_value(m) != null) anyValue = true;
    }
    return anyValue;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: dateOnly(DateTime.now()),
    );
    if (picked != null) {
      setState(() {
        date = dateOnly(picked);
        _loadFor(date); // si ese día ya tiene registro, lo carga
      });
    }
  }

  void _save() {
    final values = <BodyMetric, double>{};
    for (final m in BodyMetric.values) {
      final v = _value(m);
      if (v != null) values[m] = v;
    }
    bodyStore.save(BodyEntry(date: date, values: values));
    Navigator.pop(context);
  }

  void _delete() {
    final old = bodyStore.entryOn(date);
    if (old == null) return;

    bodyStore.remove(date);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Registro eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => bodyStore.save(old),
        ),
      ),
    );
    Navigator.pop(context);
  }

  String _dateLabel(BuildContext context) {
    final today = dateOnly(DateTime.now());
    if (date == today) return 'Hoy';
    if (date == addDays(today, -1)) return 'Ayer';
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final exists = bodyStore.entryOn(date) != null;

    return Scaffold(
      appBar: AppBar(title: Text(exists ? 'Editar registro' : 'Nuevo registro')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(_dateLabel(context)),
            subtitle: Text(
              exists
                  ? 'Ya hay un registro de este día: se actualizará'
                  : 'Toca para cambiar la fecha',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickDate,
          ),
          const Divider(),
          const SizedBox(height: 8),
          Text(
            'Todos los campos son opcionales: apunta solo lo que midas.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (final m in BodyMetric.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextField(
                controller: controllers[m],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  labelText: m.label,
                  suffixText: m.unit,
                  errorText: _error(m),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: Text(exists ? 'Actualizar' : 'Guardar'),
          ),
          if (exists)
            TextButton.icon(
              onPressed: _delete,
              icon: Icon(Icons.delete_outline, color: colors.error),
              label: Text(
                'Eliminar registro',
                style: TextStyle(color: colors.error),
              ),
            ),
        ],
      ),
    );
  }
}