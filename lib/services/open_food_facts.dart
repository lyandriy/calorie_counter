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

// Cuenta cuántas peticiones hemos hecho en el último minuto (ventana
// deslizante). Así sabemos exactamente cuánto falta para poder repetir,
// en vez de bloquear un minuto entero a ciegas.
class _RateLimiter {
  _RateLimiter(this.maxPerMinute);

  final int maxPerMinute;
  final List<DateTime> _times = [];

  void _clean() {
    final limit = DateTime.now().subtract(const Duration(minutes: 1));
    _times.removeWhere((t) => t.isBefore(limit));
  }

  // Segundos hasta que quede libre un hueco (0 = ya se puede).
  int get secondsToWait {
    _clean();
    if (_times.length < maxPerMinute) return 0;
    final free = _times.first.add(const Duration(minutes: 1));
    return free.difference(DateTime.now()).inSeconds + 1;
  }

  void record() => _times.add(DateTime.now());
}

// Un resultado de la búsqueda de texto: lo justo para enseñarlo en la lista.
// Los nutrientes completos se piden al tocarlo (OpenFoodFacts.product).
class OffResult {
  const OffResult({
    required this.code,
    required this.name,
    this.brand,
    this.kcal,
  });

  final String code;
  final String name;
  final String? brand;
  final int? kcal; // aproximadas, por 100 g; no siempre vienen

  String get summary {
    final parts = [
      ?brand,
      kcal != null ? '~$kcal kcal · 100 g' : 'Toca para ver los nutrientes',
    ];
    return parts.join(' · ');
  }
}

class OpenFoodFacts {
  // La búsqueda de texto va a search-a-licious, el buscador nuevo de
  // Open Food Facts: responde en menos de un segundo, mientras que el
  // antiguo /cgi/search.pl casi siempre responde 503 (saturado).
  // No trae la tabla nutricional completa, así que esa se pide a la API de
  // producto solo cuando eliges un resultado.
  static const String _searchHost = 'search.openfoodfacts.org';
  static const String _productHost = 'world.openfoodfacts.org';
  static const String _fields =
      'code,product_name,product_name_es,product_name_uk,brands,nutriments';
  static const String _searchFields =
      'code,product_name,product_name_es,product_name_uk,brands,nutriscore_data';

  // La API pide identificar la app: NombreApp/Versión (correo de contacto).
  // Pon aquí tu correo. En el navegador no se puede cambiar esta cabecera,
  // así que solo la enviamos fuera de la web.
  static final Map<String, String> _headers = {
    if (!kIsWeb) 'User-Agent': 'CalorieCounter/1.0 (TU_CORREO@ejemplo.com)',
  };

  // La API de producto corta (429) tras ~12 peticiones seguidas.
  static final _productLimiter = _RateLimiter(12);
  static final _searchLimiter = _RateLimiter(30);

  // Si un servidor responde 429 (demasiadas peticiones), esperamos lo que
  // diga su cabecera Retry-After. Cada servidor por separado.
  static final Map<String, DateTime> _blockedUntil = {};

  // Resultados ya obtenidos, para no repetir la misma petición.
  static final Map<String, List<OffResult>> _searchCache = {};
  // Productos por código. null = existe, pero sin datos útiles.
  static final Map<String, Food?> _productCache = {};

  // Búsqueda por texto: una sola petición, rápida.
  static Future<List<OffResult>> search(String query) async {
    final text = query.trim().toLowerCase();
    if (text.length < 3) throw OffException('Escribe al menos 3 letras.');

    final cached = _searchCache[text];
    if (cached != null) return cached;

    _checkLimits(_searchHost, _searchLimiter);
    _searchLimiter.record();

    // Solo productos con la tabla nutricional completa.
    final data = await _getJson(
      Uri.https(_searchHost, '/search', {
        'q': '$text states_tags:"en:nutrition-facts-completed"',
        'langs': 'es,en',
        'page_size': '25',
        'fields': _searchFields,
      }),
    );

    final results = <OffResult>[];
    final seen = <String>{};
    for (final hit in (data?['hits'] as List<dynamic>?) ?? []) {
      final result = _toResult(hit as Map<String, dynamic>);
      if (result != null && seen.add(barcodeKey(result.code))) {
        results.add(result);
      }
    }

    _searchCache[text] = results;
    return results;
  }

