import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/water_entry.dart';
import '../utils.dart';

class WaterStore extends ChangeNotifier {
  static const String _storageKey = 'water_entries';

  final List<WaterEntry> _entries = [];

  List<WaterEntry> entriesOn(DateTime date) {
    final day = dateOnly(date);
    return _entries.where((e) => e.date == day).toList();
  }

  // Los ml bebidos ese día (la suma de todas sus entradas).
  int totalOn(DateTime date) =>
      entriesOn(date).fold(0, (sum, e) => sum + e.ml);

  void add(DateTime date, int ml) {
    _entries.add(WaterEntry(date: dateOnly(date), ml: ml));
    _changed();
  }

  // Quita la última entrada de ese día. Devuelve los ml quitados (o null si no había).
  int? removeLast(DateTime date) {
    final day = dateOnly(date);
    final index = _entries.lastIndexWhere((e) => e.date == day);
    if (index == -1) return null;

    final removed = _entries.removeAt(index);
    _changed();
    return removed.ml;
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
    _entries
      ..clear()
      ..addAll(list.map((e) => WaterEntry.fromJson(e as Map<String, dynamic>)));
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

final waterStore = WaterStore();