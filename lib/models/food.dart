import '../utils.dart';

// Valores nutricionales por cada 100 g: calorías, proteínas, hidratos, grasas,
// fibra y azúcares.
class Nutrition {
  const Nutrition(
    this.calories,
    this.protein,
    this.carbs,
    this.fat, [
    this.fiber = 0, // opcional: 0 si no se conoce
    this.sugars, // opcional: null si no se conoce (¡no es lo mismo que 0!)
  ]);

  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  // Hidratos simples: "de los cuales azúcares" en las etiquetas.
  final double? sugars;

  // Hidratos complejos (sobre todo almidón): el resto de los hidratos.
  // null si no se conocen los azúcares.
  double? get complexCarbs {
    final s = sugars;
    return s == null ? null : (carbs - s).clamp(0, carbs).toDouble();
  }

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
        if (sugars != null) 'sugars': sugars,
      };

  factory Nutrition.fromJson(Map<String, dynamic> json) => Nutrition(
        json['calories'] as int,
        (json['protein'] as num).toDouble(),
        (json['carbs'] as num).toDouble(),
        (json['fat'] as num).toDouble(),
        // Los datos guardados antes de añadir la fibra no tienen esta clave.
        (json['fiber'] as num?)?.toDouble() ?? 0,
        (json['sugars'] as num?)?.toDouble(),
      );
}

// Cómo se reparten los hidratos de varios alimentos entre simples (azúcares)
// y complejos. Solo suma los alimentos con el dato de azúcares, y cuenta
// cuántos no lo tienen, para poder avisar.
class CarbSplit {
  const CarbSplit({
    required this.sugars,
    required this.complex,
    required this.known,
    required this.missing,
  });

  final double sugars; // gramos, de los alimentos con el dato
  final double complex; // gramos, de esos mismos alimentos
  final int known; // alimentos con el dato
  final int missing; // alimentos sin el dato

  static const empty = CarbSplit(sugars: 0, complex: 0, known: 0, missing: 0);

  bool get hasData => known > 0;
  bool get complete => missing == 0;

  // Cada elemento: los hidratos y los azúcares (null = sin dato) de un alimento.
  // Los que no tienen hidratos no cuentan como "sin dato": no hay nada que repartir.
  factory CarbSplit.of(Iterable<({double carbs, double? sugars})> items) {
    var sugars = 0.0, complex = 0.0, known = 0, missing = 0;
    for (final i in items) {
      final s = i.sugars;
      if (s == null) {
        if (i.carbs > 0) missing++;
        continue;
      }
      known++;
      sugars += s;
      complex += (i.carbs - s).clamp(0, i.carbs);
    }
    return CarbSplit(
      sugars: sugars,
      complex: complex,
      known: known,
      missing: missing,
    );
  }
}

// Una unidad de medida y a cuántos gramos equivale.
class FoodUnit {
  const FoodUnit(this.label, this.gramsPerUnit, {this.defaultAmount = 1});

  final String label;
  final double gramsPerUnit;
  final double defaultAmount; // cantidad que se propone al elegirla

  static const grams = FoodUnit('g', 1, defaultAmount: 100);

  Map<String, dynamic> toJson() => {
        'label': label,
        'gramsPerUnit': gramsPerUnit,
        'defaultAmount': defaultAmount,
      };

  factory FoodUnit.fromJson(Map<String, dynamic> json) => FoodUnit(
        json['label'] as String,
        (json['gramsPerUnit'] as num).toDouble(),
        defaultAmount: (json['defaultAmount'] as num).toDouble(),
      );
}

class Food {
  const Food({
    required this.name,
    required this.states,
    this.units = const [FoodUnit.grams],
    this.brand,
    this.barcode,
  });

  final String name;
  // Estado del alimento -> valores por 100 g. El primero es el predeterminado.
  final Map<String, Nutrition> states;
  final List<FoodUnit> units;
  final String? brand; // marca (productos de supermercado)
  final String? barcode; // código de barras

