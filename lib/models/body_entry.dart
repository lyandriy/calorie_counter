import '../utils.dart';

// Las medidas corporales que se pueden apuntar.
// Todas las pantallas recorren esta lista: para añadir una nueva (por ejemplo,
// el cuello), basta con una línea aquí.
enum BodyMetric {
  weight('Peso', 'kg', 20, 400),
  bodyFat('% de grasa', '%', 2, 70),
  muscleMass('Masa muscular', 'kg', 5, 200),
  waist('Cintura', 'cm', 30, 250),
  hip('Cadera', 'cm', 30, 250),
  chest('Pecho', 'cm', 30, 250),
  arm('Brazo', 'cm', 10, 100),
  thigh('Muslo', 'cm', 20, 150);

  const BodyMetric(this.label, this.unit, this.min, this.max);

  final String label;
  final String unit;
  final double min; // fuera de este rango, casi seguro es un error al teclear
  final double max;
}

// Las medidas de un día. Solo contiene las que se apuntaron.
class BodyEntry {
  const BodyEntry({required this.date, required this.values});

  final DateTime date; // solo el día, sin hora
  final Map<BodyMetric, double> values;

  double? operator [](BodyMetric metric) => values[metric];

  // "Peso 72,4 kg · Cintura 82 cm"
  String get summary => values.entries
      .map((e) => '${e.key.label} ${formatDecimal(e.value)} ${e.key.unit}')
      .join(' · ');

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'values': {for (final e in values.entries) e.key.name: e.value},
      };

  factory BodyEntry.fromJson(Map<String, dynamic> json) {
    final raw = json['values'] as Map<String, dynamic>;
    return BodyEntry(
      date: DateTime.parse(json['date'] as String),
      values: {
        for (final m in BodyMetric.values)
          if (raw[m.name] is num) m: (raw[m.name] as num).toDouble(),
      },
    );
  }
}