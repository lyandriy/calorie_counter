import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/backup_service.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  DateTime? lastBackup;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final date = await BackupService.lastBackup();
    if (mounted) setState(() => lastBackup = date);
  }

  void _show(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final backup = await BackupService.create();
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Guardar copia de seguridad',
        fileName: backup.fileName,
        bytes: backup.bytes,
      );

      // En la web el navegador descarga el archivo y no devuelve nada,
      // así que la damos por buena; en el resto, null significa "cancelado".
      if (kIsWeb || saved != null) {
        await BackupService.markDone();
        await _loadLast();
        _show('Copia creada: ${backup.fileName}');
      }
    } catch (e) {
      debugPrint('Copia de seguridad: $e');
      _show('No se pudo crear la copia.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return; // cancelado

      // 1) Leer y comprobar, sin tocar nada.
      final BackupInfo info;
      try {
        info = BackupService.parse(await files.first.readAsBytes());
      } on BackupException catch (e) {
        _show(e.message);
        return;
      }
      if (!mounted) return;

      // 2) Enseñar qué contiene y pedir confirmación.
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _confirmDialog(context, info),
      );
      if (confirmed != true) return;

      // 3) Restaurar.
      await BackupService.restore(info);
      _show('Copia restaurada.');
    } catch (e) {
      debugPrint('Restaurar copia: $e');
      _show('No se pudo restaurar la copia.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _confirmDialog(BuildContext context, BackupInfo info) {
    final localizations = MaterialLocalizations.of(context);
    final date = info.exportedAt;

    return AlertDialog(
      title: const Text('¿Restaurar esta copia?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (date != null) Text('Creada el ${localizations.formatMediumDate(date)}'),
          const SizedBox(height: 8),
          for (final e in info.counts.entries) Text('${e.key}: ${e.value}'),
          const SizedBox(height: 16),
          const Text(
            'Esto reemplazará TODOS los datos que tienes ahora en la app. '
            'Si quieres conservarlos, haz antes una copia.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Restaurar'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final localizations = MaterialLocalizations.of(context);
    final last = lastBackup;

    return Scaffold(
      appBar: AppBar(title: const Text('Copia de seguridad')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tus datos se guardan solo en este dispositivo. Si se borra el '
            'almacenamiento, o cambias de navegador o de dispositivo, se '
            'pierden. Una copia es un archivo con todo lo que has apuntado: '
            'guárdalo fuera de la app (en Documentos, el correo o una nube).',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Text(
            last == null
                ? 'Todavía no has hecho ninguna copia.'
                : 'Última copia: ${localizations.formatMediumDate(last)}',
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : _export,
            icon: const Icon(Icons.download_outlined),
            label: const Text('Crear copia de seguridad'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : _import,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Restaurar desde un archivo'),
          ),
          const SizedBox(height: 24),
          Text(
            'Incluye: diario, objetivos, comidas, tus alimentos, recetas, despensa, plan semanal, ideas de comidas, favoritos, suplementos, '
            'registros del cuerpo, agua y los datos de la calculadora. No '
            'incluye la lista de alimentos básicos (viene con la app) ni lo '
            'que se descarga de Open Food Facts.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(
            'La copia no está cifrada y contiene datos personales (peso, '
            'medidas, año de nacimiento): guárdala en un lugar privado.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}