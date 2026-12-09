/**
 * UNIFRANZ - Simulador de Respuesta Estructural Sísmica (1-DOF)
 * Versión Web Completa (HTML5 + CSS3 + Vanilla JS)
 * Equivalente exacto a interfaz_pyqt.py y simulador.py
 */

// --- ESTADO GLOBAL DE LA SIMULACIÓN ---
const state = {
  timerId: null,
  t: [],
  desplazamiento: [],
  velocidad: [],
  aceleracion: [],
  frameIdx: 0,
  faseColapso: 0,
  colapsoInevitable: false,
  duracion: 45.0,
  registroExterno: null, // Array de { t, f } si el usuario sube un CSV/TXT
};

// --- REFERENCIAS AL DOM ---
const dom = {
  entryM: document.getElementById("entry-m"),
  sliderM: document.getElementById("slider-m"),
  entryK: document.getElementById("entry-k"),
  sliderK: document.getElementById("slider-k"),
  entryC: document.getElementById("entry-c"),
  sliderC: document.getElementById("slider-c"),
  entryDur: document.getElementById("entry-dur"),
  sliderDur: document.getElementById("slider-dur"),
  comboSismo: document.getElementById("combo-sismo"),
  optExterno: document.getElementById("opt-externo"),
  fileRegistro: document.getElementById("file-registro"),
  btnCargar: document.getElementById("btn-cargar"),
  btnSimular: document.getElementById("btn-simular"),
  buildingCanvas: document.getElementById("building-canvas"),
  lblTiempo: document.getElementById("lbl-tiempo"),
  lblMaxDisp: document.getElementById("lbl-max-disp"),
  lblMaxVel: document.getElementById("lbl-max-vel"),
  lblMaxAcc: document.getElementById("lbl-max-acc"),
  lblEstadoEst: document.getElementById("lbl-estado-est"),
  chartDisp: document.getElementById("chart-disp"),
  chartVel: document.getElementById("chart-vel"),
  chartAcc: document.getElementById("chart-acc"),
  modalAlerta: document.getElementById("modal-alerta"),
  modalTitulo: document.getElementById("modal-titulo"),
  modalMensaje: document.getElementById("modal-mensaje"),
  modalCerrar: document.getElementById("modal-cerrar"),
};

// --- SINCRONIZACIÓN SLIDERS <-> INPUTS NUMÉRICOS ---
function vincularCampoConSlider(entry, slider, valMin, valMax, esEntero) {
  slider.addEventListener("input", () => {
    const ratio = Number(slider.value) / 1000.0;
    const realVal = valMin + ratio * (valMax - valMin);
    entry.value = esEntero ? Math.round(realVal) : realVal.toFixed(1);
  });

  entry.addEventListener("input", () => {
    const val = parseFloat(entry.value);
    if (!Number.isNaN(val)) {
      const clamped = Math.min(valMax, Math.max(valMin, val));
      const sliderPos = Math.round(((clamped - valMin) / (valMax - valMin)) * 1000);
      slider.value = sliderPos;
    }
  });
}

vincularCampoConSlider(dom.entryM, dom.sliderM, 1000, 250000, true);
vincularCampoConSlider(dom.entryK, dom.sliderK, 1000, 50000, true);
vincularCampoConSlider(dom.entryC, dom.sliderC, 100, 10000, false);
vincularCampoConSlider(dom.entryDur, dom.sliderDur, 5, 60, false);

// --- MODAL DE ERROR ---
function mostrarError(mensaje, titulo = "Error") {
  dom.modalTitulo.textContent = titulo;
  dom.modalMensaje.textContent = mensaje;
  dom.modalAlerta.classList.remove("hidden");
}

dom.modalCerrar.addEventListener("click", () => {
  dom.modalAlerta.classList.add("hidden");
});

// --- CARGA DE REGISTRO EXTERNO (.CSV / .TXT) ---
dom.btnCargar.addEventListener("click", () => dom.fileRegistro.click());

