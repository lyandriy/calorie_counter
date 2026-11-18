import 'day_totals.dart';

// Los números resumen de una semana.
class WeekSummary {
  const WeekSummary({
    required this.loggedDays,
    required this.totalCalories,
    required this.avgCalories,
  });

  final int loggedDays; // días con al menos un alimento
  final int totalCalories;
  final int avgCalories; // media de los días registrados

  factory WeekSummary.fromDays(List<DayTotals> days) {
    // Los días vacíos no cuentan para la media.
    final logged = days.where((d) => d.hasEntries).toList();
    final count = logged.length;
    final calories = logged.fold(0, (sum, d) => sum + d.calories);

    return WeekSummary(
      loggedDays: count,
      totalCalories: calories,
      avgCalories: count == 0 ? 0 : (calories / count).round(),
    );
  }
}