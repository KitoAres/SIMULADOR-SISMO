# UNIFRANZ - Simulador de Respuesta Estructural Sísmica (Web / GitHub Pages)

Este repositorio contiene el simulador sísmico migrado a **Dart & Flutter** junto con un flujo automático de **GitHub Actions** (`.github/workflows/deploy.yml`) que lo compila y publica como página web en **GitHub Pages** sin necesidad de instalar nada en tu computadora.

## Pasos para publicarlo como página web en GitHub

1. Crea un repositorio nuevo y público en [GitHub](https://github.com/new) (por ejemplo: `simulador-sismico`).
2. Descomprime este `.zip` y sube **todos los archivos y carpetas** (asegúrate de incluir la carpeta oculta `.github/workflows/deploy.yml`) a la rama `main` del repositorio.
   *(Si quieres incluir tus imágenes `edificios.png` y `falla.png`, colócalas dentro de `assets/images/` antes de subir).*
3. En tu repositorio de GitHub, ve a **Settings → Pages**.
4. En **Build and deployment → Source**, selecciona **GitHub Actions**.
5. Ve a la pestaña **Actions**, espera ~2 minutos a que termine el flujo **Desplegar Simulador en GitHub Pages** y abre la URL `https://tu-usuario.github.io/simulador-sismico/`.
