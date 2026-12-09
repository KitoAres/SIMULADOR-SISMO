import 'dart:math';

/// Representa un punto en el tiempo de la solución numérica de la EDO.
class PuntoSimulacion {
  final double t;
  final double desplazamiento; // x(t) en metros
  final double velocidad;      // v(t) = x'(t) en m/s
  final double aceleracion;    // a(t) = x''(t) en m/s²

  const PuntoSimulacion({
    required this.t,
    required this.desplazamiento,
    required this.velocidad,
    required this.aceleracion,
  });
}

/// Resultado consolidado de la simulación sísmica.
class ResultadoSimulacion {
  final List<PuntoSimulacion> puntos;
  final double maxDesplazamiento;
  final double maxVelocidad;
  final double maxAceleracion;
  final bool colapsoInevitable;

  const ResultadoSimulacion({
    required this.puntos,
    required this.maxDesplazamiento,
    required this.maxVelocidad,
    required this.maxAceleracion,
    required this.colapsoInevitable,
  });
}

enum TipoSismo {
  severo('Sismo Sintético Severo (Colapso)'),
  artificial('Generación Sintética (Sismo Artificial)'),
  moderado('Sismo Moderado (Estructura Segura)'),
  basico('Sismo Armónico Básico (Consola)');

  final String etiqueta;
  const TipoSismo(this.etiqueta);
}

/// Motor matemático en Dart puro que resuelve la EDO de segundo orden:
/// m * x''(t) + c * x'(t) + k * x(t) = F(t)
/// mediante el método de Runge-Kutta de 4to orden (RK4).
class SimuladorSismicoSolver {
  static double calcularFuerza(double t, TipoSismo tipo) {
    switch (tipo) {
      case TipoSismo.severo:
      case TipoSismo.artificial:
        return 65000.0 * sin(3.5 * t) * (1.0 + 0.8 * cos(1.5 * t));
      case TipoSismo.moderado:
        return 8000.0 * sin(2.0 * t);
      case TipoSismo.basico:
        return 20000.0 * sin(6.0 * t);
    }
  }

  static ResultadoSimulacion resolver({
    required double m,
    required double k,
    required double c,
    required double duracion,
    required TipoSismo tipoSismo,
    int pasosPorSegundo = 20,
    int subPasosRK4 = 25,
  }) {
    final int totalMuestras = max(2, (duracion * pasosPorSegundo).round());
    final double dtMuestra = duracion / (totalMuestras - 1);
    final double h = dtMuestra / subPasosRK4;

    double t = 0.0;
    double x = 0.0;
    double v = 0.0;

    double maxDisp = 0.0;
    double maxVel = 0.0;
    double maxAcc = 0.0;

    double aceleracion(double tiempo, double pos, double vel) {
      final f = calcularFuerza(tiempo, tipoSismo);
      return (f - c * vel - k * pos) / m;
    }

    final List<PuntoSimulacion> puntos = [];

    final a0 = aceleracion(0.0, x, v);
    puntos.add(PuntoSimulacion(
      t: 0.0,
      desplazamiento: x,
      velocidad: v,
      aceleracion: a0,
    ));
    maxAcc = a0.abs();

    for (int i = 1; i < totalMuestras; i++) {
      for (int s = 0; s < subPasosRK4; s++) {
        final k1x = v;
        final k1v = aceleracion(t, x, v);

        final k2x = v + 0.5 * h * k1v;
        final k2v = aceleracion(t + 0.5 * h, x + 0.5 * h * k1x, v + 0.5 * h * k1v);

        final k3x = v + 0.5 * h * k2v;
        final k3v = aceleracion(t + 0.5 * h, x + 0.5 * h * k2x, v + 0.5 * h * k2v);

        final k4x = v + h * k3v;
        final k4v = aceleracion(t + h, x + h * k3x, v + h * k3v);

        x += (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
        v += (h / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
        t += h;
      }

      final accActual = aceleracion(t, x, v);
      puntos.add(PuntoSimulacion(
        t: t,
        desplazamiento: x,
        velocidad: v,
        aceleracion: accActual,
      ));

      if (x.abs() > maxDisp) maxDisp = x.abs();
      if (v.abs() > maxVel) maxVel = v.abs();
      if (accActual.abs() > maxAcc) maxAcc = accActual.abs();
    }

    final bool esSevero =
        tipoSismo == TipoSismo.severo || tipoSismo == TipoSismo.artificial;
    final bool colapso = esSevero && (maxDisp > 0.22);

    return ResultadoSimulacion(
      puntos: puntos,
      maxDesplazamiento: maxDisp,
      maxVelocidad: maxVel,
      maxAceleracion: maxAcc,
      colapsoInevitable: colapso,
    );
  }
}
