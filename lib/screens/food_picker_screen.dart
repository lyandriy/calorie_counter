import 'package:flutter/material.dart';

import '../models/food.dart';
import '../stores/basic_foods.dart';
import '../stores/foods_store.dart';
import '../stores/recipes_store.dart';
import '../utils.dart';

// Elegir un alimento (de tu lista o de los básicos) y devolverlo.
class FoodPickerScreen extends StatefulWidget {
  const FoodPickerScreen({super.key, this.showRecipes = false});

  // Las recetas solo se ofrecen donde tiene sentido (no como ingrediente).
  final bool showRecipes;

  @override
  State<FoodPickerScreen> createState() => _FoodPickerScreenState();
}

class _FoodPickerScreenState extends State<FoodPickerScreen> {
  static const int _maxBasic = 50;

  String query = '';

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _note(String text) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }

  Widget _tile(Food food) {
    return ListTile(
      title: Text(food.name),
      subtitle: Text(food.summary),
      onTap: () => Navigator.pop(context, food), // devolvemos el alimento
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = normalizeText(query.trim());
    bool matches(Food f) =>
        normalizeText(f.name).contains(q) ||
        normalizeText(f.brand ?? '').contains(q);

    final mine = foodsStore.foods.where(matches).toList();
    final recipes = widget.showRecipes
        ? [for (final r in recipesStore.recipes) r.toFood()]
            .where(matches)
            .toList()
        : <Food>[];
    final basicMatches =
        q.isEmpty ? <Food>[] : basicFoods.foods.where(matches).toList();
    final basic = basicMatches.take(_maxBasic).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.showRecipes ? 'Elegir alimento' : 'Elegir ingrediente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchBar(
              hintText: 'Buscar alimento',
              leading: const Icon(Icons.search),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (recipes.isNotEmpty) ...[
                  _sectionTitle('Mis recetas'),
                  for (final food in recipes) _tile(food),
                ],
                if (mine.isNotEmpty) ...[
                  _sectionTitle('Mis alimentos'),
                  for (final food in mine) _tile(food),
                ],
                if (q.isEmpty)
                  _note(
                    'Escribe para buscar entre ${basicFoods.foods.length} '
                    'alimentos básicos (${basicFoods.sourceName}).',
                  )
                else if (basic.isNotEmpty) ...[
                  _sectionTitle('Alimentos básicos'),
                  for (final food in basic) _tile(food),
                  if (basicMatches.length > _maxBasic)
                    _note(
                      'Mostrando $_maxBasic de ${basicMatches.length}. '
                      'Escribe más para afinar.',
                    ),
                ],
                if (q.isNotEmpty && mine.isEmpty && basic.isEmpty && recipes.isEmpty)
                  _note('Ningún alimento coincide.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}