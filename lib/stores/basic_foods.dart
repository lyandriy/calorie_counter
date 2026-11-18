import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/food.dart';

// La lista básica: alimentos genéricos que vienen dentro de la app.
class BasicFoods {
  String sourceName = '';
  String attribution = '';
  List<Food> foods = [];

  Future<void> load() async {
    // rootBundle lee los archivos declarados en pubspec.yaml (assets).
    final text = await rootBundle.loadString('assets/data/basic_foods.json');
    final data = jsonDecode(text) as Map<String, dynamic>;

    sourceName = data['source'] as String;
    attribution = data['attribution'] as String;
    foods = (data['foods'] as List<dynamic>)
        .map((f) => Food.fromJson(f as Map<String, dynamic>))
        .toList();
  }
}

final basicFoods = BasicFoods();