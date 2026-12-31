## v0.4.0

### PosterMaker portado a Blood + app de escritorio nativa

- **Nuevo backend en Blood puro** (`blood/`): CLI, servidor web y biblioteca de generación (cuadrícula, papeles, márgenes, solapamientos, color, PDF, ZIP, calibración y vista previa) sin Python, Pillow, Flask ni img2pdf.
- **Interfaz web Blood** sirviendo los mismos recursos estáticos de la versión Python, con la misma API HTTP y soporte de lotes.
- **App nativa de escritorio con `pkg/ui`**:
  - Tema claro cálido por defecto (y modo oscuro opcional) fiel a la web.
  - Selector de archivos del sistema (zenity) con explorador integrado como alternativa.
  - Barra de lote con miniaturas numeradas, botón de quitar y añadir imágenes.
  - Controles de tamaño, orientación, papel, color, resolución, márgenes, solapamiento, marcas, numeración y plano de montaje como en la web.
  - Vista previa con cuadrícula de corte, resumen en tiempo real, generación individual/lote/ZIP y hoja de calibración.

### Binarios independientes y ligeros

- **`postermaker-blood`** (CLI + web): paquete Blood separado sin dependencias de `pkg/ui`, Wayland, X11 ni wgpu-native. Solo requiere glibc/libm.
- **`postermaker-gui`**: app nativa con `libwgpu_native.so` incluida y ruta relativa (`$ORIGIN/../lib`), portable al extraer el `.tar.zst`.
- **AppImage** para la app nativa Linux con el runtime y `libwgpu_native.so` incluidos.
- Se mantiene el **binario portable Python** (`postermaker-linux-x86_64.tar.gz`) como asset de compatibilidad y para el actualizador.

### Actualizador

- El actualizador Python ahora selecciona explícitamente el asset portable Linux de Python e ignora los binarios Blood añadidos a la release.

### Verificación

- Pruebas Python (`pytest`) y pruebas Blood (`blood test`, 19 pruebas) pasando.
- `blood check .` y compilación release de ambos binarios Blood.
- Artefactos Linux empaquetados con checksums SHA-256.

### Instalación rápida (Linux)

```bash
tar --zstd -xf postermaker-gui-linux-x86_64.tar.zst
cd postermaker-gui-linux-x86_64
./install.sh
```

```bash
tar --zstd -xf postermaker-blood-linux-x86_64.tar.zst
cd postermaker-blood-linux-x86_64
./install.sh
```

La app nativa requiere un escritorio Linux con Wayland o X11, FreeType, HarfBuzz, Fontconfig, xkbcommon y un driver Vulkan.