dom.fileRegistro.addEventListener("change", (ev) => {
  const file = ev.target.files[0];
  if (!file) return;

  const reader = new FileReader();
  reader.onload = (e) => {
    const lines = String(e.target.result)
      .split(/\r?\n/)
      .map((l) => l.trim())
      .filter((l) => l && !l.startsWith("#"));

    const datos = [];
    for (let i = 0; i < lines.length; i++) {
      const parts = lines[i].split(/[,;\s\t]+/).map(Number);
      if (parts.length >= 2 && !Number.isNaN(parts[0]) && !Number.isNaN(parts[1])) {
        datos.push({ t: parts[0], f: parts[1] });
      } else if (parts.length === 1 && !Number.isNaN(parts[0])) {
        // Si solo trae una columna de fuerza, asumimos paso dt = 0.05s
        datos.push({ t: i * 0.05, f: parts[0] });
      }
    }

    if (datos.length < 2) {
      mostrarError("El archivo debe contener al menos 2 filas numéricas (tiempo, fuerza_N) o (fuerza_N).");
      return;
    }

    state.registroExterno = datos;
    dom.optExterno.disabled = false;
    dom.optExterno.textContent = `Registro Externo: ${file.name} (${datos.length} pts)`;
    dom.comboSismo.value = "externo";
  };
  reader.readAsText(file);
});

// Interpolación lineal para registros externos
function interpolarFuerzaExterna(t) {
  const arr = state.registroExterno;
  if (!arr || arr.length === 0) return 0;
  if (t <= arr[0].t) return arr[0].f;
  if (t >= arr[arr.length - 1].t) return arr[arr.length - 1].f;

  // Búsqueda binaria
  let lo = 0;
  let hi = arr.length - 1;
  while (hi - lo > 1) {
    const mid = (lo + hi) >> 1;
    if (arr[mid].t <= t) lo = mid;
    else hi = mid;
  }
  const dt = arr[hi].t - arr[lo].t;
  if (dt <= 0) return arr[lo].f;
  const alpha = (t - arr[lo].t) / dt;
  return arr[lo].f + alpha * (arr[hi].f - arr[lo].f);
}

// --- FUERZA SÍSMICA F(t) ---
function calcularFuerza(t, tipoSismo) {
  if (tipoSismo === "externo" && state.registroExterno) {
    return interpolarFuerzaExterna(t);
  }
  if (tipoSismo === "severo" || tipoSismo === "artificial") {
    return 65000.0 * Math.sin(3.5 * t) * (1.0 + 0.8 * Math.cos(1.5 * t));
  }
  return 8000.0 * Math.sin(2.0 * t);
}

