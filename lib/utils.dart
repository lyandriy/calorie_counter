// Una fecha sin la hora: 11 nov 2026 a las 00:00.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

// Suma (o resta) días a una fecha.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

// 1450 -> "1.450", -2300 -> "-2.300": con punto de miles, como en España.
String formatThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

// Muestra 150 en vez de 150.0, pero deja 1.5 como 1.5.
String formatAmount(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toString();

// El lunes de la semana a la que pertenece una fecha.
DateTime startOfWeek(DateTime d) {
  final day = dateOnly(d);
  return addDays(day, -(day.weekday - 1));
}

// Un código sin ceros a la izquierda (un UPC-A y su EAN-13 solo difieren en eso).
String barcodeKey(String code) => code.replaceFirst(RegExp(r'^0+'), '');

// ¿Es un EAN-8, UPC-A, EAN-13 o GTIN-14 con el dígito de control correcto?
bool isValidBarcode(String code) {
  if (!RegExp(r'^\d+$').hasMatch(code)) return false;
  if (![8, 12, 13, 14].contains(code.length)) return false;

  final digits = code.split('').map((c) => int.parse(c)).toList();
  final check = digits.removeLast(); // el último dígito es el de control

  // De derecha a izquierda, los pesos alternan 3, 1, 3, 1...
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final fromRight = digits.length - 1 - i;
    sum += digits[i] * (fromRight.isEven ? 3 : 1);
  }
  return (10 - sum % 10) % 10 == check;
}

// Un UPC-E (8 cifras, la versión corta de los códigos americanos) convertido
// a su UPC-A de 12 cifras. null si no es un UPC-E con el formato correcto.
String? upcEToUpcA(String code) {
  if (!RegExp(r'^[01]\d{7}$').hasMatch(code)) return null;
  final ns = code[0];
  final d = code.substring(1, 7); // las 6 cifras centrales
  final check = code[7];
  final last = int.parse(d[5]);

  final String body;
  if (last <= 2) {
    body = '${d[0]}${d[1]}${d[5]}0000${d[2]}${d[3]}${d[4]}';
  } else if (last == 3) {
    body = '${d[0]}${d[1]}${d[2]}00000${d[3]}${d[4]}';
  } else if (last == 4) {
    body = '${d[0]}${d[1]}${d[2]}${d[3]}00000${d[4]}';
  } else {
    body = '${d[0]}${d[1]}${d[2]}${d[3]}${d[4]}0000${d[5]}';
  }
  return '$ns$body$check';
}

const Map<String, String> _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n', 'ç': 'c',
};
final RegExp _accentPattern = RegExp('[${_accents.keys.join()}]');

// Minúsculas y sin acentos: "Plátano" -> "platano". Para buscar sin fijarse en ellos.
String normalizeText(String text) => text
    .toLowerCase()
    .replaceAllMapped(_accentPattern, (m) => _accents[m[0]]!);

// 72.4 -> "72,4"; 72.0 -> "72". Para mostrar los números con coma, como en España.
String formatDecimal(double value) =>
    formatAmount(double.parse(value.toStringAsFixed(2))).replaceAll('.', ',');
