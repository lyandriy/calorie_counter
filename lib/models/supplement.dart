// Un suplemento que tomas habitualmente.
class Supplement {
  const Supplement({required this.id, required this.name, this.dose});

  final String id; // no cambia aunque cambie el nombre
  final String name; // "Vitamina D"
  final String? dose; // texto libre: "1 cápsula", "2000 UI", "5 g"

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'dose': dose};

  factory Supplement.fromJson(Map<String, dynamic> json) => Supplement(
        id: json['id'] as String,
        name: json['name'] as String,
        dose: json['dose'] as String?,
      );
}
