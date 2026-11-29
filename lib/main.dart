import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/root_screen.dart';
import 'theme.dart';
import 'stores/diary.dart';
import 'stores/goals_store.dart';
import 'stores/meals_store.dart';
import 'stores/foods_store.dart';
import 'stores/basic_foods.dart';
import 'stores/body_store.dart';
import 'stores/water_store.dart';
import 'stores/profile_store.dart';
import 'stores/recipes_store.dart';
import 'stores/pantry_store.dart';
import 'stores/plan_store.dart';
import 'stores/supplements_store.dart';
import 'stores/ideas_store.dart';
import 'stores/favorites_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await diary.load();
  await goalsStore.load();
  await mealsStore.load();
  await foodsStore.load();
  await basicFoods.load();
  await bodyStore.load();
  await waterStore.load();
  await profileStore.load();
  await recipesStore.load();
  await pantryStore.load();
  await planStore.load();
  await supplementsStore.load();
  await ideasStore.load();
  await favoritesStore.load();
  runApp(const CalorieApp());
}

// La raíz de la app: define el tema (colores, estilo) y la primera pantalla.
class CalorieApp extends StatelessWidget {
  const CalorieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calorie Counter',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Todo el aspecto (colores, letra, tarjetas) está en theme.dart.
      theme: buildAppTheme(),
      home: const RootScreen(),
    );
  }
}

