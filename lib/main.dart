import 'dart:async';
import 'package:flutter/material.dart';
import 'building_painter.dart';
import 'charts_widget.dart';
import 'solver.dart';

void main() {
  runApp(const SimuladorSismicoApp());
}

class SimuladorSismicoApp extends StatelessWidget {
  const SimuladorSismicoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNIFRANZ - Simulador de Respuesta Estructural Sísmica (Alerta Pro)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF120806),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFEA580C),
          secondary: Color(0xFFFEF08A),
        ),
      ),
      home: const MainWindow(),
    );
  }
}

class MainWindow extends StatefulWidget {
  const MainWindow({super.key});

  @override
  State<MainWindow> createState() => _MainWindowState();
}

class _MainWindowState extends State<MainWindow> {
  final TextEditingController _ctrlM = TextEditingController(text: '125000');
  final TextEditingController _ctrlK = TextEditingController(text: '8500');
  final TextEditingController _ctrlC = TextEditingController(text: '3500.0');
  final TextEditingController _ctrlDur = TextEditingController(text: '45.0');

  double _valM = 125000.0;
  double _valK = 8500.0;
  double _valC = 3500.0;
  double _valDur = 45.0;

  TipoSismo _tipoSismo = TipoSismo.severo;

  Timer? _timer;
  List<PuntoSimulacion> _puntos = [];
  int _frameIdx = 0;
  int _faseColapso = 0;
  bool _colapsoInevitable = false;

  String _maxDispTxt = '-- m';
  String _maxVelTxt = '-- m/s';
  String _maxAccTxt = '-- m/s²';
  String _estadoEstTxt = 'ESTADO ESTRUCTURAL:\nSISTEMA EN ESPERA';
  Color _estadoEstColor = const Color(0xFFFACC15);
  String _tiempoTxt = 'Simulación inactiva - Listo para ejecutar';

  @override
  void dispose() {
    _timer?.cancel();
    _ctrlM.dispose();
    _ctrlK.dispose();
    _ctrlC.dispose();
    _ctrlDur.dispose();
    super.dispose();
  }

