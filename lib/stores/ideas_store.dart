import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal_idea.dart';
import '../utils.dart';

class IdeasStore extends ChangeNotifier {
  static const String _storageKey = 'meal_ideas';

  final List<MealIdea> _ideas = [];

  // Por orden alfabético, para encontrarlas fácilmente.
  List<MealIdea> get ideas {
    final list = List.of(_ideas)
      ..sort((a, b) =>
          normalizeText(a.food.name).compareTo(normalizeText(b.food.name)));
    return List.unmodifiable(list);
  }

  List<MealIdea> ideasFor(String mealId) =>
      ideas.where((i) => i.suitsMeal(mealId)).toList();

  // Guarda una idea: si ya existía (mismo id) la sustituye; si no, la añade.
  void save(MealIdea idea) {
    final index = _ideas.indexWhere((i) => i.id == idea.id);
    if (index == -1) {
      _ideas.add(idea);
    } else {
      _ideas[index] = idea;
    }
    _changed();
  }

  void remove(String id) {
    _ideas.removeWhere((i) => i.id == id);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    _ideas.clear();
    if (text != null) {
      final list = jsonDecode(text) as List<dynamic>;
      _ideas.addAll(
        list.map((i) => MealIdea.fromJson(i as Map<String, dynamic>)),
      );
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_ideas.map((i) => i.toJson()).toList()),
    );
  }
}

final ideasStore = IdeasStore();
