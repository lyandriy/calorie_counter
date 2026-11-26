import 'food.dart';

class DiaryEntry {
  DiaryEntry({
    required this.food,
    required this.state,
    required this.unit,
    required this.amount,
    required this.mealId,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  final Food food;
  final String state;
  final FoodUnit unit;
  final double amount;
  final String mealId;
  final DateTime date;

  double get grams => amount * unit.gramsPerUnit;
  Nutrition get _nutrition => food.states[state]!;

  int get calories => (_nutrition.calories * grams / 100).round();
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
        'mealId': mealId,
        'date': date.toIso8601String(),
      };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
        food: Food.fromJson(json['food'] as Map<String, dynamic>),
        state: json['state'] as String,
        unit: FoodUnit.fromJson(json['unit'] as Map<String, dynamic>),
        amount: (json['amount'] as num).toDouble(),
        // Los datos antiguos guardaban 'mealName': los seguimos entendiendo.
        mealId: (json['mealId'] ?? json['mealName']) as String,
        date: DateTime.parse(json['date'] as String),
      );
}
