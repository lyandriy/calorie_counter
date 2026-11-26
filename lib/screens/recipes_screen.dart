import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../stores/recipes_store.dart';
import '../widgets/menu_button.dart';
import 'recipe_edit_screen.dart';

class RecipesScreen extends StatelessWidget {
  const RecipesScreen({super.key});

  void _open(BuildContext context, {Recipe? recipe}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => RecipeEditScreen(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: menuButton(context), title: const Text('Mis recetas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva receta'),
      ),
      body: ListenableBuilder(
        listenable: recipesStore,
        builder: (context, _) {
          final recipes = recipesStore.recipes;

          if (recipes.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aquí aparecerán tus recetas.\n'
                  'Crea la primera con el botón de abajo.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final r in recipes)
                ListTile(
                  title: Text(r.name),
                  subtitle: Text(
                    '${r.servings} ${r.servings == 1 ? 'ración' : 'raciones'} · '
                    '${(r.totalCalories / r.servings).round()} kcal por ración',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, recipe: r),
                ),
            ],
          );
        },
      ),
    );
  }
}