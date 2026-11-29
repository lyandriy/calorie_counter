import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/diary_entry.dart';
import '../models/food.dart';
import '../utils.dart';
import 'labeled_dropdown.dart';

class QuantitySheet extends StatefulWidget {
  const QuantitySheet({
    super.key,
    required this.food,
    this.initial,
    this.preferredState,
  });

  final Food food;
  final Selection? initial; // si viene, estamos EDITANDO esa selección
  final String? preferredState; // el estado que se propone (si no se edita)

  @override
  State<QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<QuantitySheet> {
  late String state;
  late FoodUnit unit;
  late double amount;
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final preferred = widget.preferredState;
    state = initial?.state ??
        (preferred != null && widget.food.states.containsKey(preferred)
            ? preferred
            : widget.food.defaultState);
    unit = initial?.unit ?? widget.food.units.first;
    amount = initial?.amount ?? unit.defaultAmount;
    controller = TextEditingController(text: formatAmount(amount));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _selectUnit(FoodUnit newUnit) {
    setState(() {
      unit = newUnit;
      amount = newUnit.defaultAmount;
      controller.text = formatAmount(amount);
    });
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final textTheme = Theme.of(context).textTheme;

    // Reutilizamos DiaryEntry solo para calcular la vista previa.
    final preview = DiaryEntry(
      food: food,
      state: state,
      unit: unit,
      amount: amount,
      mealId: '',
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(food.name, style: textTheme.titleLarge),
            if (food.brand != null)
              Text(food.brand!, style: textTheme.bodySmall),
            const SizedBox(height: 16),
            // Solo mostramos los estados si hay más de uno.
            if (food.states.length > 1) ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final s in food.states.keys)
                    ChoiceChip(
                      label: Text(s),
                      selected: s == state,
                      onSelected: (_) => setState(() => state = s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                labelText: 'Cantidad',
                suffixText: unit.label,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  // Aceptamos coma o punto como separador decimal.
                  amount = double.tryParse(value.replaceAll(',', '.')) ?? 0;
                });
              },
            ),
            if (food.units.length > 1) ...[
              const SizedBox(height: 12),
              LabeledDropdown<String>(
                label: 'Medir en',
                value: unit.label,
                items: {for (final u in food.units) u.label: unitName(u.label)},
                onChanged: (label) => _selectUnit(
                  food.units.firstWhere((u) => u.label == label),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              '${preview.calories} kcal',
              style: textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'P ${preview.protein.toStringAsFixed(1)} g  ·  '
              'H ${preview.carbs.toStringAsFixed(1)} g  ·  '
              'G ${preview.fat.toStringAsFixed(1)} g  ·  '
              'F ${preview.fiber.toStringAsFixed(1)} g',
              style: textTheme.bodyMedium,
            ),
            if (preview.carbs > 0)
              Text(
                preview.sugars == null
                    ? 'Azúcares: sin datos'
                    : 'De los hidratos: azúcares '
                        '${preview.sugars!.toStringAsFixed(1)} g · complejos '
                        '${(preview.carbs - preview.sugars!).clamp(0, preview.carbs).toStringAsFixed(1)} g',
                style: textTheme.bodySmall,
              ),
            if (unit.gramsPerUnit != 1)
              Text(
                '≈ ${preview.grams.round()} g',
                style: textTheme.bodySmall,
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: amount > 0
                    ? () => Navigator.pop(
                          context,
                          (state: state, unit: unit, amount: amount),
                        )
                    : null,
                child: Text(widget.initial == null ? 'Añadir' : 'Guardar cambios'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Lo que devuelve el panel de cantidad: estado, unidad y cantidad elegidos.
typedef Selection = ({String state, FoodUnit unit, double amount});
