import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary_entry.dart';
import '../utils.dart';

// El plan de comidas: lo que QUIERES comer cada día.
// Cada elemento tiene la misma forma que una entrada del diario (alimento,
// cantidad, comida y día), así pasarlo al diario es copiarlo tal cual.
class PlanStore extends ChangeNotifier {
  static const String _storageKey = 'meal_plan';

  final List<DiaryEntry> _entries = [];

  List<DiaryEntry> entriesOn(DateTime date) {
    final day = dateOnly(date);
    return _entries.where((e) => dateOnly(e.date) == day).toList();
  }

  List<DiaryEntry> entriesFor(DateTime date, String mealId) =>
      entriesOn(date).where((e) => e.mealId == mealId).toList();

  void add(DiaryEntry entry) {
    _entries.add(entry);
    _changed();
  }

  void remove(DiaryEntry entry) {
    _entries.remove(entry);
    _changed();
  }

  void replace(DiaryEntry old, DiaryEntry updated) {
    final index = _entries.indexOf(old);
    if (index == -1) return;
    _entries[index] = updated;
    _changed();
  }

  // Vacía un día entero. Devuelve lo que había, para poder deshacer.
  List<DiaryEntry> clearDay(DateTime date) {
    final removed = entriesOn(date);
    _entries.removeWhere(removed.contains);
    _changed();
    return removed;
  }

  void addAll(List<DiaryEntry> entries) {
    _entries.addAll(entries);
    _changed();
  }

  // Al borrar una comida, su plan también desaparece.
  void removeEntriesOfMeal(String mealId) {
    _entries.removeWhere((e) => e.mealId == mealId);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    _entries.clear();
    if (text != null) {
      final list = jsonDecode(text) as List<dynamic>;
      _entries.addAll(
        list.map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>)),
      );
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_entries.map((e) => e.toJson()).toList()),
    );
  }
}

final planStore = PlanStore();
