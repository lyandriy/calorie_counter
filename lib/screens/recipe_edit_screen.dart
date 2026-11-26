import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/food.dart';
import '../models/recipe.dart';
import '../stores/recipes_store.dart';
import '../utils.dart';
import '../widgets/quantity_sheet.dart';
import 'food_picker_screen.dart';

// Crear o editar una receta.
class RecipeEditScreen extends StatefulWidget {
  const RecipeEditScreen({super.key, this.recipe, this.initialName = ''});

  final Recipe? recipe; // null = receta nueva
  final String initialName; // nombre propuesto para una receta nueva

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  late final TextEditingController name;
  late final TextEditingController servings;
  late final TextEditingController finalWeight;
  late final List<RecipeIngredient> ingredients;

  // Una receta nueva recibe un identificador único (y no cambia mientras se edita).
  late final String _id =
      widget.recipe?.id ?? DateTime.now().microsecondsSinceEpoch.toString();

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    final fw = r?.finalWeight;

    name = TextEditingController(text: r?.name ?? widget.initialName);
    servings = TextEditingController(text: '${r?.servings ?? 1}');
    finalWeight = TextEditingController(text: fw == null ? '' : formatDecimal(fw));
    ingredients = [...?r?.ingredients]; // una copia, para poder editarla
  }

  @override
  void dispose() {
    name.dispose();
    servings.dispose();
    finalWeight.dispose();
    super.dispose();
  }

  int? get _servings {
    final v = int.tryParse(servings.text.trim());
    return (v != null && v >= 1 && v <= 100) ? v : null;
  }

  // Vacío = sin peso final (se usa la suma de ingredientes). Texto no válido = null.
  double? get _finalWeight {
    final text = finalWeight.text.trim();
    if (text.isEmpty) return null;
    final v = double.tryParse(text.replaceAll(',', '.'));
    return (v != null && v > 0) ? v : null;
  }

  bool get _finalWeightInvalid =>
      finalWeight.text.trim().isNotEmpty && _finalWeight == null;

  // La receta tal como está ahora mismo en el formulario (null si faltan datos).
  Recipe? get _draft {
    final s = _servings;
    if (s == null || ingredients.isEmpty) return null;
    return Recipe(
      id: _id,
      name: name.text.trim(),
      servings: s,
      ingredients: List.of(ingredients),
      finalWeight: _finalWeight,
    );
  }

  bool get _canSave {
    final draft = _draft;
    return name.text.trim().isNotEmpty &&
        draft != null &&
        !_finalWeightInvalid &&
        draft.totalGrams > 0;
  }

  RecipeIngredient _fromSelection(Food food, Selection s) => RecipeIngredient(
        food: food,
        state: s.state,
        unit: s.unit,
        amount: s.amount,
      );

  Future<void> _addIngredient() async {
    final food = await Navigator.push<Food>(
      context,
      MaterialPageRoute(builder: (context) => const FoodPickerScreen()),
    );
    if (food == null || !mounted) return;

    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(food: food),
    );
    if (selection == null) return;

    setState(() => ingredients.add(_fromSelection(food, selection)));
  }

  Future<void> _editIngredient(int index) async {
    final old = ingredients[index];
    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(
        food: old.food,
        initial: (state: old.state, unit: old.unit, amount: old.amount),
      ),
    );
    if (selection == null) return;

    setState(() => ingredients[index] = _fromSelection(old.food, selection));
  }

  void _save() {
    final recipe = _draft;
    if (recipe == null) return;
    recipesStore.save(recipe);
    Navigator.pop(context, recipe); // quien la abrió puede usarla ya
  }

  void _delete() {
    final old = widget.recipe;
    if (old == null) return;

    recipesStore.remove(old.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Receta "${old.name}" eliminada'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => recipesStore.save(old),
        ),
      ),
    );
    Navigator.pop(context);
  }

  Widget _ingredientTile(int index) {
    final i = ingredients[index];
    final stateText = i.food.states.length > 1 ? ' · ${i.state}' : '';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${i.food.name}$stateText'),
      subtitle: Text('${formatAmount(i.amount)} ${i.unit.label}'),
      onTap: () => _editIngredient(index),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${i.calories.round()} kcal'),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => ingredients.removeAt(index)),
          ),
        ],
      ),
    );
  }

  String _macros(double p, double c, double f, double fib) =>
      'P ${formatDecimal(p)} g · H ${formatDecimal(c)} g · '
      'G ${formatDecimal(f)} g · F ${formatDecimal(fib)} g';

  // Azúcares y complejos de la receta (total y por ración), o por qué faltan.
  Widget _carbSplitNote(Recipe r) {
    final textTheme = Theme.of(context).textTheme;
    final split = r.carbSplit;
    final s = r.servings;

    final String text;
    if (!split.hasData && split.missing == 0) {
      return const SizedBox.shrink(); // la receta no tiene hidratos
    } else if (split.complete) {
      text = 'Hidratos: azúcares ${formatDecimal(split.sugars)} g y complejos '
          '${formatDecimal(split.complex)} g en total '
          '(${formatDecimal(split.sugars / s)} g y '
          '${formatDecimal(split.complex / s)} g por ración).';
    } else {
      final m = split.missing;
      text = 'Azúcares: no se puede calcular el total porque '
          '$m ${m == 1 ? 'ingrediente no tiene' : 'ingredientes no tienen'} '
          'el dato.';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: textTheme.bodySmall),
    );
  }

  Widget _totals(Recipe r) {
    final textTheme = Theme.of(context).textTheme;
    final per100 = r.toFood().defaultNutrition;
    final s = r.servings;

    Widget block(String title, String kcal, String macros) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  Text(
                    kcal,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(macros, style: textTheme.bodySmall),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            block(
              'Total',
              '${r.totalCalories.round()} kcal',
              _macros(r.totalProtein, r.totalCarbs, r.totalFat, r.totalFiber),
            ),
            block(
              'Por ración (${r.servingGrams.round()} g)',
              '${(r.totalCalories / s).round()} kcal',
              _macros(r.totalProtein / s, r.totalCarbs / s, r.totalFat / s,
                  r.totalFiber / s),
            ),
            block(
              'Por 100 g',
              '${per100.calories} kcal',
              _macros(per100.protein, per100.carbs, per100.fat, per100.fiber),
            ),
            _carbSplitNote(r),
            Text(
              r.finalWeight == null
                  ? 'Peso del plato: ${r.ingredientsGrams.round()} g (la suma '
                      'de los ingredientes, tal como los has apuntado).'
                  : 'Peso del plato: ${r.totalGrams.round()} g (el que has indicado).',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.recipe != null;
    final draft = _draft;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar receta' : 'Nueva receta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: servings,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Raciones',
              errorText: servings.text.trim().isNotEmpty && _servings == null
                  ? 'Entre 1 y 100'
                  : null,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 24),
          Text('Ingredientes', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Cuentan tal como los apuntas: si pesas la lenteja en crudo, elige '
            '"Crudo"; si la pesas hervida, elige "Hervida". La app no '
            'convierte entre estados.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < ingredients.length; i++) _ingredientTile(i),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addIngredient,
            icon: const Icon(Icons.add),
            label: const Text('Añadir ingrediente'),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: finalWeight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: InputDecoration(
              labelText: 'Peso final del plato (opcional)',
              suffixText: 'g',
              errorText: _finalWeightInvalid ? 'Escribe un número mayor que 0' : null,
              helperText: 'Pésalo ya hecho. Sirve para calcular "por 100 g" y '
                  'cuánto pesa una ración; las calorías por ración no dependen de él.',
              helperMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          if (draft != null && draft.totalGrams > 0) _totals(draft),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: const Text('Guardar'),
          ),
          if (isEditing)
            TextButton.icon(
              onPressed: _delete,
              icon: Icon(Icons.delete_outline, color: colors.error),
              label: Text(
                'Eliminar receta',
                style: TextStyle(color: colors.error),
              ),
            ),
        ],
      ),
    );
  }
}