import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/body_entry.dart';
import '../utils.dart';

// Un punto de la gráfica: el día y el valor de la medida.
typedef ChartPoint = ({DateTime date, double value});

// Tarjeta de una medida: último valor, cambio y gráfica de evolución.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.metric,
    required this.entries,
    required this.periodStart,
  });

  final BodyMetric metric;
  final List<BodyEntry> entries; // todos, de más reciente a más antiguo
  final DateTime? periodStart; // null = todo el historial

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);

    // Los registros que incluyen esta medida (de más reciente a más antiguo).
    final withMetric = [
      for (final e in entries)
        if (e[metric] != null) e,
    ];
    if (withMetric.isEmpty) return const SizedBox.shrink(); // sin datos: no hay tarjeta

    final latest = withMetric.first;
    final latestValue = latest[metric]!;
    final previous = withMetric.length > 1 ? withMetric[1] : null;

    // El cambio respecto al registro anterior, sin juzgar (sin colores).
    final String changeText;
    if (previous == null) {
      changeText = 'primer registro';
    } else {
      final diff = double.parse(
        (latestValue - previous[metric]!).toStringAsFixed(2),
      );
      final arrow = diff > 0 ? '▲' : '▼';
      changeText = diff == 0
          ? 'sin cambios respecto al anterior'
          : '$arrow ${formatDecimal(diff.abs())} ${metric.unit} respecto al anterior';
    }

    // Los puntos de la gráfica: los del periodo elegido, de antiguo a reciente.
    final start = periodStart;
    final points = <ChartPoint>[
      for (final e in withMetric.reversed)
        if (start == null || !e.date.isBefore(start))
          (date: e.date, value: e[metric]!),
    ];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(metric.label, style: textTheme.titleMedium),
                Text(
                  '${formatDecimal(latestValue)} ${metric.unit}',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${localizations.formatShortMonthDay(latest.date)} · $changeText',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            MetricChart(points: points),
          ],
        ),
      ),
    );
  }
}

// La gráfica de líneas con sus etiquetas.
class MetricChart extends StatelessWidget {
  const MetricChart({super.key, required this.points});

  final List<ChartPoint> points; // de la más antigua a la más reciente

  static const double _height = 120;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final localizations = MaterialLocalizations.of(context);

    if (points.length < 2) {
      return Text(
        'Apunta al menos 2 registros en este periodo para ver la gráfica.',
        style: textTheme.bodySmall,
      );
    }

    // Escala vertical: de la medida más baja a la más alta, con un 10 % de margen.
    var low = points.first.value;
    var high = low;
    for (final p in points) {
      if (p.value < low) low = p.value;
      if (p.value > high) high = p.value;
    }
    if (high - low < 0.001) {
      low -= 1; // todos los valores son iguales
      high += 1;
    }
    final margin = (high - low) * 0.1;
    low -= margin;
    high += margin;
    final span = high - low;

    // Escala horizontal: proporcional al tiempo real entre registros.
    final first = points.first.date;
    final totalHours = points.last.date.difference(first).inHours;

    // Cada punto como una posición entre 0 y 1 (y = 1 es arriba).
    final offsets = [
      for (final p in points)
        Offset(
          p.date.difference(first).inHours / totalHours,
          (p.value - low) / span,
        ),
    ];

    String label(double v) => formatDecimal(double.parse(v.toStringAsFixed(1)));
    final labelStyle = textTheme.labelSmall;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Los valores de las tres líneas de referencia.
        SizedBox(
          width: 44,
          height: _height,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(label(high), style: labelStyle),
                Text(label((high + low) / 2), style: labelStyle),
                Text(label(low), style: labelStyle),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              SizedBox(
                height: _height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _LinePainter(
                    points: offsets,
                    lineColor: colors.primary,
                    gridColor: colors.outlineVariant,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(localizations.formatShortMonthDay(first), style: labelStyle),
                  Text(
                    localizations.formatShortMonthDay(points.last.date),
                    style: labelStyle,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Dibuja la línea sobre un lienzo (canvas).
class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
  });

  final List<Offset> points; // x e y entre 0 y 1; y = 1 es arriba
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 8.0; // margen para que los puntos no se corten en los bordes
    final w = size.width - 2 * pad;
    final h = size.height - 2 * pad;

    // Tres líneas horizontales de referencia: arriba, en medio y abajo.
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = pad + h * fraction;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // En un lienzo, y crece hacia ABAJO: por eso se invierte con (1 - y).
    final pixels = [
      for (final p in points) Offset(pad + p.dx * w, pad + (1 - p.dy) * h),
    ];

    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pixels.first.dx, pixels.first.dy);
    for (final p in pixels.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    // Los puntos, solo si no son demasiados; el último, más grande.
    final dot = Paint()..color = lineColor;
    if (pixels.length <= 40) {
      for (final p in pixels) {
        canvas.drawCircle(p, 3.5, dot);
      }
    }
    canvas.drawCircle(pixels.last, 5.5, dot);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      !listEquals(old.points, points) ||
      old.lineColor != lineColor ||
      old.gridColor != gridColor;
}