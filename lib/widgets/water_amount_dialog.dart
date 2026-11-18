import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Pide una cantidad de agua en ml y la devuelve (o null si se cancela).
class WaterAmountDialog extends StatefulWidget {
  const WaterAmountDialog({super.key});

  @override
  State<WaterAmountDialog> createState() => _WaterAmountDialogState();
}

class _WaterAmountDialogState extends State<WaterAmountDialog> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // Entre 1 y 5000 ml; fuera de ahí, casi seguro es un error al teclear.
  int? get _ml {
    final v = int.tryParse(controller.text.trim());
    return (v != null && v > 0 && v <= 5000) ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final ml = _ml;
    final hasText = controller.text.trim().isNotEmpty;

    return AlertDialog(
      title: const Text('Cantidad de agua'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          suffixText: 'ml',
          border: const OutlineInputBorder(),
          errorText: hasText && ml == null ? 'Entre 1 y 5000 ml' : null,
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (ml != null) Navigator.pop(context, ml);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: ml == null ? null : () => Navigator.pop(context, ml),
          child: const Text('Añadir'),
        ),
      ],
    );
  }
}