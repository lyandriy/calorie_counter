// Resumen de lo que se ha comido en un día.
class DayTotals {
  const DayTotals({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.entryCount,
  });

  final DateTime date;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final int entryCount; // cuántos alimentos se registraron ese día

  bool get hasEntries => entryCount > 0;
}