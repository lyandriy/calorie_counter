// Un vaso (o botella) de agua apuntado en un día.
class WaterEntry {
  const WaterEntry({required this.date, required this.ml});

  final DateTime date; // solo el día, sin hora
  final int ml;

  Map<String, dynamic> toJson() => {'date': date.toIso8601String(), 'ml': ml};

  factory WaterEntry.fromJson(Map<String, dynamic> json) => WaterEntry(
        date: DateTime.parse(json['date'] as String),
        ml: json['ml'] as int,
      );
}