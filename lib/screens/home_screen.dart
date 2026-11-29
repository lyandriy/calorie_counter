import 'package:flutter/material.dart';

import '../widgets/day_selector.dart';
import '../widgets/home_cards.dart';
import '../widgets/menu_button.dart';
import '../widgets/supplements_card.dart';
import '../widgets/water_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: menuButton(context),
        title: const Text('Mi diario'),
        titleSpacing: 0,
        actions: const [DaySelector(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: const [
          CaloriesSummaryCard(),
          SizedBox(height: 10),
          MacrosCard(),
          SizedBox(height: 10),
          WaterCard(),
          SizedBox(height: 10),
          SupplementsCard(),
          SizedBox(height: 10),
          MealsCard(),
        ],
      ),
    );
  }
}
