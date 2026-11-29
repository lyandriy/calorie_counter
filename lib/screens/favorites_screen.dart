import 'package:flutter/material.dart';

import '../models/food.dart';
import '../stores/favorites_store.dart';
import '../stores/recipes_store.dart';
import '../utils.dart';
import '../widgets/favorite_button.dart';

// Tus favoritos: elegir uno lo devuelve a quien abrió la pantalla.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, this.showRecipes = true});

  // Al elegir un ingrediente no se ofrecen recetas (una receta no va dentro de otra).
  final bool showRecipes;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String query = '';

  // Los favoritos que se pueden elegir aquí.
  static List<Food> available({required bool showRecipes}) {
    final recipeKeys = {for (final r in recipesStore.recipes) r.toFood().key};
    return favoritesStore.favorites
        .where((f) => showRecipes || !recipeKeys.contains(f.key))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis favoritos')),
      body: ListenableBuilder(
        listenable: Listenable.merge([favoritesStore, recipesStore]),
        builder: (context, _) {
          final all = available(showRecipes: widget.showRecipes);
          final q = normalizeText(query.trim());
          final foods = all.where((f) => f.matchesSearch(q)).toList();

          if (all.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Todavía no tienes favoritos.\n\nAl buscar un alimento, '
                  'toca la estrella ☆ para guardarlo aquí.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              // Con pocos favoritos no hace falta buscar.
              if (all.length > 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: SearchBar(
                    hintText: 'Buscar en favoritos',
                    leading: const Icon(Icons.search),
                    onChanged: (value) => setState(() => query = value),
                  ),
                ),
              Expanded(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text(
                        'Toca uno para añadirlo. La estrella lo quita de favoritos.',
                        style: textTheme.bodySmall,
                      ),
                    ),
                    for (final food in foods)
                      ListTile(
                        title: Text(food.name),
                        subtitle: Text(food.summary),
                        trailing: FavoriteButton(food: food),
                        onTap: () => Navigator.pop(context, food),
                      ),
                    if (foods.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Ningún favorito coincide.'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// El número de favoritos que se pueden elegir (para el subtítulo de la fila).
int availableFavoritesCount({required bool showRecipes}) =>
    _FavoritesScreenState.available(showRecipes: showRecipes).length;
