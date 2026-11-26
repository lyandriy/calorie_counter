// Junta en un solo alimento las filas de BEDCA que solo se diferencian en el
// estado (crudo, hervido, frito...). No cambia ningún valor.
//
// Uso, desde la raiz del proyecto (despues de build_basic_foods.dart):
//   dart run tool/group_states.dart
//
// Si vuelves a ejecutar build_basic_foods.dart, borra antes la copia
// tool/data/bedca/basic_foods.sin_agrupar.json para que se regenere.

import 'dart:convert';
import 'dart:io';

const String path = 'assets/data/basic_foods.json';
const String backupPath = 'tool/data/bedca/basic_foods.sin_agrupar.json';
const String reportPath = 'tool/data/bedca/agrupados.txt';

// Palabras que indican cómo está preparado el alimento (ya sin acentos).
final RegExp stateWord = RegExp(
  r'^(crud[oa]s?|cocid[oa]s?|hervid[oa]s?|frit[oa]s?|asad[oa]s?|'
  r'guisad[oa]s?|escalfad[oa]s?|saltead[oa]s?|pasad[oa] por agua|'
  r'a la plancha|plancha|a la parrilla|al horno|al vapor)$', // NUEVO: más estados
);

// Palabras que no cuentan para saber si dos nombres son el mismo alimento:
// "Garbanzo, seco, crudo" y "Garbanzo, hervido" son el mismo garbanzo.
final RegExp ignorable = RegExp(r'^(sec[oa]s?|duro)$'); // NUEVO

// Alimentos cuya fila sin palabra de estado es, en realidad, el crudo ("Arroz").
// Comprueba sus calorías antes de añadir ninguno a esta lista.
const Set<String> unlabeledIsRaw = {'arroz'}; // NUEVO

// Minúsculas y sin acentos, para comparar nombres.
String plain(String text) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  var result = text.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    result = result.replaceAll(from[i], to[i]);
  }
  return result;
}

// Un alimento al que se le ha encontrado una palabra de estado.
class Item {
  Item(this.food, this.key, this.base, this.state);

  final Map<String, dynamic> food;
  final String key; // el nombre sin el estado, para agrupar
  final String base; // el nombre sin el estado, tal como se mostrará
  final String state; // "crudo", "a la plancha"...
}

void main() {
  // NUEVO: siempre partimos del archivo SIN agrupar, así se puede repetir.
  final backup = File(backupPath);
  if (!backup.existsSync()) {
    backup.writeAsStringSync(File(path).readAsStringSync());
  }
  final data = jsonDecode(backup.readAsStringSync()) as Map<String, dynamic>;
  final foods = (data['foods'] as List<dynamic>).cast<Map<String, dynamic>>();

  // 1) Buscar la palabra de estado en cada nombre.
  final itemOf = Map<Map<String, dynamic>, Item>.identity();
  final candidates = <String, List<Item>>{};

  for (final food in foods) {
    final tokens =
        (food['name'] as String).split(',').map((t) => t.trim()).toList();
    final stateAt = [
      for (var i = 0; i < tokens.length; i++)
        if (stateWord.hasMatch(plain(tokens[i]))) i,
    ];
    if (tokens.length < 2 || stateAt.length != 1) continue; // sin estado, o dudoso

    final state = tokens[stateAt.first];
    final baseTokens = [
      for (var i = 0; i < tokens.length; i++)
        if (i != stateAt.first && !ignorable.hasMatch(plain(tokens[i]))) tokens[i],
    ];
    if (baseTokens.isEmpty) continue;

    final base = baseTokens.join(', ');
    final item = Item(food, plain(base), base, state);
    itemOf[food] = item;
    candidates.putIfAbsent(item.key, () => []).add(item);
  }

  // NUEVO: la fila sin estado de ciertos alimentos ("Arroz") es el crudo.
  for (final key in unlabeledIsRaw) {
    final items = candidates[key];
    if (items == null) continue;
    for (final food in foods) {
      final name = food['name'] as String;
      if (plain(name) == key && !itemOf.containsKey(food)) {
        final item = Item(food, key, name, 'crudo');
        itemOf[food] = item;
        items.add(item);
      }
    }
  }

  // 2) Solo se juntan grupos de 2 o más, sin estados repetidos.
  final mergeable = <String, List<Item>>{};
  candidates.forEach((key, items) {
    final states = items.map((i) => plain(i.state)).toSet();
    if (items.length >= 2 && states.length == items.length) {
      mergeable[key] = items;
    }
  });

  // 3) Escribir el resultado, respetando el orden original.
  final output = <Map<String, dynamic>>[];
  final report = StringBuffer();
  final written = <String>{};

  for (final food in foods) {
    final item = itemOf[food];
    final group = item == null ? null : mergeable[item.key];
    if (item == null || group == null) {
      output.add(food); // se queda como estaba
      continue;
    }
    if (!written.add(item.key)) continue; // este grupo ya está escrito

    // Orden de los estados: primero el crudo, luego hervido/cocido, luego el resto.
    int rank(Item i) {
      final s = plain(i.state);
      if (s.startsWith('crud')) return 0;
      if (s.startsWith('hervid') || s.startsWith('cocid')) return 1;
      return 2;
    }

    final ordered = [
      for (final r in [0, 1, 2]) ...group.where((i) => rank(i) == r),
    ];
    final states = <String, dynamic>{};
    for (final i in ordered) {
      final label = i.state[0].toUpperCase() + i.state.substring(1);
      states[label] = (i.food['states'] as Map<String, dynamic>)['Natural'];
    }
    output.add({
      'name': group.first.base,
      'states': states,
      'units': group.first.food['units'],
    });

    report.writeln('${group.first.base}  ->  ${states.keys.join(' / ')}');
    for (final i in group) {
      report.writeln('     - ${i.food['name']}');
    }
  }

  data['foods'] = output;
  File(path).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
  File(reportPath).writeAsStringSync(report.toString());

  stdout.writeln('Alimentos antes: ${foods.length}');
  stdout.writeln('Alimentos ahora: ${output.length}');
  stdout.writeln('Grupos unidos: ${mergeable.length}');
  stdout.writeln('Informe: $reportPath');
}