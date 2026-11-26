import 'goals.dart';

// La fórmula usa una constante distinta según el sexo.
enum Sex {
  female('Mujer', -161),
  male('Hombre', 5);

  const Sex(this.label, this.constant);

  final String label;
  final int constant; // constante de la ecuación de Mifflin-St Jeor
}

// Cuánto te mueves: multiplica el gasto en reposo.
enum ActivityLevel {
  sedentary('Sedentario', 'Poco o nada de ejercicio', 1.2),
  light('Ligero', 'Ejercicio 1–3 días a la semana', 1.375),
  moderate('Moderado', 'Ejercicio 3–5 días a la semana', 1.55),
  high('Alto', 'Ejercicio 6–7 días a la semana', 1.725),
  veryHigh('Muy alto', 'Trabajo físico o entrenar dos veces al día', 1.9);

  const ActivityLevel(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;
}

// Objetivo, con cambios pequeños a propósito.
enum CalorieGoal {
  maintain('Mantener peso', 0),
  lose('Déficit suave (−10 %)', -0.10),
  gain('Superávit suave (+10 %)', 0.10);

  const CalorieGoal(this.label, this.adjustment);

  final String label;
  final double adjustment;
}

// Cómo se reparten las calorías entre macros (% de las calorías).
enum MacroSplit {
  balanced('Equilibrada', 20, 50, 30),
  highProtein('Más proteínas', 30, 40, 30),
  highCarbs('Más hidratos', 20, 55, 25);

  const MacroSplit(this.label, this.proteinPct, this.carbsPct, this.fatPct);

  final String label;
  final int proteinPct;
  final int carbsPct;
  final int fatPct;
}

// El resultado del cálculo.
class CaloriePlan {
  const CaloriePlan({
    required this.bmr,
    required this.maintenance,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.raisedToMinimum,
  });

  final int bmr; // gasto en reposo (metabolismo basal)
  final int maintenance; // gasto diario estimado
  final int calories; // objetivo propuesto
  final int protein; // gramos
  final int carbs;
  final int fat;
  final int fiber; // gramos (no aporta calorías en este cálculo)
  final bool raisedToMinimum; // true si el resultado se subió hasta el mínimo

  // Por debajo de esto no conviene ir sin supervisión profesional.
  static const int minimumCalories = 1200;

  factory CaloriePlan.calculate({
    required Sex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activity,
    required CalorieGoal goal,
    required MacroSplit split,
  }) {
    // Ecuación de Mifflin-St Jeor (gasto en reposo).
    final bmr = 10 * weightKg + 6.25 * heightCm - 5 * age + sex.constant;
    final maintenance = bmr * activity.factor;

    var target = maintenance * (1 + goal.adjustment);
    var raised = false;
    if (target < minimumCalories) {
      target = minimumCalories.toDouble();
      raised = true;
    }

    // Redondeamos a decenas: no tiene sentido fingir más precisión.
    final calories = (target / 10).round() * 10;

    return CaloriePlan(
      bmr: bmr.round(),
      maintenance: maintenance.round(),
      calories: calories,
      // 1 g de proteína o hidratos = 4 kcal; 1 g de grasa = 9 kcal.
      protein: (calories * split.proteinPct / 100 / 4).round(),
      carbs: (calories * split.carbsPct / 100 / 4).round(),
      fat: (calories * split.fatPct / 100 / 9).round(),
      fiber: Goals.fiberFor(calories), // unos 14 g por cada 1000 kcal
      raisedToMinimum: raised,
    );
  }
}