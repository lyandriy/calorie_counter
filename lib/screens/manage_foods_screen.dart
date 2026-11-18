import 'package:flutter/material.dart';

import '../models/food.dart';
import '../stores/foods_store.dart';
import 'food_edit_screen.dart';

class ManageFoodsScreen extends StatelessWidget {
  const ManageFoodsScreen({super.key});

  void _open(BuildContext context, {Food? food}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FoodEditScreen(food: food)),
    );
  }

  void _delete(BuildContext context, Food food) {
    foodsStore.remove(food);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${food.name} eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => foodsStore.saveIfNew(food),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis alimentos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('Crear alimento'),
      ),
      body: ListenableBuilder(
        listenable: foodsStore,
        builder: (context, _) {
          final foods = foodsStore.foods;

          if (foods.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aquí aparecerán los alimentos que crees o que añadas '
                  'desde Open Food Facts.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Toca un alimento para corregirlo. Corregir o borrar no '
                  'cambia lo que ya has registrado en tu diario.',
                  style: textTheme.bodySmall,
                ),
              ),
              for (final food in foods)
                ListTile(
                  title: Text(food.name),
                  subtitle: Text(food.summary),
                  onTap: () => _open(context, food: food),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, food),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}