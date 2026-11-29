// Convierte los datos de BEDCA (CSV) al formato que lee la app.
//
// Uso, desde la raiz del proyecto:
//   dart run tool/build_basic_foods.dart

import 'dart:convert';
import 'dart:io';

const String inputPath = 'tool/data/bedca/bedca_foods.csv';
const String outputPath = 'assets/data/basic_foods.json';
const String skippedPath = 'tool/data/bedca/omitidos.txt';
const String checksPath = 'tool/data/bedca/revisiones.txt';

const String attribution =
    'AESAN/BEDCA Base de Datos Española de Composición de Alimentos v1.0 (2010). '
    'Valores por 100 g de porción comestible, tal como los publica la fuente; '
    'cuando vienen en kJ, la app los convierte a kcal (1 kcal = 4,184 kJ) y '
    'redondea las calorías al entero más cercano. '
    'Algunos alimentos cocidos con errores evidentes en la fuente se han '
    'corregido con datos de USDA FoodData Central (dominio público). '
    'Uso personal y no comercial, según las condiciones de uso de AESAN/BEDCA. '
    'Ni la AESAN ni BEDCA se responsabilizan de los datos ni de su uso posterior.';

// Energía con la fórmula que usa BEDCA: proteína e hidratos disponibles
// 17 kJ/g, grasa 37 kJ/g, alcohol 29 kJ/g (la fibra no cuenta). En kcal.
double bedcaKcal(double protein, double carbs, double fat, [double alcohol = 0]) =>
    (17 * protein + 17 * carbs + 37 * fat + 29 * alcohol) / 4.184;

// Filas de BEDCA cuyo "cocido" trae en realidad los valores del alimento SECO
// (casi sin agua). Se sustituyen por los de USDA FoodData Central (dominio
// público), pasados al criterio de BEDCA: hidratos SIN la fibra (USDA la
// incluye) y energía con bedcaKcal. USDA no da aquí los azúcares: sin datos.
const Map<String, ({String source, double protein, double carbs, double fat, double fiber})>
    corrections = {
  // USDA: H 28,2 (con fibra) · fibra 0,4 · P 2,69 · G 0,28 · agua 68,4
  'Arroz, hervido': (
    source: 'USDA FDC 168878 (Rice, white, long-grain, regular, enriched, cooked)',
    protein: 2.69, carbs: 27.8, fat: 0.28, fiber: 0.4,
  ),
  // USDA: H 20,1 (con fibra) · fibra 7,9 · P 9,02 · G 0,38 · agua 69,6
  'Lenteja, hervida': (
    source: 'USDA FDC 172421 (Lentils, mature seeds, cooked, boiled, without salt)',
    protein: 9.02, carbs: 12.2, fat: 0.38, fiber: 7.9,
  ),
  // USDA: H 25,1 (con fibra) · fibra 6,3 · P 9,73 · G 0,35 · agua 63,1
  'Judías blancas, cocidas': (
    source: 'USDA FDC 175203 (Beans, white, mature seeds, cooked, boiled, without salt)',
    protein: 9.73, carbs: 18.8, fat: 0.35, fiber: 6.3,
  ),
};

// Filas cuyos macros son coherentes pero la energía no (no cuadra con ellos):
// se recalcula a partir de sus propios macros.
const Set<String> recomputeEnergy = {
  'Garbanzo, hervido', // 359 kcal con un 59 % de agua: imposible; sus macros dan ~134
};

// Un "cocido" con menos de este % de agua es, casi seguro, un valor en seco.
const double minCookedWater = 40;
final RegExp cookedWord = RegExp(r'hervid|cocid', caseSensitive: false);

