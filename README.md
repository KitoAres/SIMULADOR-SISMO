# UNIFRANZ - Simulador de Respuesta Estructural Sísmica (HTML, CSS y JS)

Versión web pura (100% estática en HTML5, CSS3 y JavaScript) idéntica al simulador de escritorio en Python/PyQt6, lista para alojarse gratis en **GitHub Pages** sin necesidad de compilación ni servidores externos.

## Características incluidas

- **Solver numérico Runge-Kutta de 4to orden (RK4)** en JavaScript puro que resuelve la EDO $m x''(t) + c x'(t) + k x(t) = F(t)$.
- **Interfaz industrial oscura UNIFRANZ** con los 3 paneles sincronizados:
  1. Parámetros de entrada ($m$, $k$, $c$, duración) con sliders sincronizados, selector de sismo y carga real de registros externos (`.csv` / `.txt`).
  2. Visualización 2D animada del edificio de 4 pisos con deformación lateral y colapso vertical en capas apiladas.
  3. Panel de resultados máximos ($x_{\max}$, $v_{\max}$, $a_{\max}$), diagnóstico estructural y las 3 gráficas en tiempo real ($x(t)$, $x'(t)$ y $x''(t)$).

## Cómo publicarlo en GitHub Pages

1. Crea un repositorio nuevo y público en [GitHub](https://github.com/new).
2. Sube `index.html`, `styles.css`, `app.js` y la carpeta `assets/` a la rama `main`.
   *(Si tienes tus imágenes `edificios.png` y `falla.png`, colócalas dentro de `assets/images/`).*
3. Entra a **Settings → Pages** en tu repositorio.
4. En **Build and deployment → Source**, elige **Deploy from a branch**, selecciona la rama **`main`** y la carpeta **`/ (root)`**, y haz clic en **Save**.
5. En ~1 minuto tu página estará publicada en `https://tu-usuario.github.io/nombre-del-repo/`.
