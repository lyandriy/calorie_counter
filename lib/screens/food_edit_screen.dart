import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/food.dart';
import '../stores/favorites_store.dart';
import '../stores/foods_store.dart';
import '../utils.dart';
import '../widgets/labeled_dropdown.dart';

// Crear un alimento propio o corregir uno guardado.
class FoodEditScreen extends StatefulWidget {
  const FoodEditScreen({super.key, this.food, this.initialName = ''});

  final Food? food; // null = crear uno nuevo
  final String initialName; // nombre propuesto al crear

  @override
  State<FoodEditScreen> createState() => _FoodEditScreenState();
}

class _FoodEditScreenState extends State<FoodEditScreen> {
  late final TextEditingController name;
  late final TextEditingController brand;
  late final TextEditingController calories;
  late final TextEditingController protein;
  late final TextEditingController carbs;
  late final TextEditingController fat;
  late final TextEditingController fiber;
  late final TextEditingController sugars;
  late final TextEditingController homeAmount;

  late String baseUnit; // 'g' o 'ml'
  late String homeUnit; // '' = ninguna medida casera
  late final List<String> measureOptions;
  String? nameError;

  @override
  void initState() {
    super.initState();
    final f = widget.food;
    final n = f?.defaultNutrition;
    // La medida casera (aparte de g/ml), si el alimento ya la tiene.
    final extra = (f != null && f.units.length > 1) ? f.units[1] : null;

    name = TextEditingController(text: f?.name ?? widget.initialName);
    brand = TextEditingController(text: f?.brand ?? '');
    calories = TextEditingController(text: n == null ? '' : '${n.calories}');
    protein = TextEditingController(text: n == null ? '' : formatAmount(n.protein));
    carbs = TextEditingController(text: n == null ? '' : formatAmount(n.carbs));
    fat = TextEditingController(text: n == null ? '' : formatAmount(n.fat));
    fiber = TextEditingController(text: n == null ? '' : formatAmount(n.fiber));
    final s = n?.sugars;
    sugars = TextEditingController(text: s == null ? '' : formatAmount(s));

    baseUnit = f?.units.first.label == 'ml' ? 'ml' : 'g';
    homeUnit = extra?.label ?? '';
    homeAmount = TextEditingController(
      text: extra == null ? '' : formatAmount(extra.gramsPerUnit),
    );

    // Las medidas de la lista, más la que ya tuviera el alimento si es otra.
    measureOptions = [
      ...homeMeasures,
      if (extra != null && !homeMeasures.contains(extra.label)) extra.label,
    ];
  }

  @override
  void dispose() {
    name.dispose();
    brand.dispose();
    calories.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
    fiber.dispose();
    sugars.dispose();
    homeAmount.dispose();
    super.dispose();
  }