void main() {
  final file = File(inputPath);
  if (!file.existsSync()) {
    stdout.writeln('No encuentro $inputPath. Ejecuta el script desde la raiz del proyecto.');
    exit(1);
  }

  var text = file.readAsStringSync();
  if (text.startsWith('\uFEFF')) text = text.substring(1); // quitar la marca BOM

  final rows = parseCsv(text).where((r) => r.length > 1).toList();
  final header = rows.first;
  final column = {for (var i = 0; i < header.length; i++) header[i]: i};

  final unknownUnits = <String, int>{};
  final energyUnits = <String, int>{};

  // El valor de una celda por el nombre de su columna.
  String cell(List<String> row, String name) {
    final i = column[name];
    return (i == null || i >= row.length) ? '' : row[i].trim();
  }

  // Cantidad en gramos de un componente (null si falta o la unidad no se conoce).
  double? grams(List<String> row, String code) {
    final value = double.tryParse(cell(row, code));
    if (value == null) return null;

    final unit = cell(row, '${code}_unit').toLowerCase();
    switch (unit) {
      case 'g':
        return value;
      case 'mg':
        return value / 1000;
      case 'ug':
      case 'µg':
        return value / 1000000;
      default:
        final key = '$code:$unit';
        unknownUnits[key] = (unknownUnits[key] ?? 0) + 1;
        return null;
    }
  }

  // Energia en kcal (convierte desde kJ si hace falta).
  double? kcal(List<String> row) {
    final value = double.tryParse(cell(row, 'ENERC'));
    if (value == null) return null;

    final unit = cell(row, 'ENERC_unit').toLowerCase();
    energyUnits[unit] = (energyUnits[unit] ?? 0) + 1;
    switch (unit) {
      case 'kcal':
        return value;
      case 'kj':
        return value / 4.184;
      default:
        return null;
    }
  }

  final foods = <Map<String, dynamic>>[];
  final skipped = <String>[];
  final incoherentSugars = <String>[];
  // Para el informe de revisiones.
  final corrected = <String>[];
  final excluded = <String>[];
  final toReview = <String>[];

  for (final row in rows.skip(1)) {
    final name = cell(row, 'f_ori_name');
    if (name.isEmpty) continue;

    // 1) Filas con un error evidente y una corrección conocida.
    final fix = corrections[name];
    if (fix != null) {
      final kcalValue = bedcaKcal(fix.protein, fix.carbs, fix.fat);
      corrected.add(
        '$name: ${kcal(row)?.round()} kcal en BEDCA (valores en seco, agua '
        '${cell(row, 'WATER')} %) -> ${kcalValue.round()} kcal. Fuente: ${fix.source}',
      );
      foods.add({
        'name': name,
        'states': {
          'Natural': {
            'calories': kcalValue.round(),
            'protein': fix.protein,
            'carbs': fix.carbs,
            'fat': fix.fat,
            'fiber': fix.fiber,
          },
        },
        'units': [
          {'label': 'g', 'gramsPerUnit': 1, 'defaultAmount': 100},
        ],
      });
      continue;
    }

    var energy = kcal(row);
    final protein = grams(row, 'PROT');
    final carbs = grams(row, 'CHO');
    final fat = grams(row, 'FAT');
    // La fibra es opcional: si BEDCA no la da, la app la cuenta como 0.
    final fiber = grams(row, 'FIBT');

    // 2) Un "cocido" casi sin agua sin corrección conocida: mejor no ofrecerlo
    //    que ofrecer un valor que triplica las calorías reales.
    final water = double.tryParse(cell(row, 'WATER'));
    if (cookedWord.hasMatch(name) && water != null && water < minCookedWater) {
      excluded.add('$name (agua $water %: parecen valores en seco)');
      continue;
    }

    // Si falta algun dato, no lo inventamos: omitimos el alimento.
    if (energy == null || protein == null || carbs == null || fat == null) {
      final missing = [
        if (energy == null) 'energia',
        if (protein == null) 'proteinas',
        if (carbs == null) 'hidratos',
        if (fat == null) 'grasas',
      ];
      skipped.add('$name  (falta: ${missing.join(', ')})');
      continue;
    }

    // 3) ¿Cuadra la energía con los macros? Si no, se recalcula (solo los
    //    casos revisados) o se apunta en el informe para revisarlo a mano.
    final alcohol = grams(row, 'ALC') ?? 0;
    final fromMacros = bedcaKcal(protein, carbs, fat, alcohol);
    final diff = (energy - fromMacros).abs();
    if (recomputeEnergy.contains(name)) {
      corrected.add(
        '$name: ${energy.round()} kcal en BEDCA -> ${fromMacros.round()} kcal '
        '(recalculadas con sus propios macros)',
      );
      energy = fromMacros;
    } else if (diff > 20 && diff / energy > 0.15) {
      toReview.add(
        '$name: ${energy.round()} kcal, pero sus macros dan ${fromMacros.round()} kcal',
      );
    }

    // Los azúcares también: si no vienen, se quedan "sin datos" (no 0).
    // Si superan a los hidratos, el dato es incoherente y no se usa.
    var sugars = grams(row, 'SUGAR');
    if (sugars != null && sugars > carbs + 0.5) {
      incoherentSugars.add('$name  (hidratos $carbs g, azúcares $sugars g)');
      sugars = null;
    }

    foods.add({
      'name': name,
      'states': {
        'Natural': {
          'calories': energy.round(),
          'protein': protein,
          'carbs': carbs,
          'fat': fat,
          'fiber': ?fiber,
          'sugars': ?sugars,
        },
      },
      'units': [
        {'label': 'g', 'gramsPerUnit': 1, 'defaultAmount': 100},
      ],
    });
  }

  final json = {
    'source': 'AESAN/BEDCA',
    'attribution': attribution,
    'foods': foods,
  };
  File(outputPath)
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));
  File(skippedPath).writeAsStringSync(skipped.join('\n'));
  File(checksPath).writeAsStringSync([
    'CORREGIDOS (${corrected.length})',
    ...corrected.map((l) => '  $l'),
    '',
    'EXCLUIDOS: cocidos con valores en seco y sin corrección (${excluded.length})',
    ...excluded.map((l) => '  $l'),
    '',
    'PARA REVISAR: la energía no cuadra con los macros (${toReview.length}).',
    'Se dejan como los publica BEDCA; si alguno es claramente erróneo,',
    'añádelo a "corrections" o a "recomputeEnergy" en este script.',
    ...toReview.map((l) => '  $l'),
  ].join('\n'));

  stdout.writeln('Filas leidas: ${rows.length - 1}');
  stdout.writeln('Alimentos incluidos: ${foods.length}');
  stdout.writeln('Omitidos por datos incompletos: ${skipped.length} (lista en $skippedPath)');
  stdout.writeln(
    'Con azucares: ${foods.where((f) => (f['states']['Natural'] as Map).containsKey('sugars')).length}',
  );
  stdout.writeln('Azucares descartados por incoherentes: ${incoherentSugars.length}');
  incoherentSugars.forEach(stdout.writeln);
  stdout.writeln(
    'Corregidos: ${corrected.length} · excluidos: ${excluded.length} · '
    'para revisar: ${toReview.length} (detalle en $checksPath)',
  );
  stdout.writeln('Unidades de energia encontradas: $energyUnits');
  stdout.writeln('Unidades no reconocidas: $unknownUnits');
  stdout.writeln('Archivo generado: $outputPath');
}

// Lector de CSV: entiende campos entre comillas, comillas dobles y saltos de linea.
List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < text.length; i++) {
    final c = text[i];

    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"'); // comilla doble = una comilla dentro del texto
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      inQuotes = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n') {
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
    } else if (c != '\r') {
      field.write(c);
    }
  }

  // La ultima fila, si el archivo no termina en salto de linea.
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}