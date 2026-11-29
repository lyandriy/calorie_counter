import 'food.dart';

// Una idea de comida: un alimento (o receta) con la cantidad que sueles tomar,
// y para qué comidas te sirve. La usa el plan semanal para recomendarte.
class MealIdea {
  const MealIdea({
    required this.id,
    required this.food,
    required this.state,
    required this.unit,
    required this.amount,
    this.mealIds = const {},
  });

  final String id;
  final Food food;
  final String state;
  final FoodUnit unit;
  final double amount;
  final Set<String> mealIds; // vacío = vale para cualquier comida

  double get grams => amount * unit.gramsPerUnit;
  int get calories => (food.states[state]!.calories * grams / 100).round();

  bool suitsMeal(String mealId) => mealIds.isEmpty || mealIds.contains(mealId);

  Map<String, dynamic> toJson() => {
        'id': id,
        'food': food.toJson(),
        'state': state,
        'unit': unit.toJson(),
        'amount': amount,
        'mealIds': mealIds.toList(),
      };

  factory MealIdea.fromJson(Map<String, dynamic> json) => MealIdea(
        id: json['id'] as String,
        food: Food.fromJson(json['food'] as Map<String, dynamic>),
        state: json['state'] as String,
        unit: FoodUnit.fromJson(json['unit'] as Map<String, dynamic>),
        amount: (json['amount'] as num).toDouble(),
        mealIds: {
          for (final id in (json['mealIds'] as List<dynamic>? ?? [])) id as String,
        },
      );
}
