import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/food.dart';
import '../utils.dart';

// Un error con un mensaje que podemos enseñar tal cual al usuario.
class OffException implements Exception {
  OffException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenFoodFacts {
  static const String _host = 'world.openfoodfacts.org';
  static const String _fields =
      'code,product_name,product_name_es,product_name_uk,brands,nutriments';

  // La API pide identificar la app: NombreApp/Versión (correo de contacto).
  // Pon aquí tu correo. En el navegador no se puede cambiar esta cabecera,
  // así que solo la enviamos fuera de la web.
  static final Map<String, String> _headers = {
    if (!kIsWeb) 'User-Agent': 'CalorieCounter/1.0 (TU_CORREO@ejemplo.com)',
  };

  // Búsquedas de texto: máximo ~10 por minuto.
  static const Duration _minSearchInterval = Duration(seconds: 8);
  static const Duration _minBarcodeInterval = Duration(seconds: 4);
  static DateTime? _lastSearch;
  static DateTime? _lastBarcode;
  static DateTime? _blockedUntil; // si el servidor nos pide esperar

  // Resultados ya obtenidos, para no repetir la misma petición.
  static final Map<String, List<Food>> _searchCache = {};
  static final Map<String, Food> _barcodeCache = {};

  // Búsqueda por texto.
  static Future<List<Food>> search(String query) async {
    final text = query.trim().toLowerCase();
    if (text.length < 3) throw OffException('Escribe al menos 3 letras.');

    final cached = _searchCache[text];
    if (cached != null) return cached;

    _checkLimits(_lastSearch, _minSearchInterval);
    _lastSearch = DateTime.now();

    final data = await _getJson(
      Uri.https(_host, '/cgi/search.pl', {
        'search_terms': text,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '20',
        'fields': _fields,
      }),
    );

    final products = (data?['products'] as List<dynamic>?) ?? [];
    final foods = <Food>[];
    for (final p in products) {
      final food = _toFood(p as Map<String, dynamic>);
      if (food != null) foods.add(food);
    }

    _searchCache[text] = foods;
    return foods;
  }

  // Búsqueda por código de barras.
  static Future<Food> byBarcode(String rawCode) async {
    final code = rawCode.trim();
    if (!isValidBarcode(code)) {
      throw OffException('Ese código de barras no es válido.');
    }

    final cached = _barcodeCache[barcodeKey(code)];
    if (cached != null) return cached;

    _checkLimits(_lastBarcode, _minBarcodeInterval);
    _lastBarcode = DateTime.now();

    final data = await _getJson(
      Uri.https(_host, '/api/v2/product/$code', {'fields': _fields}),
    );

    // Si el producto no existe, no viene la clave "product" (o es un 404).
    final product = data?['product'];
    if (product is! Map<String, dynamic>) {
      throw OffException(
        'No hay ningún producto con ese código en Open Food Facts.',
      );
    }

    final food = _toFood(product);
    if (food == null) {
      throw OffException('El producto existe, pero no tiene datos de calorías.');
    }

    _barcodeCache[barcodeKey(code)] = food;
    return food;
  }

  // Comprueba que no nos han pedido esperar y que ha pasado el tiempo mínimo.
  static void _checkLimits(DateTime? last, Duration minInterval) {
    final now = DateTime.now();

    final blocked = _blockedUntil;
    if (blocked != null && now.isBefore(blocked)) {
      final seconds = blocked.difference(now).inSeconds + 1;
      throw OffException(
        'Open Food Facts nos pide esperar. Prueba en $seconds s.',
      );
    }

    if (last != null && now.difference(last) < minInterval) {
      throw OffException('Espera unos segundos antes de volver a buscar.');
    }
  }

  // Hace la petición y devuelve el JSON (o null si el servidor dice 404).
  static Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw OffException('Open Food Facts tarda demasiado. Inténtalo de nuevo.');
    } catch (e) {
      debugPrint('Open Food Facts: $e'); // el detalle técnico, para la consola
      throw OffException('No se pudo conectar con Open Food Facts.');
    }

    if (response.statusCode == 404) return null;

    if (response.statusCode == 429 || response.statusCode == 503) {
      _blockedUntil = DateTime.now().add(const Duration(minutes: 1));
      throw OffException('Open Food Facts está saturado. Prueba en un minuto.');
    }
    if (response.statusCode != 200) {
      throw OffException('Error del servidor (${response.statusCode}).');
    }

    try {
      // bodyBytes + utf8 para que los acentos salgan bien.
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      throw OffException('Respuesta inesperada del servidor.');
    }
  }

  // Convierte un producto de Open Food Facts en nuestro Food.
  // Devuelve null si los datos no sirven.
  static Food? _toFood(Map<String, dynamic> p) {
    final nutriments = p['nutriments'];
    if (nutriments is! Map<String, dynamic>) return null;

    // El nombre: en español si lo hay; si no, el general; si no, en ucraniano.
    String nameIn(String field) => (p[field] as String?)?.trim() ?? '';
    final name = [
      nameIn('product_name_es'),
      nameIn('product_name'),
      nameIn('product_name_uk'),
    ].firstWhere((n) => n.isNotEmpty, orElse: () => '');
    if (name.isEmpty) return null;

    // Calorías: si faltan en kcal, las sacamos de los kJ (1 kcal = 4,184 kJ).
    var kcal = _number(nutriments['energy-kcal_100g']);
    if (kcal == null) {
      final kj = _number(nutriments['energy_100g']);
      if (kj != null) kcal = kj / 4.184;
    }
    if (kcal == null || kcal < 0 || kcal > 950) return null;

    final protein = _number(nutriments['proteins_100g']) ?? 0.0;
    final carbs = _number(nutriments['carbohydrates_100g']) ?? 0.0;
    final fat = _number(nutriments['fat_100g']) ?? 0.0;
    final fiber = _number(nutriments['fiber_100g']) ?? 0.0;
    // Los azúcares, solo si vienen y tienen sentido (si no, "sin datos").
    var sugars = _number(nutriments['sugars_100g']);
    if (sugars != null && (sugars < 0 || sugars > carbs + 0.5)) sugars = null;
    // 100 g no pueden llevar más de ~100 g de macros: dato erróneo.
    if (fiber < 0 || protein + carbs + fat + fiber > 110) return null;

    final brand = (p['brands'] as String?)?.split(',').first.trim();

    return Food(
      name: name,
      brand: (brand == null || brand.isEmpty) ? null : brand,
      barcode: p['code']?.toString(),
      states: {
        'Natural': Nutrition(
          kcal.round(),
          protein,
          carbs,
          fat,
          fiber,
          sugars?.clamp(0, carbs).toDouble(),
        ),
      },
    );
  }

  // Los números pueden venir como número o como texto.
  static double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}