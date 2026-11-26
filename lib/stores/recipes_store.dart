import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recipe.dart';

class RecipesStore extends ChangeNotifier {
  static const String _storageKey = 'recipes';

  final List<Recipe> _recipes = [];
  List<Recipe> get recipes => List.unmodifiable(_recipes);

  // Guarda una receta: si ya existía (mismo id) la sustituye; si no, la añade arriba.
  void save(Recipe recipe) {
    final index = _recipes.indexWhere((r) => r.id == recipe.id);
    if (index == -1) {
      _recipes.insert(0, recipe);
    } else {
      _recipes[index] = recipe;
    }
    _changed();
  }

  void remove(String id) {
    _recipes.removeWhere((r) => r.id == id);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text == null) return;

    final list = jsonDecode(text) as List<dynamic>;
    _recipes
      ..clear()
      ..addAll(list.map((r) => Recipe.fromJson(r as Map<String, dynamic>)));
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_recipes.map((r) => r.toJson()).toList()),
    );
  }
}

final recipesStore = RecipesStore();