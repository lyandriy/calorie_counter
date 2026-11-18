import 'diary_entry.dart';

// Cuántas veces se ha comido un alimento y cuántas calorías ha aportado.
class FoodStat {
  const FoodStat({
    required this.name,
    required this.times,
    required this.calories,
  });

  final String name;
  final int times;
  final int calories;

  // Agrupa las entradas por alimento y devuelve los `limit` más frecuentes.
  static List<FoodStat> top(List<DiaryEntry> entries, {int limit = 5}) {
    final times = <String, int>{};
    final calories = <String, int>{};

    for (final e in entries) {
      final name = e.food.name;
      times[name] = (times[name] ?? 0) + 1;
      calories[name] = (calories[name] ?? 0) + e.calories;
    }

    final stats = [
      for (final name in times.keys)
        FoodStat(name: name, times: times[name]!, calories: calories[name]!),
    ];

    // De más a menos veces; si empatan, el que más calorías aporta primero.
    stats.sort((a, b) {
      final byTimes = b.times.compareTo(a.times);
      return byTimes != 0 ? byTimes : b.calories.compareTo(a.calories);
    });

    return stats.take(limit).toList();
  }
}