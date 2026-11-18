import 'package:flutter/material.dart';

import '../widgets/day_selector.dart';
import '../widgets/home_cards.dart';
import 'goals_screen.dart';
import '../widgets/water_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi diario')),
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
          MealsCard(),
        ],
      ),
    );
  }
}
