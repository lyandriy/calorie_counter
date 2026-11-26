import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import '../widgets/day_selector.dart';
import '../widgets/home_cards.dart';
import '../widgets/supplements_card.dart';
import '../widgets/water_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: menuButton(context), title: const Text('Mi diario')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          DaySelector(),
          SizedBox(height: 8),
          CaloriesSummaryCard(),
          SizedBox(height: 16),
          MacrosCard(),
          SizedBox(height: 16),
          WaterCard(),
          SizedBox(height: 16),
          SupplementsCard(),
          SizedBox(height: 16),
          MealsCard(),
        ],
      ),
    );
  }
}
