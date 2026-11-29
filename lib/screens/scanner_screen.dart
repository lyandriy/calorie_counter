import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../utils.dart';
import '../widgets/barcode_dialog.dart';

// ¿Se puede escanear con la cámara aquí? (mobile_scanner no funciona en
// Windows ni en Linux: allí solo se puede escribir el número).
bool get canScanBarcodes =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;

// Escanear un código de barras con la cámara. Devuelve el código (o null si
// se cancela). Desde aquí también se puede escribir el número a mano.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  // Solo los formatos de los productos de supermercado: así no confunde
  // otros códigos (QR, etc.) y detecta más rápido.
  final MobileScannerController controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
    detectionSpeed: DetectionSpeed.normal,
  );

  bool done = false; // para no devolver dos veces el mismo código

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // Pasa lo leído a un código comprobado (o null si no vale).
  String? _validCode(Barcode barcode) {
    final raw = barcode.rawValue?.trim();
    if (raw == null) return null;
    final code = barcode.format == BarcodeFormat.upcE ? upcEToUpcA(raw) : raw;
    return code != null && isValidBarcode(code) ? code : null;
  }

  void _onDetect(BarcodeCapture capture) {
    if (done) return;
    for (final barcode in capture.barcodes) {
      final code = _validCode(barcode);
      if (code != null) {
        done = true;
        Navigator.pop(context, code);
        return;
      }
    }
    // Si no cuadra el dígito de control, seguimos intentándolo: suele ser
    // una lectura a medias y la siguiente sale bien.
  }

  Future<void> _typeCode() async {
    await controller.stop(); // la cámara no hace falta mientras se escribe
    if (!mounted) return;
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const BarcodeDialog(),
    );
    if (!mounted) return;
    if (code != null) {
      done = true;
      Navigator.pop(context, code);
    } else {
      await controller.start();
    }
  }

  Widget _error(BuildContext context, MobileScannerException error) {
    final message = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        'La app no tiene permiso para usar la cámara. Puedes dárselo en los '
            'ajustes del teléfono (o del navegador), o escribir el número.',
      MobileScannerErrorCode.unsupported =>
        'Este dispositivo no tiene una cámara que se pueda usar.',
      _ => 'No se pudo abrir la cámara.',
    };

    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined,
                  color: Colors.white, size: 48),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Escanear código'),
        actions: [
          // La linterna, solo si el dispositivo la tiene.
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final on = state.torchState == TorchState.on;
              return IconButton(
                tooltip: on ? 'Apagar la linterna' : 'Encender la linterna',
                icon: Icon(on ? Icons.flash_on : Icons.flash_off),
                onPressed: controller.toggleTorch,
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
            errorBuilder: _error,
          ),
          // El marco donde colocar el código, y la ayuda.
          IgnorePointer(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 280,
                    height: 160,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Coloca el código de barras dentro del recuadro',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              child: FilledButton.tonalIcon(
                onPressed: _typeCode,
                icon: const Icon(Icons.pin_outlined),
                label: const Text('Escribir el número'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
