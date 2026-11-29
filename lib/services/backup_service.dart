import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/body_entry.dart';
import '../models/diary_entry.dart';
import '../models/food.dart';
import '../models/goals.dart';
import '../models/meal.dart';
import '../models/meal_idea.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/supplement.dart';
import '../models/user_profile.dart';
import '../models/water_entry.dart';
import '../stores/body_store.dart';
import '../stores/diary.dart';
import '../stores/foods_store.dart';
import '../stores/favorites_store.dart';
import '../stores/goals_store.dart';
import '../stores/ideas_store.dart';
import '../stores/meals_store.dart';
import '../stores/pantry_store.dart';
import '../stores/plan_store.dart';
import '../stores/supplements_store.dart';
import '../stores/profile_store.dart';
import '../stores/recipes_store.dart';
import '../stores/water_store.dart';

// Un error con un mensaje que podemos enseñar tal cual.
class BackupException implements Exception {
  BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

// Lo que contiene una copia ya comprobada (para enseñarlo antes de restaurar).
class BackupInfo {
  const BackupInfo({
    required this.exportedAt,
    required this.data,
    required this.counts,
  });

  final DateTime? exportedAt;
  final Map<String, dynamic> data; // el contenido, ya validado
  final Map<String, int> counts; // "Recetas" -> 3
}

class BackupService {
  static const String _appId = 'calorie_counter';
  static const int _format = 1; // versión del formato del archivo
  static const String _lastBackupKey = 'last_backup';

  // Las claves donde cada almacén guarda sus datos (tienen que coincidir con
  // las de los almacenes) y qué valen "de fábrica" si la copia no las trae.
  static final Map<String, String> _defaults = {
    'diary_entries_v2': '[]',
    'goals': jsonEncode(Goals.defaults.toJson()),
    'meals': jsonEncode(defaultMeals.map((m) => m.toJson()).toList()),
    'my_foods': '[]',
    'body_entries': '[]',
    'water_entries': '[]',
    'user_profile': jsonEncode(const UserProfile().toJson()),
    'recipes': '[]',
    'pantry': '[]',
    'meal_plan': '[]',
    'supplements': '{"list": [], "taken": {}}',
    'meal_ideas': '[]',
    'favorite_foods': '[]',
  };

