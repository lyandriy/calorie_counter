import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/root_screen.dart';
import 'stores/diary.dart';
import 'stores/goals_store.dart';
import 'stores/meals_store.dart';
import 'models/food.dart';
import 'utils.dart';
import 'stores/foods_store.dart';
import 'stores/basic_foods.dart';
import 'stores/body_store.dart';
import 'stores/water_store.dart';
import 'stores/profile_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await diary.load();
  await goalsStore.load();
  await mealsStore.load();
  await diary.load();
  await goalsStore.load();
  await mealsStore.load();
  await foodsStore.load();
  await foodsStore.load();
  await basicFoods.load();
  await basicFoods.load();
  await bodyStore.load();
  await waterStore.load();
  await waterStore.load();
  await profileStore.load();
  await bodyStore.load();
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
      theme: ThemeData(
        // A partir de UN color, Flutter genera toda la paleta.
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E9E6B)),
        useMaterial3: true,
      ),
      home: const RootScreen(),
    );
  }
}