  void _ejecutarSimulacion() {
    _timer?.cancel();

    final m = double.tryParse(_ctrlM.text);
    final k = double.tryParse(_ctrlK.text);
    final c = double.tryParse(_ctrlC.text);
    final duracion = double.tryParse(_ctrlDur.text);

    if (m == null || k == null || c == null || duracion == null || m <= 0 || duracion <= 0) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF1A0C0A),
          title: const Text('Error', style: TextStyle(color: Color(0xFFEF4444))),
          content: const Text('Ingrese valores numéricos válidos.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: Color(0xFFFEF08A))),
            ),
          ],
        ),
      );
      return;
    }

    final res = SimuladorSismicoSolver.resolver(
      m: m,
      k: k,
      c: c,
      duracion: duracion,
      tipoSismo: _tipoSismo,
    );

    setState(() {
      _puntos = res.puntos;
      _maxDispTxt = '${res.maxDesplazamiento.toStringAsFixed(2)} m';
      _maxVelTxt = '${res.maxVelocidad.toStringAsFixed(2)} m/s';
      _maxAccTxt = '${res.maxAceleracion.toStringAsFixed(2)} m/s²';
      _colapsoInevitable = res.colapsoInevitable;

      if (_colapsoInevitable) {
        _estadoEstTxt = 'ESTADO ESTRUCTURAL:\n¡COLAPSO ESTRUCTURAL TOTAL!';
        _estadoEstColor = const Color(0xFFEF4444);
      } else if (res.maxDesplazamiento > 0.15) {
        _estadoEstTxt = 'ESTADO ESTRUCTURAL:\nDAÑO ESTRUCTURAL EXTREMO (CRÍTICO)';
        _estadoEstColor = const Color(0xFFF97316);
      } else {
        _estadoEstTxt = 'ESTADO ESTRUCTURAL:\nRANGO ESTABLE / SEGURO';
        _estadoEstColor = const Color(0xFF4ADE80);
      }

      _frameIdx = 0;
      _faseColapso = 0;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      if (_frameIdx < _puntos.length) {
        setState(() {
          final esUltimoTramo =
              (_frameIdx >= _puntos.length - 25) && _colapsoInevitable;
          if (esUltimoTramo) {
            _faseColapso += 2;
          } else {
            _faseColapso = 0;
          }
          _tiempoTxt =
              'Simulación activa: ${_puntos[_frameIdx].t.toStringAsFixed(1)}s / ${_puntos.last.t.toStringAsFixed(1)}s';
          _frameIdx++;
        });
      } else {
        timer.cancel();
        setState(() {
          if (_colapsoInevitable) {
            _tiempoTxt =
                'Simulación finalizada: ¡ESTRUCTURA COLAPSADA! (${_puntos.last.t.toStringAsFixed(1)}s)';
          } else {
            _tiempoTxt =
                'Simulación finalizada - SEGURO (${_puntos.last.t.toStringAsFixed(1)}s)';
          }
        });
      }
    });
  }

  Widget _buildGroupBox({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A0C0A),
        border: Border.all(color: const Color(0xFF7C2D12), width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFF97316),
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Divider(color: Color(0xFF7C2D12)),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildCampoConUnidad({
    required String label,
    required String unidad,
    required TextEditingController controller,
    required double min,
    required double max,
    required double value,
    required bool entero,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5)),
          const SizedBox(height: 4),
          Row(
            children: [
              SizedBox(
                width: 90,
                child: TextField(
                  controller: controller,
                  style: const TextStyle(
                    color: Color(0xFFFEF08A),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    filled: true,
                    fillColor: const Color(0xFF2A120E),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFFC2410C)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFFFEF08A)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                unidad,
                style: const TextStyle(
                  color: Color(0xFFF97316),
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              Expanded(
                child: Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  activeColor: const Color(0xFFEA580C),
                  inactiveColor: const Color(0xFF2A120E),
                  onChanged: (v) {
                    onChanged(v);
                    controller.text = entero ? v.round().toString() : v.toStringAsFixed(1);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAssetPlaceholder(String filename, String fallbackLabel, double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF120806),
        border: Border.all(color: const Color(0xFFC2410C), style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Image.asset(
          'assets/images/$filename',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Center(
            child: Text(
              fallbackLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int idxSeguro = _puntos.isEmpty
        ? 0
        : (_frameIdx < _puntos.length ? _frameIdx : _puntos.length - 1);
    final double dispActual =
        _puntos.isEmpty ? 0.0 : _puntos[idxSeguro].desplazamiento;
    final List<PuntoSimulacion> puntosVisibles =
        _puntos.isEmpty ? [] : _puntos.sublist(0, idxSeguro + 1);

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF7F1D1D),
              border: Border(
                bottom: BorderSide(color: Color(0xFFEA580C), width: 3),
              ),
            ),
            child: const Text(
              'UNIFRANZ - SIMULADOR DE RESPUESTA ESTRUCTURAL SÍSMICA',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFFEF08A),
                fontWeight: FontWeight.bold,
                fontSize: 19,
                letterSpacing: 1.5,
              ),
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Diseño adaptable: 3 columnas en escritorio/web ancho, apilado en pantallas pequeñas
                  if (constraints.maxWidth < 900) {
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(height: 520, child: _buildPanelControl()),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 580,
                            child: _buildPanelVisualizacion(dispActual),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 620,
                            child: _buildPanelResultados(puntosVisibles),
                          ),
                        ],
                      ),
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 2, child: _buildPanelControl()),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _buildPanelVisualizacion(dispActual),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _buildPanelResultados(puntosVisibles),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF7F1D1D),
              border: Border(
                top: BorderSide(color: Color(0xFFEA580C), width: 2),
              ),
            ),
            child: const Text(
              'UNIFRANZ - Facultad de Ingeniería y Ciencias de la Computación - Carrera de Ingeniería de Sistemas',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFFEF08A),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelControl() {
    return _buildGroupBox(
      title: ' PARÁMETROS DE ENTRADA ',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCampoConUnidad(
              label: 'Masa del edificio (m):',
              unidad: 'kg',
              controller: _ctrlM,
              min: 1000,
              max: 250000,
              value: _valM,
              entero: true,
              onChanged: (v) => setState(() => _valM = v),
            ),
            _buildCampoConUnidad(
              label: 'Rigidez lateral (k):',
              unidad: 'N/m',
              controller: _ctrlK,
              min: 1000,
              max: 50000,
              value: _valK,
              entero: true,
              onChanged: (v) => setState(() => _valK = v),
            ),
            _buildCampoConUnidad(
              label: 'Amortiguamiento viscoso (c):',
              unidad: 'N·s/m',
              controller: _ctrlC,
              min: 100,
              max: 10000,
              value: _valC,
              entero: false,
              onChanged: (v) => setState(() => _valC = v),
            ),
            _buildCampoConUnidad(
              label: 'Duración del sismo (s):',
              unidad: 's',
              controller: _ctrlDur,
              min: 5,
              max: 60,
              value: _valDur,
              entero: false,
              onChanged: (v) => setState(() => _valDur = v),
            ),
            const Text('Registro Sísmico (Entrada F(t)):'),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF2A120E),
                border: Border.all(color: const Color(0xFFC2410C)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<TipoSismo>(
                  value: _tipoSismo,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF2A120E),
                  style: const TextStyle(
                    color: Color(0xFFFEF08A),
                    fontSize: 13,
                  ),
                  items: const [
                    TipoSismo.severo,
                    TipoSismo.artificial,
                    TipoSismo.moderado,
                  ]
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.etiqueta),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _tipoSismo = v);
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA580C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFFFEF08A)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: _ejecutarSimulacion,
              child: const Text(
                'SIMULAR RESPUESTA\n(Calcular EDO y Animación)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildAssetPlaceholder(
              'edificios.png',
              'Opcional: sube edificios.png a assets/images/',
              160,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelVisualizacion(double dispActual) {
    return _buildGroupBox(
      title: ' VISUALIZACIÓN DE LA ESTRUCTURA (MODELO 2D) ',
      child: Column(
        children: [
          BuildingCanvasWidget(
            dispActual: dispActual,
            estadoColapso: _colapsoInevitable,
            faseColapso: _faseColapso,
          ),
          const SizedBox(height: 8),
          Text(
            _tiempoTxt,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFFFACC15),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _buildAssetPlaceholder(
              'falla.png',
              'Opcional: sube falla.png a assets/images/',
              180,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelResultados(List<PuntoSimulacion> puntosVisibles) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A0C0A),
            border: Border.all(
              color: const Color(0xFF7C2D12),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              const Text(
                ' RESULTADOS NUMÉRICOS MÁXIMOS ',
                style: TextStyle(
                  color: Color(0xFFF97316),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const Divider(color: Color(0xFF7C2D12)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetrica('Desplazamiento\nMáx (x):', _maxDispTxt),
                  _buildMetrica('Velocidad\nMáx (v):', _maxVelTxt),
                  _buildMetrica('Aceleración\nMáx (a):', _maxAccTxt),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _estadoEstTxt,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _estadoEstColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SeismicChartsPanel(
            puntosVisibles: puntosVisibles,
            duracionTotal: _valDur,
          ),
        ),
      ],
    );
  }

  Widget _buildMetrica(String titulo, String valor) {
    return Column(
      children: [
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFEF08A),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            color: Color(0xFFFEF08A),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
