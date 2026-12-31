# PosterMaker · versión Blood

Puerto paralelo de **PosterMaker** al lenguaje [Blood](https://github.com/anomalyco/blood), dentro de `blood/`. La versión original en Python permanece intacta en la raíz del repositorio.

El objetivo es ofrecer el mismo flujo de trabajo (CLI + interfaz web) en un único binario nativo, sin Python, Pillow, Flask ni img2pdf, usando las librerías Blood `image`, `zip`, `pdf` y `http`.

## Requisitos

* Blood `0.0.28` o compatible (`export PATH="$HOME/.blood/bin:$PATH"`).
* Clang 16+ para compilar (Clang 19+ para la app nativa `pkg/ui`).
* Para el servidor web no se necesita TLS ni configuración adicional: escucha en HTTP local.
* Para la **app de escritorio nativa** en Linux: `wgpu-native` v29 (`libwgpu_native.so`), Wayland/XCB, xkbcommon, FreeType, HarfBuzz, Fontconfig y un driver Vulkan. En este proyecto `vendor/ui` incluye los encabezados `webgpu/` y se usa un wrapper de clang vía `BLOOD_CC`:
  ```sh
  export BLOOD_CC="$HOME/.local/bin/wgpu-clang"
  ```
  El wrapper solo añade `-DUI_LINUX_HAS_WGPU=1`, `-L$HOME/.local/wgpu-native/lib` y el `rpath`; los headers están vendorizados para cumplir el confinamiento de paquetes externos de Blood.

## Compilar, probar y ejecutar

```bash
cd blood
blood test
blood check .
blood lint .
blood build --release postermaker.main -o postermaker-blood        # CLI + servidor web (sin pkg/ui)
blood build --release postermaker_gui.main -o postermaker-gui      # app nativa de escritorio
```

Ejecutar el binario:

```bash
# Sin argumentos inicia la interfaz web en http://127.0.0.1:8000
./postermaker-blood

# O explícitamente:
./postermaker-blood --web --port 8000
```

La interfaz web sirve los archivos de `blood/static/` (los mismos de la versión Python). El binario busca `blood/static`, `static` o `../postermaker/static` según el directorio actual; también se puede indicar `POSTERMAKER_STATIC=/ruta/a/static`.

## App nativa de escritorio (Blood + pkg/ui)

La app nativa usa `pkg/ui` y `ui.app`, se ejecuta en una ventana GPU (Wayland/X11 en Linux) y llama directamente al backend Blood, sin navegador ni servidor HTTP:

```bash
./postermaker-gui                    # abre la ventana (empieza en ~/Pictures)
./postermaker-gui foto.jpg otra.png  # abre con imágenes precargadas
./postermaker-gui --dark             # inicia con el tema oscuro
./postermaker-gui --screenshot ventana.png [imagen...]  # captura headless para pruebas
```

Incluye:

* Selector de archivos del sistema (GTK/zenity, selección múltiple de JPG/PNG/WebP) con el explorador integrado como alternativa si `zenity` no está disponible.
* Vista previa de la imagen sobre lienzo cálido con la cuadrícula de corte superpuesta, leyenda y actualización en vivo al cambiar los ajustes.
* Barra de lote como en la web: pill con el número de imágenes, sugerencia, tira horizontal de miniaturas numeradas con botón de quitar, miniatura activa resaltada y baldosa «+ Añadir».
* Selector de tamaño como en la web: segmentado «Definir ancho / Definir alto» y lista desplegable de 1 a 10 hojas.
* Orientación con iconos (Vertical / Horizontal) en segmentado y tamaño de papel en lista desplegable con medidas en mm; resolución también en desplegable.
* Aire vertical y jerarquía de controles ajustados al formulario web.
* Controles nativos para ancho/alto de hojas, papel, orientación, color, DPI, margen, solapamiento, marcas de corte, numeración, plano de montaje y modo lote separado en ZIP.
* Resumen en tiempo real del tamaño final, hojas y resolución.
* Generación de PDF individual o por lotes (combinado o ZIP separado) y hoja de calibración.
* Botones para abrir la carpeta de salida o el archivo generado con `xdg-open`.
* Tema claro cálido por defecto, con la misma paleta editorial de la web (papel crema, acento naranja, cabeceras serif y tarjeta de resumen oscura). Tema oscuro opcional con botón tipo píldora visible en la cabecera («Tema oscuro»/«Tema claro») o `--dark` al iniciar.
* Diálogo y textos con acentos y tipografía nativa (HarfBuzz/FreeType).

La salida se guarda en `POSTERMAKER_OUTPUT` o, si no está definido, en `~/Documentos` (o `/tmp/postermaker-blood`). Se incluye un lanzador `postermaker-gui.desktop` para copiar a `~/.local/share/applications/`.

Notas de la app nativa: la generación se ejecuta en el hilo de la interfaz (en imágenes muy grandes la ventana puede tardar unos segundos en volver a responder), no hay arrastrar y soltar archivos (se usa el selector del sistema) y el botón «Abrir» requiere `xdg-open`.

## Uso de la CLI

```bash
./postermaker-blood foto.jpg \
  --pages-wide 4 \
  --paper carta \
  --orientation portrait \
  --color color \
  --margin 3 \
  --overlap 4 \
  --marks \
  --labels \
  --guide \
  --zip piezas.zip \
  -o mural.pdf
```

Opciones soportadas:

| Opción | Descripción |
| --- | --- |
| `image...` | Una o varias imágenes JPG, PNG o WebP. |
| `-o, --output` | PDF de salida, ZIP o directorio (según el modo). |
| `--separate` | En lote, genera un PDF independiente por imagen (o un ZIP si la salida termina en `.zip`). |
| `--pages-wide N` | Hojas de ancho (1–10; por defecto 3). |
| `--pages-high N` | Hojas de alto (1–10). |
| `--paper PAPEL` | `carta`/`letter`, `a4`, `a3`, `a5`, `oficio`/`legal`, `tabloide`/`tabloid`. |
| `--orientation TIPO` | `portrait` o `landscape`. |
| `--color MODO` | `color`, `grayscale` o `monochrome`. |
| `--margin MM` / `--margin-top/right/bottom/left` | Márgenes en mm (3 mm por defecto). |
| `--overlap MM` | Solapamiento entre hojas (0–25 mm). |
| `--dpi N` | Resolución de salida (72–600; 300 por defecto). |
| `--marks` / `--labels` | Marcas de corte y numeración de hojas. |
| `--guide` / `--skip-guide` | Incluye u omite la hoja de guía de montaje. |
| `--tiles DIR` | Guarda cada hoja como JPEG. |
| `--zip ARCHIVO.zip` | Guarda las piezas en un ZIP con instrucciones. |
| `--preview PNG` | Vista previa con líneas de corte. |
| `--calibration PAPEL` | Genera la hoja de calibración de impresora. |
| `--web`, `--server` | Inicia el servidor web. |
| `--host`, `--port` | Dirección y puerto del servidor (también `HOST`/`POSTERMAKER_HOST`, `PORT`/`POSTERMAKER_PORT`). |
| `--version`, `--help` | Versión y ayuda. |

## Uso de la interfaz web

```bash
./postermaker-blood --web --port 8000
# Abrir http://127.0.0.1:8000
```

Rutas de la API equivalentes a la versión Python:

* `GET /` y `GET /static/*` — interfaz web.
* `GET /api/health`, `GET /api/config`.
* `POST /api/generate` — generación individual o por lotes (`multipart/form-data`).
* `GET /api/download/{id}`, `/zip`, `/file/{filename}` y `GET /api/preview/{id}`.
* `GET /api/calibration?paper=a4`.
* `POST /api/heartbeat`, `/api/tab-closed`, `/api/shutdown`.
* `GET /api/update/status`, `POST /api/update/check`, `POST /api/update/apply` (deshabilitadas en esta versión).

Los trabajos se guardan bajo `POSTERMAKER_OUTPUT` (por defecto `/tmp/postermaker-blood`).

## Estructura

| Archivo | Responsabilidad |
| --- | --- |
| `paper.blood` | Tamaños de papel, orientaciones y márgenes. |
| `grid.blood` | Cálculo de cuadrícula, recortes y solapamientos. |
| `image_ops.blood` | Decodificación, aplanado alfa, recorte centrado y modos de color. |
| `render.blood` | Renderizado de hojas JPEG, marcas, etiquetas, vista previa y guía. |
| `calibration.blood` | Hoja de calibración imprimible. |
| `pdf_writer.blood` | Escritor PDF multipágina con JPEG embebido y tamaño exacto. |
| `zip_util.blood` / `pipeline.blood` | Lotes, PDF combinado/separado y ZIP. |
| `main.blood` | CLI. |
| `web.blood` / `web_parse.blood` | Servidor HTTP y parser multipart. |
| `text_draw.blood` | Primitivas de dibujo y fuente bitmap 5×7 (sin dependencias de fuentes del sistema). |
| `core_tests.blood` | Pruebas de cuadrícula, colores, PDF, ZIP, multipart, pipeline y calibración. |
| `gui/gui.blood` / `gui/gui_tests.blood` | App nativa `pkg/ui` (ventana, vista previa, ajustes, selector de archivos, generación, calibración) y sus pruebas. |
| `gui/package.blood` | Paquete Blood independiente de la app nativa (depende del backend y de `ui`). |
| `workspace.blood` / `vendor/` | Workspace local para compilar `pkg/ui` con `wgpu-native` sin el confinamiento de headers de paquetes externos. |

## Empaquetado de release

Desde la raíz del repositorio:

```bash
./scripts/build_blood_release.sh
```

Genera en `dist/` el binario Python legacy, los `.tar.zst` de CLI/web y GUI (con `libwgpu_native.so` y `rpath` relativo), la AppImage y `SHA256SUMS.txt`. Los workflows `.github/workflows/ci.yml` y `release.yml` automatizan las pruebas/builds y la publicación de assets al crear un tag `vX.Y.Z`.

## Diferencias conocidas respecto a la versión Python

* El texto de marcas, etiquetas, guía y calibración usa una fuente bitmap 5×7 en mayúsculas y sin acentos (en lugar de DejaVu/Pillow).
* No se aplica la rotación EXIF de la imagen de origen; la imagen se decodifica tal cual (`pkg/image`).
* La comprobación y aplicación automática de actualizaciones está deshabilitada.
* `--install`/`--uninstall` solo muestran instrucciones; no se instala el servicio systemd ni el lanzador de escritorio.
* `--web` no abre el navegador automáticamente ni aplica el apagado por inactividad; el endpoint `/api/shutdown` responde correctamente pero no finaliza el proceso.
* El título del PDF se guarda como `PosterMaker` (metadato ASCII) en lugar del título con dimensiones y acentos.

El resto del flujo (cuadrícula, papeles, márgenes, solapamientos, modos de color, guía, calibración, ZIP, vista previa, lotes y API web) está implementado en Blood puro y verificado con `blood test`.
