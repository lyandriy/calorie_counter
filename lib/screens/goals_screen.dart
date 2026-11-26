import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/goals.dart';
import '../stores/goals_store.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late final TextEditingController calories;
  late final TextEditingController protein;
  late final TextEditingController carbs;
  late final TextEditingController fat;
  late final TextEditingController fiber;
  late final TextEditingController water;

  @override
  void initState() {
    super.initState();
    final g = goalsStore.goals;
    calories = TextEditingController(text: '${g.calories}');
    protein = TextEditingController(text: '${g.protein}');
    carbs = TextEditingController(text: '${g.carbs}');
    fat = TextEditingController(text: '${g.fat}');
    fiber = TextEditingController(text: '${g.fiber}');
    water = TextEditingController(text: '${g.water}');
  }

  @override
  void dispose() {
    calories.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
    fiber.dispose();
    water.dispose();
    super.dispose();
  }

  // Lee un campo como número (0 si está vacío o no es válido).
  int _value(TextEditingController c) => int.tryParse(c.text) ?? 0;

  // Todos tienen que ser mayores que 0 (con 0 las barras darían error).
  bool get _isValid =>
      _value(calories) > 0 &&
      _value(protein) > 0 &&
      _value(carbs) > 0 &&
      _value(fat) > 0 &&
      _value(fiber) > 0 &&
      _value(water) > 0;

  Widget _field(String label, String suffix, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}), // recalcular el aviso y el botón
      ),
    );
  }

  void _save() {
    goalsStore.update(
      Goals(
        calories: _value(calories),
        protein: _value(protein),
        carbs: _value(carbs),
        fat: _value(fat),
        fiber: _value(fiber),
        water: _value(water),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // 1 g de proteína o hidratos = 4 kcal; 1 g de grasa = 9 kcal.
    final macroKcal =
        _value(protein) * 4 + _value(carbs) * 4 + _value(fat) * 9;
    final diff = macroKcal - _value(calories);
    final diffText = diff > 0 ? '+$diff' : '$diff';

    return Scaffold(
      appBar: AppBar(title: const Text('Objetivos diarios')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field('Calorías', 'kcal', calories),
          _field('Proteínas', 'g', protein),
          _field('Hidratos', 'g', carbs),
          _field('Grasas', 'g', fat),
          _field('Fibra', 'g', fiber),
          Text(
            'Tus macros suman $macroKcal kcal ($diffText respecto a tu objetivo de calorías). '
            'La fibra no se cuenta en las calorías. Se recomiendan unos 14 g '
            'por cada 1000 kcal (${Goals.fiberFor(_value(calories))} g para tu objetivo).',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          _field('Agua', 'ml', water),
          Text(
            'Los 2000 ml iniciales son solo un punto de partida: cámbialo por '
            'lo que te convenga. Las necesidades de agua varían según la '
            'persona, el clima y la actividad.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isValid ? _save : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}