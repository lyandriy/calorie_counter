import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/body_entry.dart';
import '../utils.dart';

class BodyStore extends ChangeNotifier {
  static const String _storageKey = 'body_entries';

  // De la más reciente a la más antigua.
  final List<BodyEntry> _entries = [];
  List<BodyEntry> get entries => List.unmodifiable(_entries);

  // El registro de un día, o null si no hay.
  BodyEntry? entryOn(DateTime date) {
    final day = dateOnly(date);
    for (final e in _entries) {
      if (e.date == day) return e;
    }
    return null;
  }

  // Guarda un registro. Hay uno por día: si ya existía, se sustituye.
  void save(BodyEntry entry) {
    _entries.removeWhere((e) => e.date == entry.date);
    if (entry.values.isNotEmpty) _entries.add(entry);
    _entries.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void remove(DateTime date) {
    final day = dateOnly(date);
    _entries.removeWhere((e) => e.date == day);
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
    _entries
      ..clear()
      ..addAll(list.map((e) => BodyEntry.fromJson(e as Map<String, dynamic>)))
      ..sort((a, b) => b.date.compareTo(a.date));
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

final bodyStore = BodyStore();