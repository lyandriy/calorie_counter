import 'food.dart';

// Un ingrediente: un alimento, en el estado y la cantidad que indica el usuario.
// No se convierte nada: si pesaste la lenteja cruda, cuenta como cruda.
class RecipeIngredient {
  const RecipeIngredient({
    required this.food,
    required this.state,
    required this.unit,
    required this.amount,
  });

  final Food food;
  final String state;
  final FoodUnit unit;
  final double amount; // en la unidad elegida

  double get grams => amount * unit.gramsPerUnit;
  Nutrition get _nutrition => food.states[state]!;

  // Sin redondear: se redondea solo al final, al mostrar.
  double get calories => _nutrition.calories * grams / 100;
  double get protein => _nutrition.protein * grams / 100;
  double get carbs => _nutrition.carbs * grams / 100;
  double get fat => _nutrition.fat * grams / 100;
  double get fiber => _nutrition.fiber * grams / 100;
  // null si el alimento no tiene el dato de azúcares.
  double? get sugars {
    final s = _nutrition.sugars;
    return s == null ? null : s * grams / 100;
  }

  Map<String, dynamic> toJson() => {
        'food': food.toJson(),
        'state': state,
        'unit': unit.toJson(),
        'amount': amount,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        food: Food.fromJson(json['food'] as Map<String, dynamic>),
        state: json['state'] as String,
        unit: FoodUnit.fromJson(json['unit'] as Map<String, dynamic>),
        amount: (json['amount'] as num).toDouble(),
      );
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.servings,
    required this.ingredients,
    this.finalWeight,
  });

  final String id;
  final String name;
  final int servings; // número de raciones
  final List<RecipeIngredient> ingredients;
  final double? finalWeight; // gramos del plato terminado (opcional)

  double get totalCalories =>
      ingredients.fold(0.0, (sum, i) => sum + i.calories);
  double get totalProtein => ingredients.fold(0.0, (sum, i) => sum + i.protein);
  double get totalCarbs => ingredients.fold(0.0, (sum, i) => sum + i.carbs);
  double get totalFat => ingredients.fold(0.0, (sum, i) => sum + i.fat);
  double get totalFiber => ingredients.fold(0.0, (sum, i) => sum + i.fiber);

  // Simples y complejos de los ingredientes que tienen el dato.
  CarbSplit get carbSplit =>
      CarbSplit.of([for (final i in ingredients) (carbs: i.carbs, sugars: i.sugars)]);

  // Los azúcares de la receta solo se conocen si los tienen TODOS los
  // ingredientes con hidratos; si falta alguno, no sabemos el total.
  double? get totalSugars {
    final split = carbSplit;
    return split.complete ? split.sugars : null;
  }
  double get ingredientsGrams =>
      ingredients.fold(0.0, (sum, i) => sum + i.grams);

  // El peso con el que se calcula "por 100 g" y la ración:
  // el que indica el usuario o, si no, la suma de los ingredientes.
  double get totalGrams => finalWeight ?? ingredientsGrams;
  double get servingGrams => totalGrams / servings;

  // La receta convertida en un alimento más: así se puede añadir a una comida
  // como cualquier otro, en gramos o en raciones.
  Food toFood() {
    final factor = totalGrams > 0 ? 100 / totalGrams : 0.0;
    final sugars = totalSugars;
    return Food(
      name: name,
      brand: 'Receta', // la distingue en las listas y le da identidad propia
      states: {
        'Natural': Nutrition(
          (totalCalories * factor).round(),
          totalProtein * factor,
          totalCarbs * factor,
          totalFat * factor,
          totalFiber * factor,
          sugars == null ? null : sugars * factor,
        ),
      },
      units: [FoodUnit.grams, FoodUnit('ración', servingGrams)],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'servings': servings,
        'finalWeight': finalWeight,
        'ingredients': ingredients.map((i) => i.toJson()).toList(),
      };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
        id: json['id'] as String,
        name: json['name'] as String,
        servings: json['servings'] as int,
        finalWeight: (json['finalWeight'] as num?)?.toDouble(),
        ingredients: (json['ingredients'] as List<dynamic>)
            .map((i) => RecipeIngredient.fromJson(i as Map<String, dynamic>))
            .toList(),
      );
}