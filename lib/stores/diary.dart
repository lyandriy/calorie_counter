import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/day_totals.dart';
import '../models/diary_entry.dart';
import '../models/food.dart';
import '../models/meal.dart';
import '../utils.dart';

class Diary extends ChangeNotifier {
  static const String _storageKey = 'diary_entries_v2';

  final List<DiaryEntry> _entries = [];

  // El día que se está mostrando (empieza siendo hoy).
  DateTime _selectedDate = dateOnly(DateTime.now());
  DateTime get selectedDate => _selectedDate;

  void selectDate(DateTime date) {
    _selectedDate = dateOnly(date);
    notifyListeners();
  }

  void changeDay(int days) => selectDate(addDays(_selectedDate, days));

  // ── CAMBIO 1 ─────────────────────────────────────────────────────────
  // Antes aquí solo estaba el getter _dayEntries. Ahora hay cuatro piezas.

  // Entradas de un día cualquiera (no depende del día seleccionado).
  List<DiaryEntry> entriesOn(DateTime date) {
    final day = dateOnly(date);
    return _entries.where((e) => dateOnly(e.date) == day).toList();
  }

  // Entradas del día que se está mostrando.
  List<DiaryEntry> get _dayEntries => entriesOn(_selectedDate);

  // Totales de un día cualquiera.
  DayTotals totalsOn(DateTime date) {
    final entries = entriesOn(date);
    return DayTotals(
      date: dateOnly(date),
      calories: entries.fold(0, (sum, e) => sum + e.calories),
      protein: entries.fold(0.0, (sum, e) => sum + e.protein),
      carbs: entries.fold(0.0, (sum, e) => sum + e.carbs),
      fat: entries.fold(0.0, (sum, e) => sum + e.fat),
      fiber: entries.fold(0.0, (sum, e) => sum + e.fiber),
      carbSplit: carbSplitOf(entries),
      entryCount: entries.length,
    );
  }

  // Los 7 días de la semana que empieza en `monday`.
  List<DayTotals> weekTotals(DateTime monday) => [
        for (var i = 0; i < 7; i++) totalsOn(addDays(monday, i)),
      ];
  // ─────────────────────────────────────────────────────────────────────

  // Todas las entradas de la semana que empieza en `monday`.
  List<DiaryEntry> entriesInWeek(DateTime monday) => [
        for (var i = 0; i < 7; i++) ...entriesOn(addDays(monday, i)),
      ];

  void add(DiaryEntry entry) {
    _entries.add(entry);
    notifyListeners();
    _save();
  }

  void remove(DiaryEntry entry) {
    _entries.remove(entry);
    notifyListeners();
    _save();
  }

  void replace(DiaryEntry old, DiaryEntry updated) {
    final index = _entries.indexOf(old);
    if (index == -1) return;
    _entries[index] = updated;
    notifyListeners();
    _save();
  }

  List<DiaryEntry> entriesFor(Meal meal) =>
      _dayEntries.where((e) => e.mealId == meal.id).toList();

  // Borra los alimentos de una comida en TODOS los días.
  void removeEntriesOfMeal(String mealId) {
    _entries.removeWhere((e) => e.mealId == mealId);
    notifyListeners();
    _save();
  }

  // ── CAMBIO 2 ─────────────────────────────────────────────────────────
  // Los cuatro totales del día seleccionado ahora usan totalsOn.
  int get totalCalories => totalsOn(_selectedDate).calories;
  double get totalProtein => totalsOn(_selectedDate).protein;
  double get totalCarbs => totalsOn(_selectedDate).carbs;
  double get totalFat => totalsOn(_selectedDate).fat;
  double get totalFiber => totalsOn(_selectedDate).fiber;
  CarbSplit get totalCarbSplit => totalsOn(_selectedDate).carbSplit;

  // Hidratos simples y complejos de una lista de entradas.
  static CarbSplit carbSplitOf(Iterable<DiaryEntry> entries) =>
      CarbSplit.of([for (final e in entries) (carbs: e.carbs, sugars: e.sugars)]);
  // ─────────────────────────────────────────────────────────────────────

  int caloriesFor(Meal meal) =>
      entriesFor(meal).fold(0, (sum, e) => sum + e.calories);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text == null) return;

    final list = jsonDecode(text) as List<dynamic>;
    _entries
      ..clear()
      ..addAll(
        list.map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>)),
      );
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final text = jsonEncode(_entries.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, text);
  }
}

// Una única instancia, accesible desde cualquier pantalla.
final diary = Diary();