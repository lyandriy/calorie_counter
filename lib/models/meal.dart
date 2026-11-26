import 'package:flutter/material.dart';

import 'goals.dart';

// Iconos disponibles para las comidas. Guardamos la CLAVE (texto), no el icono.
const Map<String, IconData> mealIcons = {
  'restaurant': Icons.restaurant_outlined,
  'breakfast': Icons.free_breakfast_outlined,
  'lunch': Icons.lunch_dining_outlined,
  'dinner': Icons.dinner_dining_outlined,
  'snack': Icons.cookie_outlined,
  'coffee': Icons.local_cafe_outlined,
  'bakery': Icons.bakery_dining_outlined,
  'ramen': Icons.ramen_dining_outlined,
  'fitness': Icons.fitness_center_outlined,
};

class Meal {
  const Meal({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.goalCalories,
    required this.goalProtein,
    required this.goalCarbs,
    required this.goalFat,
    required this.goalFiber,
  });

  final String id; // identificador único: no cambia aunque cambie el nombre
  final String name;
  final String iconKey;
  final int goalCalories;
  final int goalProtein; // gramos
  final int goalCarbs;
  final int goalFat;
  final int goalFiber;

  IconData get icon => mealIcons[iconKey] ?? Icons.restaurant_outlined;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'goalCalories': goalCalories,
        'goalProtein': goalProtein,
        'goalCarbs': goalCarbs,
        'goalFat': goalFat,
        'goalFiber': goalFiber,
      };

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
        id: json['id'] as String,
        name: json['name'] as String,
        iconKey: json['iconKey'] as String,
        goalCalories: json['goalCalories'] as int,
        goalProtein: json['goalProtein'] as int,
        goalCarbs: json['goalCarbs'] as int,
        goalFat: json['goalFat'] as int,
        // Las comidas guardadas antes de añadir la fibra no la tienen.
        goalFiber: (json['goalFiber'] as int?) ??
            Goals.fiberFor(json['goalCalories'] as int),
      );
}

// Las comidas iniciales. Sus ids son los nombres de antes, para que los
// alimentos que ya habías añadido sigan apareciendo en su comida.
const List<Meal> defaultMeals = [
  Meal(id: 'Desayuno', name: 'Desayuno', iconKey: 'breakfast', goalCalories: 500, goalProtein: 35, goalCarbs: 55, goalFat: 16, goalFiber: 7),
  Meal(id: 'Comida', name: 'Comida', iconKey: 'lunch', goalCalories: 800, goalProtein: 56, goalCarbs: 88, goalFat: 26, goalFiber: 11),
  Meal(id: 'Merienda', name: 'Merienda', iconKey: 'snack', goalCalories: 200, goalProtein: 14, goalCarbs: 22, goalFat: 7, goalFiber: 3),
  Meal(id: 'Cena', name: 'Cena', iconKey: 'dinner', goalCalories: 500, goalProtein: 35, goalCarbs: 55, goalFat: 16, goalFiber: 7),
];