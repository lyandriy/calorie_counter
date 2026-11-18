class Goals {
  const Goals({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.water = 2000,
  });

  final int calories; // kcal al día
  final int protein; // gramos al día
  final int carbs;
  final int fat;
  final int water; // ml al día

  // Valores iniciales, hasta que el usuario los cambie.
  static const defaults = Goals(
    calories: 2000,
    protein: 140,
    carbs: 220,
    fat: 65,
    water: 2000,
  );

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'water': water,
      };

  factory Goals.fromJson(Map<String, dynamic> json) => Goals(
        calories: json['calories'] as int,
        protein: json['protein'] as int,
        carbs: json['carbs'] as int,
        fat: json['fat'] as int,
        // Los objetivos guardados antes de añadir el agua no tienen esta clave.
        water: (json['water'] as int?) ?? 2000,
      );
}