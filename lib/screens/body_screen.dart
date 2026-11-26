import 'package:flutter/material.dart';

import '../widgets/menu_button.dart';
import '../models/body_entry.dart';
import '../stores/body_store.dart';
import '../utils.dart';
import '../widgets/metric_card.dart';
import 'body_entry_screen.dart';

class BodyScreen extends StatefulWidget {
  const BodyScreen({super.key});

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  int days = 90; // periodo de las gráficas; 0 = todo el historial

  void _open({DateTime? date}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => BodyEntryScreen(date: date)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final periodStart =
        days == 0 ? null : addDays(dateOnly(DateTime.now()), -days);

    return Scaffold(
      appBar: AppBar(leading: menuButton(context), title: const Text('Cuerpo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _open,
        icon: const Icon(Icons.add),
        label: const Text('Añadir registro'),
      ),
      body: ListenableBuilder(
        listenable: bodyStore,
        builder: (context, _) {
          final entries = bodyStore.entries;

          if (entries.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aquí verás la evolución de tu peso y tus medidas.\n'
                  'Apunta tu primer registro con el botón de abajo.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 30, label: Text('30 días')),
                      ButtonSegment(value: 90, label: Text('90 días')),
                      ButtonSegment(value: 0, label: Text('Todo')),
                    ],
                    selected: {days},
                    onSelectionChanged: (selection) {
                      setState(() => days = selection.first);
                    },
                  ),
                ),
              ),
              // Una tarjeta por cada medida que tenga algún registro.
              for (final metric in BodyMetric.values)
                MetricCard(
                  metric: metric,
                  entries: entries,
                  periodStart: periodStart,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Historial',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final entry in entries)
                ListTile(
                  title: Text(localizations.formatMediumDate(entry.date)),
                  subtitle: Text(entry.summary),
                  isThreeLine: entry.values.length > 3,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(date: entry.date),
                ),
            ],
          );
        },
      ),
    );
  }
}