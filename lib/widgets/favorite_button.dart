import 'package:flutter/material.dart';

import '../models/food.dart';
import '../stores/favorites_store.dart';

// La estrella para marcar o desmarcar un alimento como favorito.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.food});

  final Food food;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: favoritesStore,
      builder: (context, _) {
        final favorite = favoritesStore.isFavorite(food);
        return IconButton(
          tooltip: favorite ? 'Quitar de favoritos' : 'Añadir a favoritos',
          icon: Icon(
            favorite ? Icons.star : Icons.star_border,
            color: favorite ? const Color(0xFFF2A93B) : null,
          ),
          onPressed: () => favoritesStore.toggle(food),
        );
      },
    );
  }
}
