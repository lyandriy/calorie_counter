import 'food.dart';

// Algo que hay en casa.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    this.quantity,
    this.expiry,
    this.food,
  });

  final String id;
  final String name;
  final String? quantity; // texto libre: "2 bricks", "500 g", "media bolsa"
  final DateTime? expiry; // fecha de caducidad (solo el día), opcional
  final Food? food; // el alimento del que viene, si se eligió de una lista

  // Días que faltan para que caduque (negativo = ya caducado).
  int? daysLeft(DateTime today) => expiry?.difference(today).inDays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'expiry': expiry?.toIso8601String(),
        'food': food?.toJson(),
      };

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    final expiry = json['expiry'] as String?;
    final food = json['food'] as Map<String, dynamic>?;
    return PantryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: json['quantity'] as String?,
      expiry: expiry == null ? null : DateTime.parse(expiry),
      food: food == null ? null : Food.fromJson(food),
    );
  }
}