  // Acepta coma o punto como separador decimal. Devuelve null si no es un número.
  double? _decimal(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  // Los macros pueden quedar vacíos (= 0). Texto inválido = null.
  double? _macro(TextEditingController c) =>
      c.text.trim().isEmpty ? 0.0 : _decimal(c);

  // Los azúcares, a diferencia de los macros, vacíos = "no lo sé" (null).
  bool get _sugarsEmpty => sugars.text.trim().isEmpty;
  double? get _sugars => _sugarsEmpty ? null : _decimal(sugars);
  bool get _sugarsInvalid => !_sugarsEmpty && _sugars == null;

  // Problemas con los valores (no con campos vacíos).
  String? get _error {
    final s = _sugars;
    final carbsValue = _macro(carbs);
    if (s != null && carbsValue != null && s > carbsValue) {
      return 'Los azúcares forman parte de los hidratos: no pueden ser más '
          'que ellos.';
    }
    final kcal = _decimal(calories);
    final p = _macro(protein);
    final c = _macro(carbs);
    final f = _macro(fat);
    final fib = _macro(fiber);

    if (kcal != null && kcal > 900) {
      return 'Ningún alimento tiene más de 900 kcal por cada 100 $baseUnit.';
    }
    if (p != null && c != null && f != null && fib != null &&
        p + c + f + fib > 100) {
      return 'Proteínas, hidratos, grasas y fibra no pueden sumar más de 100 g '
          'por cada 100 $baseUnit.';
    }
    return null;
  }

  bool get _canSave =>
      name.text.trim().isNotEmpty &&
      _decimal(calories) != null &&
      _macro(protein) != null &&
      _macro(carbs) != null &&
      _macro(fat) != null &&
      _macro(fiber) != null &&
      !_sugarsInvalid &&
      _error == null &&
      (homeUnit.isEmpty || (_decimal(homeAmount) ?? 0) > 0);

  Food _buildFood() {
    final amount = _decimal(homeAmount);
    final b = brand.text.trim();
    // En mililitros contamos 1 ml = 1 g: los valores son "por 100 ml".
    final base = baseUnit == 'ml'
        ? const FoodUnit('ml', 1, defaultAmount: 100)
        : FoodUnit.grams;

    return Food(
      name: name.text.trim(),
      brand: b.isEmpty ? null : b,
      // Al corregir un producto de internet, conserva su código de barras.
      barcode: widget.food?.barcode,
      states: {
        'Natural': Nutrition(
          _decimal(calories)!.round(),
          _macro(protein)!,
          _macro(carbs)!,
          _macro(fat)!,
          _macro(fiber)!,
          _sugars,
        ),
      },
      units: [
        base,
        if (homeUnit.isNotEmpty && amount != null && amount > 0)
          FoodUnit(homeUnit, amount),
      ],
    );
  }

  void _save() {
    final food = _buildFood();
    final original = widget.food;

    // Evitar dos alimentos iguales (mismo código, o mismo nombre y marca).
    final keyChanged = original == null || food.key != original.key;
    if (keyChanged && foodsStore.hasKey(food.key)) {
      setState(() => nameError = 'Ya tienes un alimento con ese nombre y marca.');
      return;
    }

    if (original == null) {
      foodsStore.saveIfNew(food);
    } else {
      foodsStore.replace(original, food);
      favoritesStore.replace(original, food); // si era favorito, lo sigue siendo
    }
    Navigator.pop(context, food); // devolvemos el alimento a quien nos abrió
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    String? errorText,
    VoidCallback? onEdited,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() => onEdited?.call()),
      ),
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    String? suffix,
    String? helperText,
    EdgeInsets padding = const EdgeInsets.only(bottom: 16),
  }) {
    return Padding(
      padding: padding,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          helperText: helperText,
          helperMaxLines: 2,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.food != null;
    final error = _error;

    // 1 g de proteína o hidratos = 4 kcal; 1 g de grasa = 9 kcal.
    final p = _macro(protein) ?? 0;
    final c = _macro(carbs) ?? 0;
    final f = _macro(fat) ?? 0;
    final macroKcal = (p * 4 + c * 4 + f * 9).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar alimento' : 'Nuevo alimento'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _textField(
            'Nombre',
            name,
            errorText: nameError,
            onEdited: () => nameError = null,
          ),
          _textField('Marca (opcional)', brand),
          LabeledDropdown<String>(
            label: 'Se mide en',
            value: baseUnit,
            items: {'g': unitName('g'), 'ml': unitName('ml')},
            onChanged: (value) => setState(() => baseUnit = value),
          ),
          const SizedBox(height: 24),
          Text('Valores por cada 100 $baseUnit', style: textTheme.titleSmall),
          const SizedBox(height: 12),
          _numberField('Calorías', calories, suffix: 'kcal'),
          _numberField('Proteínas', protein, suffix: 'g'),
          _numberField('Hidratos', carbs, suffix: 'g'),
          _numberField(
            'de los cuales azúcares (opcional)',
            sugars,
            suffix: 'g',
            helperText: 'Déjalo vacío si la etiqueta no lo dice: '
                'vacío no es lo mismo que 0.',
            padding: const EdgeInsets.only(left: 24, bottom: 16),
          ),
          _numberField('Grasas', fat, suffix: 'g'),
          _numberField('Fibra (opcional)', fiber, suffix: 'g'),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(error, style: TextStyle(color: colors.error)),
            )
          else if (macroKcal > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Por tus macros, serían unas $macroKcal kcal por 100 $baseUnit.',
                style: textTheme.bodySmall,
              ),
            ),
          const Divider(),
          const SizedBox(height: 8),
          Text('Medida casera (opcional)', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Para poder añadirlo también por piezas, cucharadas, vasos... '
            'indica a cuánto equivale.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          LabeledDropdown<String>(
            label: 'Añadir también en',
            value: homeUnit,
            items: {
              '': 'Ninguna',
              for (final m in measureOptions) m: unitName(m),
            },
            onChanged: (value) => setState(() => homeUnit = value),
          ),
          if (homeUnit.isNotEmpty) ...[
            const SizedBox(height: 16),
            _numberField('1 $homeUnit equivale a', homeAmount, suffix: baseUnit),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}