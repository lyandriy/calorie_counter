import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food.dart';

class FoodsStore extends ChangeNotifier {
  static const String _storageKey = 'my_foods';

  final List<Food> _foods = [];
  List<Food> get foods => List.unmodifiable(_foods);

  // Guarda el alimento si todavía no lo teníamos.
  // Devuelve true si era nuevo, para poder avisar al usuario.
  bool saveIfNew(Food food) {
    if (_foods.any((f) => f.key == food.key)) return false;
    _foods.insert(0, food); // los más recientes, primero
    _changed();
    return true;
  }

  void remove(Food food) {
    _foods.removeWhere((f) => f.key == food.key);
    _changed();
  }
    // El alimento guardado con esa clave, o null si no hay ninguno.
  Food? byKey(String key) {
    for (final f in _foods) {
      if (f.key == key) return f;
    }
    return null;
  }

  bool hasKey(String key) => byKey(key) != null;

  // Cambia un alimento por su versión corregida, en el mismo sitio de la lista.
  void replace(Food old, Food updated) {
    final index = _foods.indexWhere((f) => f.key == old.key);
    if (index == -1) {
      saveIfNew(updated);
      return;
    }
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
    if (text == null) return;

    final list = jsonDecode(text) as List<dynamic>;
    _foods
      ..clear()
      ..addAll(list.map((f) => Food.fromJson(f as Map<String, dynamic>)));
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

final foodsStore = FoodsStore();