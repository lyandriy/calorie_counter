import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pantry_item.dart';
import '../utils.dart';

class PantryStore extends ChangeNotifier {
  static const String _storageKey = 'pantry';

  final List<PantryItem> _items = [];

  // Primero lo que caduca antes; lo que no tiene fecha, al final y por nombre.
  List<PantryItem> get items {
    final list = List.of(_items);
    list.sort((a, b) {
      final ea = a.expiry, eb = b.expiry;
      if (ea != null && eb != null && ea != eb) return ea.compareTo(eb);
      if (ea != null && eb == null) return -1;
      if (ea == null && eb != null) return 1;
      return normalizeText(a.name).compareTo(normalizeText(b.name));
    });
    return List.unmodifiable(list);
  }

  // Guarda un producto: si ya existía (mismo id) lo sustituye; si no, lo añade.
  void save(PantryItem item) {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) {
      _items.add(item);
    } else {
      _items[index] = item;
    }
    _changed();
  }

  void remove(String id) {
    _items.removeWhere((i) => i.id == id);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    _items.clear();
    if (text != null) {
      final list = jsonDecode(text) as List<dynamic>;
      _items.addAll(
        list.map((i) => PantryItem.fromJson(i as Map<String, dynamic>)),
      );
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((i) => i.toJson()).toList()),
    );
  }
}

final pantryStore = PantryStore();
