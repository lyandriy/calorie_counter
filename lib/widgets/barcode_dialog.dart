import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils.dart';

// Pide un código de barras y lo devuelve (o null si se cancela).
class BarcodeDialog extends StatefulWidget {
  const BarcodeDialog({super.key});

  @override
  State<BarcodeDialog> createState() => _BarcodeDialogState();
}

class _BarcodeDialogState extends State<BarcodeDialog> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = controller.text.trim();
    final hasFullLength = [8, 12, 13, 14].contains(code.length);
    final valid = isValidBarcode(code);

    return AlertDialog(
      title: const Text('Código de barras'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          hintText: 'Los números bajo las barras',
          border: const OutlineInputBorder(),
          // Solo avisamos cuando ya tiene la longitud de un código completo.
          errorText: hasFullLength && !valid
              ? 'El dígito de control no cuadra: revisa los números'
              : null,
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (valid) Navigator.pop(context, code);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, code) : null,
          child: const Text('Buscar'),
        ),
      ],
    );
  }
}