  // Crea la copia: el nombre del archivo y su contenido.
  static Future<({String fileName, Uint8List bytes})> create() async {
    final prefs = await SharedPreferences.getInstance();

    final data = <String, dynamic>{};
    for (final key in _defaults.keys) {
      data[key] = jsonDecode(prefs.getString(key) ?? _defaults[key]!);
    }

    final now = DateTime.now();
    final backup = {
      'app': _appId,
      'format': _format,
      'exportedAt': now.toIso8601String(),
      'data': data,
    };

    String two(int n) => n.toString().padLeft(2, '0');
    return (
      fileName: 'calorie_counter_${now.year}-${two(now.month)}-${two(now.day)}.json',
      bytes: Uint8List.fromList(utf8.encode(jsonEncode(backup))),
    );
  }

  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastBackupKey, DateTime.now().toIso8601String());
  }

  static Future<DateTime?> lastBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_lastBackupKey);
    return text == null ? null : DateTime.tryParse(text);
  }

  static List<dynamic> _list(dynamic value) => value as List<dynamic>;

  // Lee y COMPRUEBA un archivo, sin tocar nada de lo que hay guardado.
  static BackupInfo parse(Uint8List bytes) {
    final Map<String, dynamic> root;
    try {
      root = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('El archivo no es una copia de seguridad válida.');
    }

    if (root['app'] != _appId) {
      throw BackupException('Este archivo no es una copia de Calorie Counter.');
    }
    final format = root['format'];
    if (format is! int || format > _format) {
      throw BackupException(
        'Esta copia es de una versión más reciente de la app. Actualiza la app.',
      );
    }
    final raw = root['data'];
    if (raw is! Map<String, dynamic>) {
      throw BackupException('La copia está incompleta.');
    }

    // Para cada clave: lo que traiga la copia o, si falta, el valor de fábrica.
    final data = <String, dynamic>{
      for (final key in _defaults.keys)
        key: raw.containsKey(key) ? raw[key] : jsonDecode(_defaults[key]!),
    };

    // Probamos a leerlo TODO con los modelos de la app. Si algo falla,
    // paramos aquí y no se cambia nada.
    final Map<String, int> counts;
    try {
      final entries = _list(data['diary_entries_v2'])
          .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      Goals.fromJson(data['goals'] as Map<String, dynamic>);
      final meals = _list(data['meals'])
          .map((m) => Meal.fromJson(m as Map<String, dynamic>))
          .toList();
      final foods = _list(data['my_foods'])
          .map((f) => Food.fromJson(f as Map<String, dynamic>))
          .toList();
      final body = _list(data['body_entries'])
          .map((b) => BodyEntry.fromJson(b as Map<String, dynamic>))
          .toList();
      final water = _list(data['water_entries'])
          .map((w) => WaterEntry.fromJson(w as Map<String, dynamic>))
          .toList();
      UserProfile.fromJson(data['user_profile'] as Map<String, dynamic>);
      final recipes = _list(data['recipes'])
          .map((r) => Recipe.fromJson(r as Map<String, dynamic>))
          .toList();
      final pantry = _list(data['pantry'])
          .map((p) => PantryItem.fromJson(p as Map<String, dynamic>))
          .toList();
      final plan = _list(data['meal_plan'])
          .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      final favorites = _list(data['favorite_foods'])
          .map((f) => Food.fromJson(f as Map<String, dynamic>))
          .toList();
      final ideas = _list(data['meal_ideas'])
          .map((i) => MealIdea.fromJson(i as Map<String, dynamic>))
          .toList();
      final supplementsData = data['supplements'] as Map<String, dynamic>;
      final supplements = _list(supplementsData['list'])
          .map((s) => Supplement.fromJson(s as Map<String, dynamic>))
          .toList();
      final supplementDays = supplementsData['taken'] as Map<String, dynamic>;
      for (final ids in supplementDays.values) {
        for (final id in _list(ids)) {
          id as String; // si no es un texto, la copia no vale
        }
      }

      counts = {
        'Alimentos registrados en el diario': entries.length,
        'Comidas': meals.length,
        'Mis alimentos': foods.length,
        'Recetas': recipes.length,
        'Productos en la despensa': pantry.length,
        'Alimentos en el plan semanal': plan.length,
        'Ideas de comidas': ideas.length,
        'Favoritos': favorites.length,
        'Suplementos': supplements.length,
        'Días con suplementos marcados': supplementDays.length,
        'Registros del cuerpo': body.length,
        'Registros de agua': water.length,
      };
    } catch (_) {
      throw BackupException('La copia está dañada o es incompatible.');
    }

    final exported = root['exportedAt'];
    return BackupInfo(
      exportedAt: exported is String ? DateTime.tryParse(exported) : null,
      data: data,
      counts: counts,
    );
  }

  // Sustituye TODOS los datos actuales por los de la copia.
  static Future<void> restore(BackupInfo info) async {
    final prefs = await SharedPreferences.getInstance();
    for (final entry in info.data.entries) {
      await prefs.setString(entry.key, jsonEncode(entry.value));
    }

    // Volvemos a cargar los almacenes: la app muestra lo restaurado al instante.
    await diary.load();
    await goalsStore.load();
    await mealsStore.load();
    await foodsStore.load();
    await bodyStore.load();
    await waterStore.load();
    await profileStore.load();
    await recipesStore.load();
    await pantryStore.load();
    await planStore.load();
    await supplementsStore.load();
    await ideasStore.load();
    await favoritesStore.load();
  }
}