import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../models/meal.dart';
import '../stores/diary.dart';
import '../utils.dart';
import '../widgets/macro_bar.dart';
import '../widgets/quantity_sheet.dart';


class MealDetailScreen extends StatelessWidget {
  const MealDetailScreen({super.key, required this.meal});

  final Meal meal;

  void _delete(BuildContext context, DiaryEntry entry) {
    diary.remove(entry);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${entry.food.name} eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => diary.add(entry),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(meal.name)),
      body: ListenableBuilder(
        listenable: diary,
        builder: (context, _) {
          final entries = diary.entriesFor(meal);
          final protein = entries.fold(0.0, (sum, e) => sum + e.protein);
          final carbs = entries.fold(0.0, (sum, e) => sum + e.carbs);
          final fat = entries.fold(0.0, (sum, e) => sum + e.fat);
          final fiber = entries.fold(0.0, (sum, e) => sum + e.fiber);

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      MacroBar(
                        label: 'Proteínas',
                        consumed: protein.round(),
                        goal: meal.goalProtein,
                        color: const Color(0xFFE5574F),
                      ),
                      const SizedBox(height: 12),
                      MacroBar(
                        label: 'Hidratos',
                        consumed: carbs.round(),
                        goal: meal.goalCarbs,
                        color: const Color(0xFFF2A93B),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CarbSplitText(
                          split: Diary.carbSplitOf(entries),
                        ),
                      ),
                      const SizedBox(height: 12),
                      MacroBar(
                        label: 'Grasas',
                        consumed: fat.round(),
                        goal: meal.goalFat,
                        color: const Color(0xFF4F8FE5),
                      ),
                      const SizedBox(height: 12),
                      MacroBar(
                        label: 'Fibra',
                        consumed: fiber.round(),
                        goal: meal.goalFiber,
                        color: fiberColor,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? const Center(child: Text('Todavía no has añadido nada'))
                    : ListView.builder(
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final stateText = entry.food.states.length > 1
                              ? ' · ${entry.state}'
                              : '';

                          return Dismissible(
                            key: ObjectKey(entry),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Theme.of(context).colorScheme.error,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              child: const Icon(
                                Icons.delete_outline,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) => _delete(context, entry),
                            child: ListTile(
                              title: Text(entry.food.name),
                              subtitle: Text(
                                '${formatAmount(entry.amount)} ${entry.unit.label}$stateText'
                                ' · ${entry.calories} kcal',
                              ),
                              onTap: () async {
                                final selection =
                                    await showModalBottomSheet<Selection>(
                                  context: context,
                                  isScrollControlled: true,
                                  showDragHandle: true,
                                  builder: (context) => QuantitySheet(
                                    food: entry.food,
                                    initial: (
                                      state: entry.state,
                                      unit: entry.unit,
                                      amount: entry.amount,
                                    ),
                                  ),
                                );
                                if (selection != null) {
                                  diary.replace(
                                    entry,
                                    DiaryEntry(
                                      food: entry.food,
                                      state: selection.state,
                                      unit: selection.unit,
                                      amount: selection.amount,
                                      mealId: entry.mealId,
                                      date: entry.date,
                                    ),
                                  );
                                }
                              },
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _delete(context, entry),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}


