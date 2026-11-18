import 'package:flutter/material.dart';

import '../stores/basic_foods.dart';

class AboutDataScreen extends StatelessWidget {
  const AboutDataScreen({super.key});

  Widget _section(BuildContext context, String title, String text) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(text, style: textTheme.bodyMedium),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de los datos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            context,
            'Alimentos básicos · ${basicFoods.sourceName}',
            basicFoods.attribution,
          ),
          _section(
            context,
            'Productos de supermercado · Open Food Facts',
            'Datos de Open Food Facts (licencia ODbL), aportados por '
                'voluntarios: pueden contener errores.',
          ),
          _section(
            context,
            'Tus alimentos',
            'Los que creas o corriges tú, con los valores que tú indicas.',
          ),
          _section(
            context,
            'Importante',
            'La información de esta app es orientativa y no sustituye el '
                'consejo de un profesional sanitario.',
          ),
        ],
      ),
    );
  }
}