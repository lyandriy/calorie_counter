import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import '../models/diary_entry.dart';
import '../models/food.dart';
import '../models/meal.dart';
import '../stores/diary.dart';
import '../stores/goals_store.dart';
import '../stores/meals_store.dart';
import '../stores/plan_store.dart';
import '../utils.dart';
import '../widgets/quantity_sheet.dart';
import '../widgets/week_selector.dart';
import '../stores/ideas_store.dart';
import '../widgets/icon_tile.dart';
import '../widgets/ideas_sheet.dart';
import 'food_picker_screen.dart';
import 'ideas_screen.dart';

// La pestaña "Plan": qué quieres comer cada día de la semana.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  static const List<String> _weekdays = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
  ];

  DateTime monday = startOfWeek(DateTime.now());

  void _show(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  void _openIdeas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const IdeasScreen()),
    );
  }

  // Añadir a una comida: si tienes ideas para ella, primero te las recomienda.
  Future<void> _add(DateTime day, Meal meal) async {
    if (ideasStore.ideasFor(meal.id).isEmpty) return _addFromPicker(day, meal);

    final planned =
        planStore.entriesFor(day, meal.id).fold(0, (sum, e) => sum + e.calories);
    final result = await showModalBottomSheet<IdeaPick>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => IdeasSheet(
        meal: meal,
        remaining: meal.goalCalories - planned,
        timesThisWeek: _timesThisWeek(),
      ),
    );
    if (result == null || !mounted) return;

    switch (result) {
      case IdeaChosen(:final idea):
        planStore.add(
          DiaryEntry(
            food: idea.food,
            state: idea.state,
            unit: idea.unit,
            amount: idea.amount,
            mealId: meal.id,
            date: day,
          ),
        );
      case SearchOther():
        await _addFromPicker(day, meal);
      case ManageIdeas():
        _openIdeas();
    }
  }

  // Cuántas veces está cada alimento en el plan de esta semana (por su clave),
  // para recomendar antes lo que todavía no has puesto.
  Map<String, int> _timesThisWeek() {
    final times = <String, int>{};
    for (var i = 0; i < 7; i++) {
      for (final e in planStore.entriesOn(addDays(monday, i))) {
        times[e.food.key] = (times[e.food.key] ?? 0) + 1;
      }
    }
    return times;
  }

  Future<void> _addFromPicker(DateTime day, Meal meal) async {
    final food = await Navigator.push<Food>(
      context,
      MaterialPageRoute(
        builder: (context) => const FoodPickerScreen(showRecipes: true),
      ),
    );
    if (food == null || !mounted) return;

    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(food: food),
    );
    if (selection == null) return;

    planStore.add(
      DiaryEntry(
        food: food,
        state: selection.state,
        unit: selection.unit,
        amount: selection.amount,
        mealId: meal.id,
        date: day,
      ),
    );
  }

  Future<void> _edit(DiaryEntry entry) async {
    final selection = await showModalBottomSheet<Selection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => QuantitySheet(
        food: entry.food,
        initial: (state: entry.state, unit: entry.unit, amount: entry.amount),
      ),
    );
    if (selection == null) return;

    planStore.replace(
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

  void _remove(DiaryEntry entry) {
    planStore.remove(entry);
    _show(
      '${entry.food.name} quitado del plan',
      action: SnackBarAction(
        label: 'Deshacer',
        onPressed: () => planStore.add(entry),
      ),
    );
  }

  // Copia al diario lo planificado (el plan no se borra).
  void _toDiary(List<DiaryEntry> entries, String where) {
    if (entries.isEmpty) return;
    final copies = [
      for (final e in entries)
        DiaryEntry(
          food: e.food,
          state: e.state,
          unit: e.unit,
          amount: e.amount,
          mealId: e.mealId,
          date: e.date,
        ),
    ];
    for (final c in copies) {
      diary.add(c);
    }
    _show(
      '${copies.length} ${copies.length == 1 ? 'alimento pasado' : 'alimentos pasados'}'
      ' al diario ($where)',
      action: SnackBarAction(
        label: 'Deshacer',
        onPressed: () {
          for (final c in copies) {
            diary.remove(c);
          }
        },
      ),
    );
  }

  // Copia el día a otro día de la misma semana.
  Future<void> _copyDay(DateTime from) async {
    final target = await showDialog<DateTime>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Copiar este día a…'),
        children: [
          for (var i = 0; i < 7; i++)
            if (addDays(monday, i) != from)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, addDays(monday, i)),
                child: Text(_weekdays[i]),
              ),
        ],
      ),
    );
    if (target == null) return;

    final copies = [
      for (final e in planStore.entriesOn(from))
        DiaryEntry(
          food: e.food,
          state: e.state,
          unit: e.unit,
          amount: e.amount,
          mealId: e.mealId,
          date: target,
        ),
    ];
    planStore.addAll(copies);
    _show('Copiado al ${_weekdays[target.weekday - 1].toLowerCase()}');
  }

  void _clearDay(DateTime day) {
    final removed = planStore.clearDay(day);
    if (removed.isEmpty) return;
    _show(
      'Día vaciado',
      action: SnackBarAction(
        label: 'Deshacer',
        onPressed: () => planStore.addAll(removed),
      ),
    );
  }

  Widget _mealSection(DateTime day, Meal meal) {
    final textTheme = Theme.of(context).textTheme;
    final entries = planStore.entriesFor(day, meal.id);
    final kcal = entries.fold(0, (sum, e) => sum + e.calories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
          child: Row(
            children: [
              IconTile(icon: meal.icon, color: meal.color, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entries.isEmpty
                      ? meal.name
                      : '${meal.name} · $kcal / ${meal.goalCalories} kcal',
                  style: textTheme.titleSmall,
                ),
              ),
              if (entries.isNotEmpty)
                IconButton(
                  tooltip: 'Pasar al diario',
                  icon: const Icon(Icons.playlist_add_check),
                  onPressed: () => _toDiary(entries, meal.name),
                ),
              IconButton(
                tooltip: 'Añadir',
                icon: const Icon(Icons.add),
                onPressed: () => _add(day, meal),
              ),
            ],
          ),
        ),
        for (final e in entries)
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.only(left: 44, right: 4),
            title: Text(e.food.name),
            subtitle: Text(
              '${formatAmount(e.amount)} ${e.unit.label}'
              '${e.food.states.length > 1 ? ' · ${e.state}' : ''}'
              ' · ${e.calories} kcal',
            ),
            onTap: () => _edit(e),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => _remove(e),
            ),
          ),
      ],
    );
  }

  Widget _dayCard(int index, List<Meal> meals, int goal, DateTime today) {
    final colors = Theme.of(context).colorScheme;
    final day = addDays(monday, index);
    final entries = planStore.entriesOn(day);
    final kcal = entries.fold(0, (sum, e) => sum + e.calories);
    final isToday = day == today;
    final dateText = MaterialLocalizations.of(context).formatShortMonthDay(day);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: isToday
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.primary, width: 1.5),
            )
          : null,
      child: ExpansionTile(
        // La clave cambia con la semana: así se vuelve a abrir solo "hoy".
        key: PageStorageKey('${monday.toIso8601String()}-$index'),
        initiallyExpanded: isToday,
        title: Text(
          '${_weekdays[index]} · $dateText${isToday ? ' (hoy)' : ''}',
          style: TextStyle(fontWeight: isToday ? FontWeight.bold : null),
        ),
        subtitle: Text(
          entries.isEmpty
              ? 'Sin planificar'
              : '$kcal / $goal kcal · ${entries.length} '
                  '${entries.length == 1 ? 'alimento' : 'alimentos'}',
          style: TextStyle(color: kcal > goal ? colors.error : null),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          for (final meal in meals) _mealSection(day, meal),
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => _toDiary(entries, _weekdays[index].toLowerCase()),
                    icon: const Icon(Icons.playlist_add_check),
                    label: const Text('Pasar el día al diario'),
                  ),
                  TextButton.icon(
                    onPressed: () => _copyDay(day),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copiar a…'),
                  ),
                  TextButton.icon(
                    onPressed: () => _clearDay(day),
                    icon: Icon(Icons.delete_outline, color: colors.error),
                    label: Text('Vaciar', style: TextStyle(color: colors.error)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: menuButton(context),
        title: const Text('Plan semanal'),
        actions: [
          IconButton(
            tooltip: 'Mis ideas de comidas',
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: _openIdeas,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable:
            Listenable.merge([planStore, mealsStore, goalsStore, ideasStore]),
        builder: (context, _) {
          final meals = mealsStore.meals;
          final goal = goalsStore.goals.calories;
          final today = dateOnly(DateTime.now());

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WeekSelector(
                monday: monday,
                onChanged: (value) => setState(() => monday = value),
              ),
              const SizedBox(height: 8),
              // Mientras no tengas ideas, un aviso para que sepas que existen.
              if (ideasStore.ideas.isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lightbulb_outline),
                    title: const Text('¿No sabes qué comer?'),
                    subtitle: const Text(
                      'Crea tu lista de ideas y te recomendaré qué poner en '
                      'cada comida.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openIdeas,
                  ),
                ),
              if (ideasStore.ideas.isEmpty) const SizedBox(height: 8),
              for (var i = 0; i < 7; i++) ...[
                _dayCard(i, meals, goal, today),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}
