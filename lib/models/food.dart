// Valores nutricionales por cada 100 g: calorías, proteínas, hidratos, grasas.
class Nutrition {
  const Nutrition(this.calories, this.protein, this.carbs, this.fat);

  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
      };

  factory Nutrition.fromJson(Map<String, dynamic> json) => Nutrition(
        json['calories'] as int,
        (json['protein'] as num).toDouble(),
        (json['carbs'] as num).toDouble(),
        (json['fat'] as num).toDouble(),
      );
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

  // "Danone · 52 kcal · 100 g", para mostrar en las listas.
  String get summary {
    final brandText = brand == null ? '' : '$brand · ';
    return '$brandText${defaultNutrition.calories} kcal · 100 g';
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