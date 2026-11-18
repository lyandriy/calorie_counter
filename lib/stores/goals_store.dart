import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goals.dart';


class GoalsStore extends ChangeNotifier {
  static const String _storageKey = 'goals';

  Goals _goals = Goals.defaults;
  Goals get goals => _goals;

  void update(Goals newGoals) {
    _goals = newGoals;
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text == null) return; // primera vez: nos quedamos con los valores iniciales
    _goals = Goals.fromJson(jsonDecode(text) as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_goals.toJson()));
  }
}

final goalsStore = GoalsStore();