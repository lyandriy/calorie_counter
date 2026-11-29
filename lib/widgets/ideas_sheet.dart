import 'dart:math';

import 'package:flutter/material.dart';

import '../models/meal.dart';
import '../models/meal_idea.dart';
import '../stores/ideas_store.dart';
import '../utils.dart';

// Lo que se eligió en el panel de ideas.
sealed class IdeaPick {
  const IdeaPick();
}

class IdeaChosen extends IdeaPick {
  const IdeaChosen(this.idea);
  final MealIdea idea;
}

class SearchOther extends IdeaPick {
  const SearchOther();
}

class ManageIdeas extends IdeaPick {
  const ManageIdeas();
}

// El panel de recomendaciones al añadir algo a una comida del plan.
class IdeasSheet extends StatefulWidget {
  const IdeasSheet({
    super.key,
    required this.meal,
    required this.remaining,
    required this.timesThisWeek,
  });

  final Meal meal;
  final int remaining; // kcal que le quedan a esa comida (puede ser negativo)
  final Map<String, int> timesThisWeek; // clave del alimento -> veces en el plan

  @override
  State<IdeasSheet> createState() => _IdeasSheetState();
}

class _IdeasSheetState extends State<IdeasSheet> {
  final Random _random = Random();
  MealIdea? suggested; // la sugerencia al azar que se está mostrando

  bool _fits(MealIdea i) => i.calories <= widget.remaining;
  int _times(MealIdea i) => widget.timesThisWeek[i.food.key] ?? 0;

  // Ordenadas: primero las que caben; dentro de eso, las menos repetidas
  // esta semana; luego por nombre.
  List<MealIdea> get _sorted {
    final list = ideasStore.ideasFor(widget.meal.id);
    list.sort((a, b) {
      final fit = (_fits(a) ? 0 : 1).compareTo(_fits(b) ? 0 : 1);
      if (fit != 0) return fit;
      final times = _times(a).compareTo(_times(b));
      if (times != 0) return times;
      return normalizeText(a.food.name).compareTo(normalizeText(b.food.name));
    });
    return list;
  }

  // Elige una al azar entre las mejores: las que caben y menos se repiten.
  // Si no cabe ninguna, entre todas. Intenta no repetir la que ya se mostraba.
  void _suggest() {
    final ideas = _sorted;
    final fitting = ideas.where(_fits).toList();
    var pool = fitting.isNotEmpty ? fitting : ideas;
    final fewest = pool.map(_times).reduce(min);
    pool = pool.where((i) => _times(i) == fewest).toList();
    if (pool.length > 1) pool = pool.where((i) => i.id != suggested?.id).toList();
    setState(() => suggested = pool[_random.nextInt(pool.length)]);
  }

  String _detail(MealIdea i) {
    final times = _times(i);
    return '${formatAmount(i.amount)} ${i.unit.label}'
        '${i.food.states.length > 1 ? ' · ${i.state}' : ''}'
        ' · ${i.calories} kcal'
        '${times == 0 ? '' : ' · ${times}x esta semana'}';
  }

  Widget _fitIcon(MealIdea i) {
    final colors = Theme.of(context).colorScheme;
    return _fits(i)
        ? Tooltip(
            message: 'Cabe en lo que le queda a esta comida',
            child: Icon(Icons.check_circle_outline, color: colors.primary),
          )
        : Tooltip(
            message: 'Te pasarías del objetivo de esta comida',
            child: Text(
              '+${i.calories - widget.remaining}',
              style: TextStyle(color: colors.error),
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ideas = _sorted;
    final s = suggested;
    final remaining = widget.remaining;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text('Ideas para ${widget.meal.name}',
                  style: textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                remaining > 0
                    ? 'Le quedan $remaining kcal de ${widget.meal.goalCalories}.'
                    : 'Ya está completa (objetivo: ${widget.meal.goalCalories} kcal).',
                style: textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: s == null
                  ? FilledButton.tonalIcon(
                      onPressed: _suggest,
                      icon: const Icon(Icons.casino_outlined),
                      label: const Text('Sugiéreme algo'),
                    )
                  : Card(
                      color: colors.primaryContainer,
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('¿Qué tal…?', style: textTheme.labelMedium),
                            Text(s.food.name, style: textTheme.titleMedium),
                            Text(_detail(s), style: textTheme.bodySmall),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: _suggest,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Otra'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(context, IdeaChosen(s)),
                                  child: const Text('Añadir'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final i in ideas)
                    ListTile(
                      title: Text(i.food.name),
                      subtitle: Text(_detail(i)),
                      trailing: _fitIcon(i),
                      onTap: () => Navigator.pop(context, IdeaChosen(i)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, const SearchOther()),
                    icon: const Icon(Icons.search),
                    label: const Text('Buscar otro alimento'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, const ManageIdeas()),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: const Text('Editar mis ideas'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
