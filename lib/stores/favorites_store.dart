import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food.dart';
import '../utils.dart';
import 'foods_store.dart';
import 'recipes_store.dart';

// Tus alimentos favoritos. Se guarda una copia de cada uno (así sirven también
// los básicos y los de internet), y se identifican por su clave.
class FavoritesStore extends ChangeNotifier {
  static const String _storageKey = 'favorite_foods';

  final List<Food> _foods = [];

  bool isFavorite(Food food) => _foods.any((f) => f.key == food.key);

  // Los favoritos por orden alfabético, en su versión más reciente: si es uno
  // de tus alimentos o una receta y lo has cambiado, sale el cambio.
  List<Food> get favorites {
    final list = [for (final f in _foods) latest(f)]
      ..sort((a, b) => normalizeText(a.name).compareTo(normalizeText(b.name)));
    return List.unmodifiable(list);
  }

  static Food latest(Food f) {
    final mine = foodsStore.byKey(f.key);
    if (mine != null) return mine;
    for (final r in recipesStore.recipes) {
      final asFood = r.toFood();
      if (asFood.key == f.key) return asFood;
    }
    return f;
  }

  void toggle(Food food) {
    if (isFavorite(food)) {
      _foods.removeWhere((f) => f.key == food.key);
    } else {
      _foods.add(food);
    }
    _changed();
  }

  // Si cambias el nombre o la marca de un alimento (cambia su clave),
  // sigue siendo favorito.
  void replace(Food old, Food updated) {
    final index = _foods.indexWhere((f) => f.key == old.key);
    if (index == -1) return;
    _foods[index] = updated;
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    _foods.clear();
    if (text != null) {
      final list = jsonDecode(text) as List<dynamic>;
      _foods.addAll(list.map((f) => Food.fromJson(f as Map<String, dynamic>)));
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_foods.map((f) => f.toJson()).toList()),
    );
  }
}

final favoritesStore = FavoritesStore();
