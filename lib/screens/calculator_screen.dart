import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/body_entry.dart';
import '../models/calorie_plan.dart';
import '../models/goals.dart';
import '../models/user_profile.dart';
import '../stores/body_store.dart';
import '../stores/goals_store.dart';
import '../stores/profile_store.dart';
import '../utils.dart';
import '../widgets/labeled_dropdown.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final TextEditingController birthYear;
  late final TextEditingController height;
  late final TextEditingController weight;

  Sex? sex;
  late ActivityLevel activity;
  late CalorieGoal goal;
  late MacroSplit split;
  DateTime? weightDate; // de qué registro de Cuerpo viene el peso

  @override
  void initState() {
    super.initState();
    final p = profileStore.profile;
    sex = p.sex;
    activity = p.activity;
    goal = p.goal;
    split = p.split;
    birthYear = TextEditingController(
      text: p.birthYear == null ? '' : '${p.birthYear}',
    );
    height = TextEditingController(
      text: p.heightCm == null ? '' : formatDecimal(p.heightCm!),
    );

    // El último peso apuntado en la pestaña Cuerpo (si hay).
    var weightText = '';
    for (final e in bodyStore.entries) {
      // las entradas vienen de la más reciente a la más antigua
      final w = e[BodyMetric.weight];
      if (w != null) {
        weightText = formatDecimal(w);
        weightDate = e.date;
        break;
      }
    }
    weight = TextEditingController(text: weightText);
  }

  @override
  void dispose() {
    birthYear.dispose();
    height.dispose();
    weight.dispose();
    super.dispose();
  }

  double? _number(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  // La edad, solo si es de un adulto razonable.
  int? get _age {
    final year = int.tryParse(birthYear.text.trim());
    if (year == null) return null;
    final age = DateTime.now().year - year;
    return (age >= 18 && age <= 100) ? age : null;
  }

  double? get _heightCm {
    final v = _number(height);
    return (v != null && v >= 100 && v <= 250) ? v : null;
  }

  double? get _weightKg {
    final v = _number(weight);
    return (v != null && v >= 30 && v <= 300) ? v : null;
  }

  // Aviso de un campo si tiene texto pero no es válido.
  String? _error(TextEditingController c, bool valid, String message) =>
      c.text.trim().isNotEmpty && !valid ? message : null;

  // El resultado, o null si faltan datos o alguno no es válido.
  CaloriePlan? get _plan {
    final s = sex;
    final age = _age;
    final h = _heightCm;
    final w = _weightKg;
    if (s == null || age == null || h == null || w == null) return null;

    return CaloriePlan.calculate(
      sex: s,
      age: age,
      heightCm: h,
      weightKg: w,
      activity: activity,
      goal: goal,
      split: split,
    );
  }

  Future<void> _apply(CaloriePlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Usar estos objetivos?'),
        content: Text(
          'Tus objetivos diarios pasarán a ser ${plan.calories} kcal, '
          '${plan.protein} g de proteínas, ${plan.carbs} g de hidratos, '
          '${plan.fat} g de grasas y ${plan.fiber} g de fibra. Podrás cambiarlos cuando quieras en '
          'Ajustes → Objetivos diarios.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    // El objetivo de agua se queda como estaba.
    goalsStore.update(
      Goals(
        calories: plan.calories,
        protein: plan.protein,
        carbs: plan.carbs,
        fat: plan.fat,
        fiber: plan.fiber,
        water: goalsStore.goals.water,
      ),
    );
    profileStore.update(
      UserProfile(
        sex: sex,
        birthYear: int.tryParse(birthYear.text.trim()),
        heightCm: _heightCm,
        activity: activity,
        goal: goal,
        split: split,
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Objetivos actualizados')),
    );
    Navigator.pop(context);
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    required String suffix,
    String? errorText,
    bool decimal = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
        ],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          errorText: errorText,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(
            value,
            style: bold
                ? style?.copyWith(fontWeight: FontWeight.bold)
                : style,
          ),
        ],
      ),
    );
  }

  Widget _result(CaloriePlan plan) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resultado (estimación)', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            _row('Gasto en reposo', '${plan.bmr} kcal'),
            _row('Gasto diario estimado', '${plan.maintenance} kcal'),
            const Divider(height: 24),
            _row('Objetivo propuesto', '${plan.calories} kcal', bold: true),
            _row('Proteínas', '${plan.protein} g (${split.proteinPct} %)'),
            _row('Hidratos', '${plan.carbs} g (${split.carbsPct} %)'),
            _row('Grasas', '${plan.fat} g (${split.fatPct} %)'),
            _row('Fibra', '${plan.fiber} g (14 g por 1000 kcal)'),
            if (plan.raisedToMinimum) ...[
              const SizedBox(height: 12),
              Text(
                'El cálculo salía por debajo de '
                '${CaloriePlan.minimumCalories} kcal, un nivel que no conviene '
                'seguir sin supervisión de un profesional sanitario. Por eso '
                'mostramos ${CaloriePlan.minimumCalories} kcal como mínimo.',
                style: textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _apply(plan),
                child: const Text('Usar como mis objetivos'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final localizations = MaterialLocalizations.of(context);
    final plan = _plan;
    final wDate = weightDate;

    return Scaffold(
      appBar: AppBar(title: const Text('Calculadora de objetivos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Estima tus calorías y macros con la ecuación de Mifflin-St Jeor. '
            'Es una calculadora para adultos y el resultado es orientativo.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text('Fórmula de cálculo', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<Sex>(
              showSelectedIcon: false,
              emptySelectionAllowed: true,
              segments: [
                for (final s in Sex.values)
                  ButtonSegment(value: s, label: Text(s.label)),
              ],
              selected: {if (sex != null) sex!},
              onSelectionChanged: (selection) {
                setState(() => sex = selection.isEmpty ? null : selection.first);
              },
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Solo se usa para elegir una constante de la fórmula.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _numberField(
            'Año de nacimiento',
            birthYear,
            suffix: '',
            decimal: false,
            errorText: _error(
              birthYear,
              _age != null,
              'Esta calculadora es para adultos (18 a 100 años)',
            ),
          ),
          _numberField(
            'Altura',
            height,
            suffix: 'cm',
            errorText: _error(height, _heightCm != null, 'Entre 100 y 250 cm'),
          ),
          _numberField(
            'Peso',
            weight,
            suffix: 'kg',
            errorText: _error(weight, _weightKg != null, 'Entre 30 y 300 kg'),
          ),
          if (wDate != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Peso tomado de tu registro en Cuerpo del '
                '${localizations.formatMediumDate(wDate)}.',
                style: textTheme.bodySmall,
              ),
            ),
          LabeledDropdown<ActivityLevel>(
            label: 'Actividad física',
            value: activity,
            items: {for (final a in ActivityLevel.values) a: a.label},
            onChanged: (value) => setState(() => activity = value),
          ),
          const SizedBox(height: 4),
          Text(activity.description, style: textTheme.bodySmall),
          const SizedBox(height: 16),
          LabeledDropdown<CalorieGoal>(
            label: 'Objetivo',
            value: goal,
            items: {for (final g in CalorieGoal.values) g: g.label},
            onChanged: (value) => setState(() => goal = value),
          ),
          const SizedBox(height: 16),
          LabeledDropdown<MacroSplit>(
            label: 'Reparto de macros',
            value: split,
            items: {
              for (final s in MacroSplit.values)
                s: '${s.label} (${s.proteinPct}/${s.carbsPct}/${s.fatPct})',
            },
            onChanged: (value) => setState(() => split = value),
          ),
          const SizedBox(height: 4),
          Text(
            'Porcentajes de proteínas / hidratos / grasas.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          if (plan != null)
            _result(plan)
          else
            Text(
              'Completa tus datos para ver el resultado.',
              style: textTheme.bodyMedium,
            ),
          const SizedBox(height: 24),
          Text(
            'Importante: es una estimación y puede desviarse de forma notable '
            'de tus necesidades reales. No sustituye el consejo de un '
            'profesional sanitario, y no está pensada para menores de 18 años, '
            'embarazo, lactancia ni condiciones médicas. Si tienes dudas, '
            'consúltalo con un profesional.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}