  String get defaultState => states.keys.first;
  Nutrition get defaultNutrition => states.values.first;

  // Identifica un alimento: su código de barras o, si no tiene, nombre y marca.
  String get key => barcode ?? '${name.toLowerCase()}|${brand ?? ''}';

  // ¿Coincide con lo buscado? `query` ya normalizado (normalizeText).
  // Vale si el texto está en el nombre o la marca, como siempre, o si cada
  // palabra está en el nombre, la marca o algún estado: así "lenteja cocida"
  // encuentra la lenteja (que tiene el estado "Hervida").
  bool matchesSearch(String query) {
    if (query.isEmpty) return true;
    final nameText = normalizeText(name);
    final brandText = normalizeText(brand ?? '');
    if (nameText.contains(query) || brandText.contains(query)) return true;

    final all = [nameText, brandText, ...states.keys.map(normalizeText)].join(' ');
    return _searchWords(query).every((alternatives) => alternatives.any(all.contains));
  }

  // El estado que se ha buscado ("lenteja cocida" -> "Hervida"), o null.
  String? stateFor(String query) {
    if (states.length < 2 || query.isEmpty) return null;
    final words = _searchWords(query);
    for (final state in states.keys) {
      final text = normalizeText(state);
      if (words.any((alternatives) => alternatives.any(text.contains))) {
        return state;
      }
    }
    return null;
  }

  // Cada palabra buscada, como lista de formas que valen: sin la terminación
  // (crudo/cruda/crudos -> "crud") y con sus sinónimos (cocido = hervido).
  static List<List<String>> _searchWords(String query) {
    return [
      for (final word in query.split(' ').where((w) => w.isNotEmpty))
        () {
          final stem = word.length > 4 ? word.replaceFirst(RegExp(r'[aos]+$'), '') : word;
          return [stem, ...?_synonyms[stem]];
        }(),
    ];
  }

  static const Map<String, List<String>> _synonyms = {
    'cocid': ['hervid'],
    'hervid': ['cocid'],
  };

  // "Danone · 52 kcal · 100 g", para mostrar en las listas.
  // Si tiene varios estados, indica a cuál corresponden las calorías.
  String get summary {
    final brandText = brand == null ? '' : '$brand · ';
    final stateText = states.length > 1 ? ' (${defaultState.toLowerCase()})' : '';
    return '$brandText${defaultNutrition.calories} kcal$stateText · 100 g';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'states': states.map((key, value) => MapEntry(key, value.toJson())),
        'units': units.map((u) => u.toJson()).toList(),
        'brand': brand,
        'barcode': barcode,
      };

  factory Food.fromJson(Map<String, dynamic> json) => Food(
        name: json['name'] as String,
        states: (json['states'] as Map<String, dynamic>).map(
          (key, value) =>
              MapEntry(key, Nutrition.fromJson(value as Map<String, dynamic>)),
        ),
        units: (json['units'] as List<dynamic>)
            .map((u) => FoodUnit.fromJson(u as Map<String, dynamic>))
            .toList(),
        // Los datos guardados antes de este paso no tienen estas claves: serán null.
        brand: json['brand'] as String?,
        barcode: json['barcode'] as String?,
      );
}

// Cómo se muestran las unidades más habituales.
const Map<String, String> unitNames = {
  'g': 'Gramos (g)',
  'ml': 'Mililitros (ml)',
  'ud.': 'Unidad (ud.)',
  'cda.': 'Cucharada (cda.)',
  'cdta.': 'Cucharadita (cdta.)',
  'taza': 'Taza',
  'vaso': 'Vaso',
  'ración': 'Ración',
  'rebanada': 'Rebanada',
  'loncha': 'Loncha',
  'trozo': 'Trozo',
};

String unitName(String label) => unitNames[label] ?? label;

// Las medidas caseras que se pueden elegir al crear un alimento.
const List<String> homeMeasures = [
  'ud.', 'cda.', 'cdta.', 'taza', 'vaso', 'ración', 'rebanada', 'loncha', 'trozo',
];