  // Un producto completo por su código (al elegir un resultado).
  static Future<Food> product(String code) async {
    final key = barcodeKey(code);
    if (!_productCache.containsKey(key)) {
      _checkLimits(_productHost, _productLimiter);
      _productLimiter.record();
      final data = await _getJson(
        Uri.https(_productHost, '/api/v2/product/$code', {'fields': _fields}),
      );
      // Si el producto no existe, no viene la clave "product" (o es un 404).
      final product = data?['product'];
      if (product is! Map<String, dynamic>) {
        throw OffException(
          'No hay ningún producto con ese código en Open Food Facts.',
        );
      }
      _productCache[key] = _toFood(product);
    }

    final food = _productCache[key];
    if (food == null) {
      throw OffException('El producto existe, pero no tiene datos de calorías.');
    }
    return food;
  }

  // Búsqueda por código de barras.
  static Future<Food> byBarcode(String rawCode) async {
    final code = rawCode.trim();
    if (!isValidBarcode(code)) {
      throw OffException('Ese código de barras no es válido.');
    }
    return product(code);
  }

  // Convierte un resultado del buscador en OffResult (null si no sirve).
  static OffResult? _toResult(Map<String, dynamic> hit) {
    final code = hit['code']?.toString() ?? '';
    if (code.isEmpty) return null;

    String nameIn(String field) => (hit[field] as String?)?.trim() ?? '';
    final name = [
      nameIn('product_name_es'),
      nameIn('product_name'),
      nameIn('product_name_uk'),
    ].firstWhere((n) => n.isNotEmpty, orElse: () => '');
    if (name.isEmpty) return null;

    // Las marcas vienen como lista y con prefijo: ["xx:danone"].
    String? brand;
    final brands = hit['brands'];
    if (brands is List && brands.isNotEmpty) {
      brand = brands.first.toString().replaceFirst(RegExp(r'^\w\w:'), '').trim();
    } else if (brands is String) {
      brand = brands.split(',').first.trim();
    }
    if (brand != null && brand.isEmpty) brand = null;

    // Las kcal aproximadas salen de los datos del Nutri-Score (en kJ).
    int? kcal;
    final components = (hit['nutriscore_data'] as Map?)?['components'] as Map?;
    for (final c in (components?['negative'] as List?) ?? []) {
      if (c is Map && c['id'] == 'energy') {
        final kj = _number(c['value']);
        if (kj != null && kj >= 0) kcal = (kj / 4.184).round();
      }
    }

    return OffResult(code: code, name: name, brand: brand, kcal: kcal);
  }


  // Comprueba que el servidor no nos ha pedido esperar y que no
  // superamos el límite de peticiones por minuto.
  static void _checkLimits(String host, _RateLimiter limiter) {
    final now = DateTime.now();

    final blocked = _blockedUntil[host];
    if (blocked != null && now.isBefore(blocked)) {
      final seconds = blocked.difference(now).inSeconds + 1;
      throw OffException(
        'Open Food Facts nos pide esperar. Prueba en $seconds s.',
      );
    }

    final wait = limiter.secondsToWait;
    if (wait > 0) {
      throw OffException('Demasiadas búsquedas seguidas. Prueba en $wait s.');
    }
  }

  // Hace la petición y devuelve el JSON (o null si el servidor dice 404).
  static Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw OffException('Open Food Facts tarda demasiado. Inténtalo de nuevo.');
    } catch (e) {
      debugPrint('Open Food Facts: $e'); // el detalle técnico, para la consola
      throw OffException('No se pudo conectar con Open Food Facts.');
    }

    if (response.statusCode == 404) return null;

    if (response.statusCode == 429) {
      // Esperamos lo que diga el servidor (o 30 s si no lo dice).
      final retry =
          (int.tryParse(response.headers['retry-after'] ?? '') ?? 30)
              .clamp(1, 300);
      _blockedUntil[uri.host] = DateTime.now().add(Duration(seconds: retry));
      throw OffException(
        'Open Food Facts nos pide esperar. Prueba en $retry s.',
      );
    }
    if (response.statusCode >= 500) {
      // Fallo puntual del servidor: no bloqueamos, se puede reintentar ya.
      throw OffException(
        'Open Food Facts no responde ahora mismo. Inténtalo de nuevo.',
      );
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