import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../models/food.dart';
import '../models/meal.dart';
import '../services/open_food_facts.dart';
import '../stores/basic_foods.dart';
import '../stores/diary.dart';
import '../stores/foods_store.dart';
import '../utils.dart';
import '../widgets/barcode_dialog.dart';
import '../widgets/quantity_sheet.dart';
import '../models/recipe.dart';
import '../stores/favorites_store.dart';
import '../stores/recipes_store.dart';
import '../widgets/favorite_button.dart';
import 'favorites_screen.dart';
import 'food_edit_screen.dart';
import 'scanner_screen.dart';
import 'recipe_edit_screen.dart';

class AddFoodScreen extends StatefulWidget {
  const AddFoodScreen({super.key, required this.meal});

  final Meal meal;

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  // Cuántos alimentos básicos se muestran como máximo.
  static const int _maxBasic = 50;

  String query = '';

  // Estado de la búsqueda en Open Food Facts.
  List<OffResult>? online; // null = todavía no se ha buscado nada
  String onlineQuery = '';
  bool searching = false;
  String? searchError;
  String? loadingCode; // el resultado de internet que se está abriendo

  Future<void> _searchOnline() async {
    final text = query.trim();
    if (searching || text.length < 3) return;

    setState(() {
      searching = true;
      searchError = null;
    });

    try {
      final results = await OpenFoodFacts.search(text);
      if (!mounted) return;
      setState(() {
        online = results;
        onlineQuery = text;
      });
    } on OffException catch (e) {
      if (!mounted) return;
      setState(() => searchError = e.message);
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  // Tu versión guardada de un producto con ese código, si la tienes.
  Food? _savedByBarcode(String code) {
    final key = barcodeKey(code);
    for (final f in foodsStore.foods) {
      if (f.barcode != null && barcodeKey(f.barcode!) == key) return f;
    }
    return null;
  }

  // Elegir un resultado de internet: se piden sus nutrientes y a la cantidad.
  Future<void> _pickOnline(OffResult result) async {
    if (loadingCode != null) return;

    // ¿Ya lo tienes guardado? Entonces no gastamos ninguna petición.
    final saved = _savedByBarcode(result.code);
    if (saved != null) {
      await _pick(saved);
      return;
    }

    setState(() {
      loadingCode = result.code;
      searchError = null;
    });

    Food? food;
    try {
      food = await OpenFoodFacts.product(result.code);
    } on OffException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => loadingCode = null);
    }

    if (food != null && mounted) await _pick(food);
  }

  // Buscar por código de barras: primero en tu lista, luego en internet.
  Future<void> _searchByBarcode() async {
    // Con cámara, el escáner (que también deja escribir el número);
    // sin ella (Windows, Linux), directamente el número.
    final code = canScanBarcodes
        ? await Navigator.push<String>(
            context,
            MaterialPageRoute(builder: (context) => const ScannerScreen()),
          )
        : await showDialog<String>(
            context: context,
            builder: (context) => const BarcodeDialog(),
          );
    if (code == null || !mounted) return;

    // 1) ¿Ya lo tienes guardado? Entonces no gastamos ninguna petición.
    final saved = _savedByBarcode(code);
    if (saved != null) {
      await _pick(saved);
      return;
    }

    // 2) Si no, se lo preguntamos a Open Food Facts.
    setState(() {
      searching = true;
      searchError = null;
    });

    Food? food;
    try {
      food = await OpenFoodFacts.byBarcode(code);
    } on OffException catch (e) {
      if (mounted) setState(() => searchError = e.message);
    } finally {
      if (mounted) setState(() => searching = false);
    }

    if (food != null && mounted) await _pick(food);
  }

  // Crear un alimento propio y, al guardarlo, añadirlo directamente.
  Future<void> _createFood() async {
    final created = await Navigator.push<Food>(
      context,
      MaterialPageRoute(
        builder: (context) => FoodEditScreen(initialName: query.trim()),
      ),
    );
    if (created != null && mounted) await _pick(created);
  }

  // Elegir uno de tus favoritos y pasar a la cantidad.
  Future<void> _openFavorites() async {
    final food = await Navigator.push<Food>(
      context,
      MaterialPageRoute(builder: (context) => const FavoritesScreen()),
    );
    if (food != null && mounted) await _pick(food);
  }

