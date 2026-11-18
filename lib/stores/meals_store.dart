import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';

class MealsStore extends ChangeNotifier {
  static const String _storageKey = 'meals';

  List<Meal> _meals = List.of(defaultMeals);
  List<Meal> get meals => List.unmodifiable(_meals);

  void add(Meal meal) {
    _meals.add(meal);
    _changed();
  }

  void update(Meal meal) {
    final index = _meals.indexWhere((m) => m.id == meal.id);
    if (index == -1) return;
    _meals[index] = meal;
    _changed();
  }

  void remove(String id) {
    _meals.removeWhere((m) => m.id == id);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text == null) return; // primera vez: nos quedamos con las iniciales
    final list = jsonDecode(text) as List<dynamic>;
    _meals = list.map((m) => Meal.fromJson(m as Map<String, dynamic>)).toList();
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_meals.map((m) => m.toJson()).toList()),
    );
  }
}

final mealsStore = MealsStore();