import 'package:simulador_sismico_unifranz/solver.dart';

void main() {
  final resultado = SimuladorSismicoSolver.resolver(
    m: 1000.0,
    c: 4000.0,
    k: 40000.0,
    duracion: 10.0,
    tipoSismo: TipoSismo.basico,
    pasosPorSegundo: 20,
  );

  print('¡Cálculo exitoso! Puntos calculados: ${resultado.puntos.length}');
  print('Desplazamiento máximo x(t): ${resultado.maxDesplazamiento.toStringAsFixed(4)} m');
  print('Velocidad máxima v(t):      ${resultado.maxVelocidad.toStringAsFixed(4)} m/s');
  print('Aceleración máxima a(t):    ${resultado.maxAceleracion.toStringAsFixed(4)} m/s²\n');
}