  // Crear una receta y, al guardarla, añadirla directamente a esta comida.
  Future<void> _createRecipe() async {
    final created = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(
        builder: (context) => RecipeEditScreen(initialName: query.trim()),
      ),
    );
    if (created != null && mounted) await _pick(created.toFood());
  }

  // Elegir un alimento (de cualquier lista): panel de cantidad.
  Future<void> _pick(Food picked) async {
    // Si ya tienes una versión guardada (por ejemplo, corregida por ti), manda esa.
    final food = foodsStore.byKey(picked.key) ?? picked;
    // Si buscaste un estado ("lenteja cocida"), sale ya elegido.
    final searchedState = food.stateFor(normalizeText(query.trim()));

    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) =>
          QuantitySheet(food: food, preferredState: searchedState),
    );

    if (selection != null && mounted) {
      diary.add(
        DiaryEntry(
          food: food,
          state: selection.state,
          unit: selection.unit,
          amount: selection.amount,
          mealId: widget.meal.id,
          date: diary.selectedDate,
        ),
      );

      // Los productos de internet (tienen código de barras) se guardan.
      final newlySaved = food.barcode != null && foodsStore.saveIfNew(food);
      final extra = newlySaved ? ' · guardado en Mis alimentos' : '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${food.name}: ${formatAmount(selection.amount)} '
            '${selection.unit.label} en ${widget.meal.name}$extra',
          ),
        ),
      );
    }
  }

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

  Widget _foodTile(Food food) {
    return ListTile(
      title: Text(food.name),
      subtitle: Text(food.summary),
      trailing: FavoriteButton(food: food),
      onTap: () => _pick(food),
    );
  }

  Widget _onlineTile(OffResult result) {
    final saved = _savedByBarcode(result.code);
    final loading = loadingCode == result.code;

    return ListTile(
      // El marcador indica que ya lo tienes guardado.
      leading: saved != null
          ? const Tooltip(
              message: 'Guardado en Mis alimentos',
              child: Icon(Icons.bookmark),
            )
          : null,
      title: Text(saved?.name ?? result.name),
      subtitle: Text(saved?.summary ?? result.summary),
      trailing: loading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : saved != null
              ? FavoriteButton(food: saved)
              : null,
      enabled: loadingCode == null || loading,
      onTap: () => _pickOnline(result),
    );
  }

  List<Widget> _onlineSection(List<OffResult> results) {
    final textTheme = Theme.of(context).textTheme;

    return [
      const Divider(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          'Open Food Facts · «$onlineQuery»',
          style: textTheme.titleSmall,
        ),
      ),
      if (results.isEmpty)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No se han encontrado productos con calorías.'),
        )
      else
        for (final result in results) _onlineTile(result),
      _note(
        'Datos de Open Food Facts (licencia ODbL), aportados por '
        'voluntarios: pueden contener errores.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final results = online; // copia local para poder comprobar null
    final errorText = searchError;
    final canSearchOnline = query.trim().length >= 3;

    // Lo escrito, sin mayúsculas ni acentos, para comparar.
    final q = normalizeText(query.trim());
    bool matches(Food f) => f.matchesSearch(q);

    return Scaffold(
      appBar: AppBar(title: Text('Añadir a ${widget.meal.name}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchBar(
              hintText: 'Buscar alimento',
              leading: const Icon(Icons.search),
              onChanged: (value) => setState(() => query = value),
              onSubmitted: (_) => _searchOnline(),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable:
                  Listenable.merge([foodsStore, recipesStore, favoritesStore]),
              builder: (context, _) {
                final mine = foodsStore.foods.where(matches).toList();
                // La lista básica solo se muestra al escribir, y recortada.
                // Las recetas, convertidas en alimentos para poder listarlas.
                final recipes = [
                  for (final r in recipesStore.recipes) r.toFood(),
                ].where(matches).toList();
                final basicMatches =
                    q.isEmpty ? <Food>[] : basicFoods.foods.where(matches).toList();
                final basic = basicMatches.take(_maxBasic).toList();
                final favoritesCount = availableFavoritesCount(showRecipes: true);

                return ListView(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.star_outline),
                      title: const Text('Mis favoritos'),
                      subtitle: Text(
                        favoritesCount == 0
                            ? 'Marca alimentos con ☆ para tenerlos a mano'
                            : '$favoritesCount '
                                '${favoritesCount == 1 ? 'alimento' : 'alimentos'}',
                      ),
                      onTap: _openFavorites,
                    ),
                    ListTile(
                      leading: Icon(
                        canScanBarcodes
                            ? Icons.qr_code_scanner
                            : Icons.pin_outlined,
                      ),
                      title: Text(
                        canScanBarcodes
                            ? 'Escanear código de barras'
                            : 'Buscar por código de barras',
                      ),
                      subtitle: Text(
                        canScanBarcodes
                            ? 'Con la cámara, o escribiendo los números'
                            : 'Escribe los números del envase',
                      ),
                      enabled: !searching,
                      onTap: _searchByBarcode,
                    ),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline),
                      title: Text(
                        query.trim().isEmpty
                            ? 'Crear alimento propio'
                            : 'Crear «${query.trim()}»',
                      ),
                      subtitle: const Text('Con tus propios valores'),
                      onTap: _createFood,
                    ),
                    ListTile(
                      leading: const Icon(Icons.menu_book_outlined),
                      title: const Text('Crear receta'),
                      subtitle: const Text('Un plato con varios ingredientes'),
                      onTap: _createRecipe,
                    ),
                    if (canSearchOnline)
                      ListTile(
                        leading: const Icon(Icons.travel_explore),
                        title: Text(
                          'Buscar «${query.trim()}» en Open Food Facts',
                        ),
                        subtitle: const Text('Productos de supermercado'),
                        enabled: !searching,
                        onTap: _searchOnline,
                      ),
                    if (recipes.isNotEmpty) ...[
                      _sectionTitle('Mis recetas'),
                      for (final food in recipes) _foodTile(food),
                    ],
                    if (mine.isNotEmpty) ...[
                      _sectionTitle('Mis alimentos'),
                      for (final food in mine) _foodTile(food),
                    ],
                    if (q.isEmpty)
                      _note(
                        'Escribe para buscar entre ${basicFoods.foods.length} '
                        'alimentos básicos (${basicFoods.sourceName}).',
                      )
                    else if (basic.isNotEmpty) ...[
                      _sectionTitle('Alimentos básicos'),
                      for (final food in basic) _foodTile(food),
                      if (basicMatches.length > _maxBasic)
                        _note(
                          'Mostrando $_maxBasic de ${basicMatches.length}. '
                          'Escribe más para afinar.',
                        ),
                    ],
                    if (q.isNotEmpty &&
                        mine.isEmpty &&
                        basic.isEmpty &&
                        recipes.isEmpty)
                      _note('Ningún alimento de tu lista coincide.'),
                    if (searching)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (errorText != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          errorText,
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    if (results != null) ..._onlineSection(results),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}