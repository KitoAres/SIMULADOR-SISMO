import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'solver.dart';

class SeismicChartsPanel extends StatelessWidget {
  final List<PuntoSimulacion> puntosVisibles;
  final double duracionTotal;

  const SeismicChartsPanel({
    super.key,
    required this.puntosVisibles,
    required this.duracionTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _buildSingleChart(
            titulo: 'Desplazamiento x(t) vs Tiempo',
            colorLinea: const Color(0xFF38BDF8),
            spots: puntosVisibles
                .map((p) => FlSpot(p.t, p.desplazamiento))
                .toList(),
            mostrarEjeX: false,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _buildSingleChart(
            titulo: "Velocidad x'(t) vs Tiempo",
            colorLinea: const Color(0xFF4ADE80),
            spots: puntosVisibles
                .map((p) => FlSpot(p.t, p.velocidad))
                .toList(),
            mostrarEjeX: false,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _buildSingleChart(
            titulo: "Aceleración x''(t) vs Tiempo",
            colorLinea: const Color(0xFFF87171),
            spots: puntosVisibles
                .map((p) => FlSpot(p.t, p.aceleracion))
                .toList(),
            mostrarEjeX: true,
          ),
        ),
      ],
    );
  }

  Widget _buildSingleChart({
    required String titulo,
    required Color colorLinea,
    required List<FlSpot> spots,
    required bool mostrarEjeX,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0C0A),
        border: Border.all(color: const Color(0xFF7C2D12), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colorLinea,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: duracionTotal > 0 ? duracionTotal : 10,
                backgroundColor: const Color(0xFF120806),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: Color(0x4D7C2D12),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                  getDrawingVerticalLine: (_) => const FlLine(
                    color: Color(0x4D7C2D12),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: const Color(0xFF7C2D12)),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (value, meta) => Text(
                        value.toStringAsFixed(2),
                        style: const TextStyle(
                          color: Color(0xFFFDBA74),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    axisNameWidget: mostrarEjeX
                        ? const Text(
                            'Tiempo (s)',
                            style: TextStyle(
                              color: Color(0xFFFDBA74),
                              fontSize: 11,
                            ),
                          )
                        : null,
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) => Text(
                        value.toStringAsFixed(0),
                        style: const TextStyle(
                          color: Color(0xFFFDBA74),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots.isEmpty ? [const FlSpot(0, 0)] : spots,
                    isCurved: false,
                    color: colorLinea,
                    barWidth: 2.0,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
              duration: Duration.zero,
            ),
          ),
        ],
      ),
    );
  }
}