// --- SOLVER NUMÉRICO RUNGE-KUTTA DE 4TO ORDEN (RK4) ---
// Resuelve: m * x'' + c * x' + k * x = F(t)
function resolverEDO({ m, k, c, duracion, tipoSismo }) {
  const numPuntos = Math.max(2, Math.round(duracion * 20));
  const dtMuestra = duracion / (numPuntos - 1);
  const subPasos = 25;
  const h = dtMuestra / subPasos;

  const tArr = new Array(numPuntos);
  const xArr = new Array(numPuntos);
  const vArr = new Array(numPuntos);
  const aArr = new Array(numPuntos);

  let t = 0.0;
  let x = 0.0;
  let v = 0.0;

  const accel = (ti, xi, vi) => (calcularFuerza(ti, tipoSismo) - c * vi - k * xi) / m;

  tArr[0] = 0.0;
  xArr[0] = 0.0;
  vArr[0] = 0.0;
  aArr[0] = accel(0.0, 0.0, 0.0);

  for (let i = 1; i < numPuntos; i++) {
    for (let s = 0; s < subPasos; s++) {
      const k1x = v;
      const k1v = accel(t, x, v);

      const k2x = v + 0.5 * h * k1v;
      const k2v = accel(t + 0.5 * h, x + 0.5 * h * k1x, v + 0.5 * h * k1v);

      const k3x = v + 0.5 * h * k2v;
      const k3v = accel(t + 0.5 * h, x + 0.5 * h * k2x, v + 0.5 * h * k2v);

      const k4x = v + h * k3v;
      const k4v = accel(t + h, x + h * k3x, v + h * k3v);

      x += (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
      v += (h / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
      t += h;
    }

    tArr[i] = t;
    xArr[i] = x;
    vArr[i] = v;
    aArr[i] = accel(t, x, v);
  }

  return { t: tArr, desplazamiento: xArr, velocidad: vArr, aceleracion: aArr };
}

// --- DIBUJO DEL EDIFICIO EN CANVAS 2D (BuildingCanvas) ---
function dibujarEdificio(dispActual, estadoColapso, faseColapso) {
  const canvas = dom.buildingCanvas;
  const dpr = window.devicePixelRatio || 1;
  const rect = canvas.getBoundingClientRect();
  if (rect.width === 0 || rect.height === 0) return;

  if (canvas.width !== Math.round(rect.width * dpr) || canvas.height !== Math.round(rect.height * dpr)) {
    canvas.width = Math.round(rect.width * dpr);
    canvas.height = Math.round(rect.height * dpr);
  }

  const ctx = canvas.getContext("2d");
  ctx.save();
  ctx.scale(dpr, dpr);

  const width = rect.width;
  const height = rect.height;

  // Fondo interno estilo panel de control de emergencia
  ctx.fillStyle = "#120806";
  ctx.fillRect(0, 0, width, height);

  // Suelo base firme
  const sueloY = height - 35;
  ctx.fillStyle = "#29150c";
  ctx.strokeStyle = "#ea580c";
  ctx.lineWidth = 2;
  ctx.fillRect(20, sueloY, width - 40, 14);
  ctx.strokeRect(20, sueloY, width - 40, 14);

  const anchoEdificio = Math.min(260, width - 80);
  const baseX = Math.floor(width / 2 - anchoEdificio / 2);
  const baseY = sueloY - 6;
  const pisos = 4;
  const alturaPiso = 60;

  if (estadoColapso && faseColapso > 0) {
    // --- COLAPSO VERTICAL EN CAPAS APILADAS ---
    const progreso = Math.min(1.0, faseColapso / 45.0);

    for (let level = 0; level < pisos; level++) {
      const yInicial = baseY - (level + 1) * alturaPiso;
      const yFinal = sueloY - 15 - (pisos - level) * 16;
      const yActual = yInicial + (yFinal - yInicial) * Math.pow(progreso, 1.6);

      const inclinacionDeg =
        (level + 1) * 1.5 * (level % 2 === 0 ? 1 : -1) * (1.0 - progreso * 0.5);

      ctx.save();
      ctx.translate(baseX + anchoEdificio / 2, yActual + alturaPiso / 2);
      ctx.rotate((inclinacionDeg * Math.PI) / 180);

      ctx.fillStyle = progreso >= 1.0 ? "#475569" : "#7f1d1d";
      ctx.strokeStyle = "#ef4444";
      ctx.lineWidth = 2;
      ctx.fillRect(-anchoEdificio / 2, -alturaPiso / 2, anchoEdificio, alturaPiso);
      ctx.strokeRect(-anchoEdificio / 2, -alturaPiso / 2, anchoEdificio, alturaPiso);

      // Ventanas colapsadas
      ctx.fillStyle = "#0284c7";
      const wWin = Math.min(60, anchoEdificio * 0.24);
      ctx.fillRect(-anchoEdificio / 2 + 20, -alturaPiso / 2 + 8, wWin, alturaPiso - 16);
      ctx.fillRect(anchoEdificio / 2 - 20 - wWin, -alturaPiso / 2 + 8, wWin, alturaPiso - 16);

      ctx.restore();
    }
  } else {
    // --- ESTRUCTURA ESTABLE O VIBRANDO ELÁSTICAMENTE ---
    const factorEscala = 60;
    for (let level = 0; level < pisos; level++) {
      const y1 = baseY - (level + 1) * alturaPiso;
      const y2 = baseY - level * alturaPiso;
      const hPiso = y2 - y1;

      const shift = dispActual * factorEscala * ((level + 1) / pisos);
      const xl = baseX + shift;
      const xr = baseX + anchoEdificio + shift;

      const esCritico = Math.abs(dispActual) >= 0.18;
      ctx.fillStyle = esCritico ? "#7f1d1d" : "#1e293b";
      ctx.strokeStyle = esCritico ? "#ef4444" : "#f59e0b";
      ctx.lineWidth = 3;
      ctx.fillRect(xl, y1, xr - xl, hPiso);
      ctx.strokeRect(xl, y1, xr - xl, hPiso);

      // Núcleo central
      ctx.fillStyle = "#0f172a";
      ctx.strokeStyle = "#334155";
      ctx.lineWidth = 1.2;
      ctx.fillRect(xl + anchoEdificio / 2 - 30, y1, 60, hPiso);
      ctx.strokeRect(xl + anchoEdificio / 2 - 30, y1, 60, hPiso);

      // Puerta planta baja
      if (level === 0) {
        ctx.fillStyle = "#451a03";
        ctx.fillRect(xl + anchoEdificio / 2 - 18, y2 - 32, 36, 32);
      }

      // Ventanas
      ctx.fillStyle = "#0ea5e9";
      ctx.strokeStyle = "#38bdf8";
      ctx.lineWidth = 1.8;
      const wWin = Math.min(70, anchoEdificio * 0.27);
      ctx.fillRect(xl + 20, y1 + 10, wWin, hPiso - 20);
      ctx.strokeRect(xl + 20, y1 + 10, wWin, hPiso - 20);
      ctx.fillRect(xr - 20 - wWin, y1 + 10, wWin, hPiso - 20);
      ctx.strokeRect(xr - 20 - wWin, y1 + 10, wWin, hPiso - 20);

      // Columnas laterales
      ctx.fillStyle = "#64748b";
      ctx.strokeStyle = "#94a3b8";
      ctx.lineWidth = 1.2;
      ctx.fillRect(xl - 6, y1, 6, hPiso);
      ctx.strokeRect(xl - 6, y1, 6, hPiso);
      ctx.fillRect(xr, y1, 6, hPiso);
      ctx.strokeRect(xr, y1, 6, hPiso);
    }
  }

  // Etiqueta superior de estado
  let deformacionTexto = "Estado: Estructura Estable";
  let colorDeformacion = "#22c55e";

  if (estadoColapso && faseColapso > 0) {
    deformacionTexto = "¡ALERTA: COLAPSO ESTRUCTURAL TOTAL!";
    colorDeformacion = "#ef4444";
  } else if (Math.abs(dispActual) > 0.18) {
    deformacionTexto = "¡ADVERTENCIA: DEFORMACIÓN SEVERA!";
    colorDeformacion = "#f97316";
  } else if (state.t.length > 0) {
    const moderada = Math.abs(dispActual) > 0.08;
    deformacionTexto = `Deformación: ${moderada ? "MODERADA" : "ESTABLE"}`;
    colorDeformacion = moderada ? "#facc15" : "#22c55e";
  }

  ctx.fillStyle = colorDeformacion;
  ctx.font = 'bold 17px "Segoe UI", sans-serif';
  ctx.fillText(deformacionTexto, 22, 30);

  ctx.restore();
}

// --- GRÁFICAS CIENTÍFICAS EN CANVAS (REEMPLAZO DE MATPLOTLIB) ---
function dibujarGrafica({ canvas, titulo, colorTitulo, colorLinea, tFull, yFull, limiteIdx, mostrarEjeX }) {
  const dpr = window.devicePixelRatio || 1;
  const rect = canvas.getBoundingClientRect();
  if (rect.width === 0 || rect.height === 0) return;

  if (canvas.width !== Math.round(rect.width * dpr) || canvas.height !== Math.round(rect.height * dpr)) {
    canvas.width = Math.round(rect.width * dpr);
    canvas.height = Math.round(rect.height * dpr);
  }

  const ctx = canvas.getContext("2d");
  ctx.save();
  ctx.scale(dpr, dpr);

  const w = rect.width;
  const h = rect.height;

  // Fondo
  ctx.fillStyle = "#1a0c0a";
  ctx.fillRect(0, 0, w, h);

  const padLeft = 52;
  const padRight = 14;
  const padTop = 24;
  const padBottom = mostrarEjeX ? 30 : 18;

  const plotW = Math.max(10, w - padLeft - padRight);
  const plotH = Math.max(10, h - padTop - padBottom);

  // Área interna
  ctx.fillStyle = "#120806";
  ctx.fillRect(padLeft, padTop, plotW, plotH);

  // Título
  ctx.fillStyle = colorTitulo;
  ctx.font = 'bold 13px "Segoe UI", sans-serif';
  ctx.textAlign = "center";
  ctx.fillText(titulo, padLeft + plotW / 2, 16);

  // Rango de ejes
  const maxT = tFull.length > 0 ? tFull[tFull.length - 1] : state.duracion;
  let minY = -1;
  let maxY = 1;
  if (yFull.length > 0) {
    let lo = Infinity;
    let hi = -Infinity;
    for (let i = 0; i < yFull.length; i++) {
      if (yFull[i] < lo) lo = yFull[i];
      if (yFull[i] > hi) hi = yFull[i];
    }
    const margen = Math.max((hi - lo) * 0.15, 0.05);
    minY = lo - margen;
    maxY = hi + margen;
  }

  // Cuadrícula punteada y etiquetas Y
  ctx.strokeStyle = "rgba(124, 45, 18, 0.45)";
  ctx.lineWidth = 1;
  ctx.setLineDash([4, 4]);
  ctx.fillStyle = "#fdba74";
  ctx.font = '10.5px "Segoe UI", sans-serif';
  ctx.textAlign = "right";

  const yTicks = 4;
  for (let i = 0; i <= yTicks; i++) {
    const frac = i / yTicks;
    const py = padTop + plotH - frac * plotH;
    const val = minY + frac * (maxY - minY);

    ctx.beginPath();
    ctx.moveTo(padLeft, py);
    ctx.lineTo(padLeft + plotW, py);
    ctx.stroke();

    ctx.fillText(val.toFixed(2), padLeft - 6, py + 3.5);
  }

  // Cuadrícula vertical y etiquetas X
  ctx.textAlign = "center";
  const xTicks = 5;
  for (let i = 0; i <= xTicks; i++) {
    const frac = i / xTicks;
    const px = padLeft + frac * plotW;
    const valT = frac * maxT;

    ctx.beginPath();
    ctx.moveTo(px, padTop);
    ctx.lineTo(px, padTop + plotH);
    ctx.stroke();

    ctx.fillText(valT.toFixed(0), px, padTop + plotH + 12);
  }

  ctx.setLineDash([]);

  // Borde del área de ploteo
  ctx.strokeStyle = "#7c2d12";
  ctx.lineWidth = 1.2;
  ctx.strokeRect(padLeft, padTop, plotW, plotH);

  if (mostrarEjeX) {
    ctx.fillStyle = "#fdba74";
    ctx.font = '11px "Segoe UI", sans-serif';
    ctx.fillText("Tiempo (s)", padLeft + plotW / 2, h - 4);
  }

  // Curva de datos hasta frameIdx
  if (tFull.length > 1 && limiteIdx > 0) {
    const end = Math.min(limiteIdx, tFull.length);
    ctx.strokeStyle = colorLinea;
    ctx.lineWidth = 1.9;
    ctx.beginPath();

    for (let i = 0; i < end; i++) {
      const px = padLeft + (tFull[i] / maxT) * plotW;
      const normY = (yFull[i] - minY) / (maxY - minY);
      const py = padTop + plotH - normY * plotH;
      if (i === 0) ctx.moveTo(px, py);
      else ctx.lineTo(px, py);
    }
    ctx.stroke();
  }

  ctx.restore();
}

function renderizarTodasLasGraficas(limiteIdx) {
  dibujarGrafica({
    canvas: dom.chartDisp,
    titulo: "Desplazamiento x(t) vs Tiempo",
    colorTitulo: "#38bdf8",
    colorLinea: "#38bdf8",
    tFull: state.t,
    yFull: state.desplazamiento,
    limiteIdx,
    mostrarEjeX: false,
  });

  dibujarGrafica({
    canvas: dom.chartVel,
    titulo: "Velocidad x'(t) vs Tiempo",
    colorTitulo: "#4ade80",
    colorLinea: "#4ade80",
    tFull: state.t,
    yFull: state.velocidad,
    limiteIdx,
    mostrarEjeX: false,
  });

  dibujarGrafica({
    canvas: dom.chartAcc,
    titulo: "Aceleración x''(t) vs Tiempo",
    colorTitulo: "#f87171",
    colorLinea: "#f87171",
    tFull: state.t,
    yFull: state.aceleracion,
    limiteIdx,
    mostrarEjeX: true,
  });
}

// --- EJECUCIÓN DE LA SIMULACIÓN ---
function ejecutarSimulacion() {
  if (state.timerId !== null) {
    clearInterval(state.timerId);
    state.timerId = null;
  }

  const m = parseFloat(dom.entryM.value);
  const k = parseFloat(dom.entryK.value);
  const c = parseFloat(dom.entryC.value);
  const duracion = parseFloat(dom.entryDur.value);
  const tipoSismo = dom.comboSismo.value;

  if (
    Number.isNaN(m) ||
    Number.isNaN(k) ||
    Number.isNaN(c) ||
    Number.isNaN(duracion) ||
    m <= 0 ||
    duracion <= 0
  ) {
    mostrarError("Ingrese valores numéricos válidos.");
    return;
  }

  const sol = resolverEDO({ m, k, c, duracion, tipoSismo });
  state.t = sol.t;
  state.desplazamiento = sol.desplazamiento;
  state.velocidad = sol.velocidad;
  state.aceleracion = sol.aceleracion;
  state.duracion = duracion;

  const maxDisp = Math.max(...state.desplazamiento.map(Math.abs));
  const maxVel = Math.max(...state.velocidad.map(Math.abs));
  const maxAcc = Math.max(...state.aceleracion.map(Math.abs));

  dom.lblMaxDisp.textContent = `${maxDisp.toFixed(2)} m`;
  dom.lblMaxVel.textContent = `${maxVel.toFixed(2)} m/s`;
  dom.lblMaxAcc.textContent = `${maxAcc.toFixed(2)} m/s²`;

  state.colapsoInevitable =
    (tipoSismo === "severo" || tipoSismo === "artificial" || tipoSismo === "externo") &&
    maxDisp > 0.22;

  if (state.colapsoInevitable) {
    dom.lblEstadoEst.innerHTML = "ESTADO ESTRUCTURAL:<br />¡COLAPSO ESTRUCTURAL TOTAL!";
    dom.lblEstadoEst.style.color = "#ef4444";
  } else if (maxDisp > 0.15) {
    dom.lblEstadoEst.innerHTML = "ESTADO ESTRUCTURAL:<br />DAÑO ESTRUCTURAL EXTREMO (CRÍTICO)";
    dom.lblEstadoEst.style.color = "#f97316";
  } else {
    dom.lblEstadoEst.innerHTML = "ESTADO ESTRUCTURAL:<br />RANGO ESTABLE / SEGURO";
    dom.lblEstadoEst.style.color = "#4ade80";
  }

  state.frameIdx = 0;
  state.faseColapso = 0;

  state.timerId = setInterval(() => {
    if (state.frameIdx < state.t.length) {
      const idx = state.frameIdx;
      renderizarTodasLasGraficas(idx + 1);

      const dispActual = state.desplazamiento[idx];
      const esUltimoTramo = idx >= state.t.length - 25 && state.colapsoInevitable;

      if (esUltimoTramo) {
        state.faseColapso += 2;
      } else {
        state.faseColapso = 0;
      }

      dibujarEdificio(dispActual, state.colapsoInevitable, state.faseColapso);
      const tActual = state.t[idx].toFixed(1);
      const tTotal = state.t[state.t.length - 1].toFixed(1);
      dom.lblTiempo.textContent = `Simulación activa: ${tActual}s / ${tTotal}s`;

      state.frameIdx += 1;
    } else {
      clearInterval(state.timerId);
      state.timerId = null;
      const tTotal = state.t[state.t.length - 1].toFixed(1);
      if (state.colapsoInevitable) {
        dom.lblTiempo.textContent = `Simulación finalizada: ¡ESTRUCTURA COLAPSADA! (${tTotal}s)`;
      } else {
        dom.lblTiempo.textContent = `Simulación finalizada - SEGURO (${tTotal}s)`;
      }
    }
  }, 45);
}

dom.btnSimular.addEventListener("click", ejecutarSimulacion);

// Redibujo responsivo al redimensionar la ventana
window.addEventListener("resize", () => {
  const idx = state.t.length === 0 ? 0 : Math.min(state.frameIdx, state.t.length - 1);
  const disp = state.t.length === 0 ? 0 : state.desplazamiento[idx];
  dibujarEdificio(disp, state.colapsoInevitable, state.faseColapso);
  renderizarTodasLasGraficas(state.t.length === 0 ? 0 : idx + 1);
});

// Render inicial en reposo al cargar la página
window.addEventListener("DOMContentLoaded", () => {
  dibujarEdificio(0.0, false, 0);
  renderizarTodasLasGraficas(0);
});
