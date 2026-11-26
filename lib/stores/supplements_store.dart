import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/supplement.dart';
import '../utils.dart';

class SupplementsStore extends ChangeNotifier {
  static const String _storageKey = 'supplements';

  final List<Supplement> _supplements = [];
  List<Supplement> get supplements => List.unmodifiable(_supplements);

  // Qué se tomó cada día: "2026-11-26" -> ids de los suplementos marcados.
  final Map<String, Set<String>> _taken = {};

  static String _dayKey(DateTime date) =>
      dateOnly(date).toIso8601String().substring(0, 10);

  bool isTaken(DateTime date, String id) =>
      _taken[_dayKey(date)]?.contains(id) ?? false;

  int takenCount(DateTime date) =>
      _supplements.where((s) => isTaken(date, s.id)).length;

  void setTaken(DateTime date, String id, bool taken) {
    final key = _dayKey(date);
    final set = _taken.putIfAbsent(key, () => <String>{});
    taken ? set.add(id) : set.remove(id);
    if (set.isEmpty) _taken.remove(key);
    _changed();
  }

  // Guarda un suplemento: si ya existía (mismo id) lo sustituye; si no, lo añade.
  void save(Supplement supplement) {
    final index = _supplements.indexWhere((s) => s.id == supplement.id);
    if (index == -1) {
      _supplements.add(supplement);
    } else {
      _supplements[index] = supplement;
    }
    _changed();
  }

  // Lo quita de la lista. Lo marcado en días anteriores se conserva, para que
  // "Deshacer" lo recupere tal cual (y no se muestra mientras no esté en la lista).
  void remove(String id) {
    _supplements.removeWhere((s) => s.id == id);
    _changed();
  }

  // Vuelve a ponerlo en su sitio (para "Deshacer").
  void restore(Supplement supplement, int index) {
    _supplements.insert(index.clamp(0, _supplements.length), supplement);
    _changed();
  }

  // Cambia el orden de la lista (arrastrando). newIndex ya es la posición
  // final, una vez quitado el elemento (así lo da onReorderItem).
  void reorder(int oldIndex, int newIndex) {
    _supplements.insert(newIndex, _supplements.removeAt(oldIndex));
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    _supplements.clear();
    _taken.clear();
    if (text != null) {
      final data = jsonDecode(text) as Map<String, dynamic>;
      _supplements.addAll(
        (data['list'] as List<dynamic>)
            .map((s) => Supplement.fromJson(s as Map<String, dynamic>)),
      );
      final taken = data['taken'] as Map<String, dynamic>;
      for (final e in taken.entries) {
        _taken[e.key] = {for (final id in e.value as List<dynamic>) id as String};
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'list': _supplements.map((s) => s.toJson()).toList(),
        'taken': {for (final e in _taken.entries) e.key: e.value.toList()},
      }),
    );
  }
}

final supplementsStore = SupplementsStore();
