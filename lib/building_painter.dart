import 'dart:math';
import 'package:flutter/material.dart';

class BuildingCanvasWidget extends StatelessWidget {
  final double dispActual;
  final bool estadoColapso;
  final int faseColapso;

  const BuildingCanvasWidget({
    super.key,
    required this.dispActual,
    required this.estadoColapso,
    required this.faseColapso,
  });

  String get _deformacionTexto {
    if (estadoColapso && faseColapso > 0) {
      return '¡ALERTA: COLAPSO ESTRUCTURAL TOTAL!';
    } else if (dispActual.abs() > 0.18) {
      return '¡ADVERTENCIA: DEFORMACIÓN SEVERA!';
    } else {
      return 'Deformación: ${dispActual.abs() > 0.08 ? 'MODERADA' : 'ESTABLE'}';
    }
  }

  Color get _colorDeformacion {
    if (estadoColapso && faseColapso > 0) {
      return const Color(0xFFEF4444);
    } else if (dispActual.abs() > 0.18) {
      return const Color(0xFFF97316);
    } else {
      return dispActual.abs() > 0.08
          ? const Color(0xFFFACC15)
          : const Color(0xFF22C55E);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 360,
      width: double.infinity,
      child: CustomPaint(
        painter: _BuildingPainter(
          dispActual: dispActual,
          estadoColapso: estadoColapso,
          faseColapso: faseColapso,
          textoEstado: _deformacionTexto,
          colorEstado: _colorDeformacion,
        ),
      ),
    );
  }
}

class _BuildingPainter extends CustomPainter {
  final double dispActual;
  final bool estadoColapso;
  final int faseColapso;
  final String textoEstado;
  final Color colorEstado;

  _BuildingPainter({
    required this.dispActual,
    required this.estadoColapso,
    required this.faseColapso,
    required this.textoEstado,
    required this.colorEstado,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final bgPaint = Paint()..color = const Color(0xFF120806);
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), bgPaint);

    final sueloY = height - 35.0;
    final sueloFill = Paint()..color = const Color(0xFF29150C);
    final sueloBorder = Paint()
      ..color = const Color(0xFFEA580C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final sueloRect = Rect.fromLTWH(20, sueloY, width - 40, 14);
    canvas.drawRect(sueloRect, sueloFill);
    canvas.drawRect(sueloRect, sueloBorder);

    const double anchoEdificio = 260.0;
    final double baseX = width / 2 - anchoEdificio / 2;
    final double baseY = sueloY - 6.0;
    const int pisos = 4;
    const double alturaPiso = 60.0;

    if (estadoColapso && faseColapso > 0) {
      final double progreso = (faseColapso / 45.0).clamp(0.0, 1.0);

      for (int level = 0; level < pisos; level++) {
        final double yInicial = baseY - (level + 1) * alturaPiso;
        final double yFinal = sueloY - 15.0 - ((pisos - level) * 16.0);
        final double yActual =
            yInicial + (yFinal - yInicial) * pow(progreso, 1.6);

        final double inclinacionGrados = (level + 1) *
            1.5 *
            (level % 2 == 0 ? 1.0 : -1.0) *
            (1.0 - progreso * 0.5);

        canvas.save();
        canvas.translate(
            baseX + anchoEdificio / 2, yActual + alturaPiso / 2);
        canvas.rotate(inclinacionGrados * pi / 180.0);

        final colorPiso = progreso >= 1.0
            ? const Color(0xFF475569)
            : const Color(0xFF7F1D1D);

        final pisoRect = Rect.fromLTWH(
            -anchoEdificio / 2, -alturaPiso / 2, anchoEdificio, alturaPiso);
        canvas.drawRect(pisoRect, Paint()..color = colorPiso);
        canvas.drawRect(
          pisoRect,
          Paint()
            ..color = const Color(0xFFEF4444)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );

        final winPaint = Paint()..color = const Color(0xFF0284C7);
        canvas.drawRect(
          Rect.fromLTWH(
              -anchoEdificio / 2 + 25, -alturaPiso / 2 + 8, 60, alturaPiso - 16),
          winPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(
              anchoEdificio / 2 - 85, -alturaPiso / 2 + 8, 60, alturaPiso - 16),
          winPaint,
        );

        canvas.restore();
      }
    } else {
      const double factorEscala = 60.0;
      for (int level = 0; level < pisos; level++) {
        final double y1 = baseY - (level + 1) * alturaPiso;
        final double y2 = baseY - level * alturaPiso;
        final double hPiso = y2 - y1;

        final double shift =
            (dispActual * factorEscala) * ((level + 1) / pisos);
        final double xl = baseX + shift;
        final double xr = baseX + anchoEdificio + shift;

        final colorPared = dispActual.abs() < 0.18
            ? const Color(0xFF1E293B)
            : const Color(0xFF7F1D1D);
        final colorBorde = dispActual.abs() < 0.18
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

        final rectPiso = Rect.fromLTWH(xl, y1, xr - xl, hPiso);
        canvas.drawRect(rectPiso, Paint()..color = colorPared);
        canvas.drawRect(
          rectPiso,
          Paint()
            ..color = colorBorde
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );

        final rectNucleo =
            Rect.fromLTWH(xl + anchoEdificio / 2 - 30, y1, 60, hPiso);
        canvas.drawRect(rectNucleo, Paint()..color = const Color(0xFF0F172A));
        canvas.drawRect(
          rectNucleo,
          Paint()
            ..color = const Color(0xFF334155)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );

        if (level == 0) {
          canvas.drawRect(
            Rect.fromLTWH(xl + anchoEdificio / 2 - 18, y2 - 32, 36, 32),
            Paint()..color = const Color(0xFF451A03),
          );
        }

        final winFill = Paint()..color = const Color(0xFF0EA5E9);
        final winStroke = Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;

        final winLeft = Rect.fromLTWH(xl + 25, y1 + 10, 70, hPiso - 20);
        final winRight = Rect.fromLTWH(xr - 95, y1 + 10, 70, hPiso - 20);

        canvas.drawRect(winLeft, winFill);
        canvas.drawRect(winLeft, winStroke);
        canvas.drawRect(winRight, winFill);
        canvas.drawRect(winRight, winStroke);

        final colFill = Paint()..color = const Color(0xFF64748B);
        final colStroke = Paint()
          ..color = const Color(0xFF94A3B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;

        final colL = Rect.fromLTWH(xl - 6, y1, 6, hPiso);
        final colR = Rect.fromLTWH(xr, y1, 6, hPiso);
        canvas.drawRect(colL, colFill);
        canvas.drawRect(colL, colStroke);
        canvas.drawRect(colR, colFill);
        canvas.drawRect(colR, colStroke);
      }
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: textoEstado,
        style: TextStyle(
          color: colorEstado,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(canvas, const Offset(22, 16));
  }

  @override
  bool shouldRepaint(covariant _BuildingPainter oldDelegate) {
    return oldDelegate.dispActual != dispActual ||
        oldDelegate.estadoColapso != estadoColapso ||
        oldDelegate.faseColapso != faseColapso;
  }
}
