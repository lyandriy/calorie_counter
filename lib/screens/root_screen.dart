import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import 'body_screen.dart';
import 'home_screen.dart';
import 'pantry_screen.dart';
import 'plan_screen.dart';
import 'progress_screen.dart';
import 'recipes_screen.dart';
import 'settings_screen.dart';

// Muestra la pestaña elegida en el menú ☰ (ver widgets/menu_button.dart).
class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  // El orden tiene que coincidir con el de appTabs.
  static const List<Widget> _screens = [
    HomeScreen(),
    PlanScreen(),
    RecipesScreen(),
    ProgressScreen(),
    PantryScreen(),
    BodyScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: currentTab,
      builder: (context, index, _) =>
          IndexedStack(index: index, children: _screens),
    );
  }
}
