# 04 — Extras, Pantalla de Bloqueo, Qt5ct Wayland, GRUB y Solución de Problemas (Arch Linux)

Esta guía cubre los detalles complementarios del escritorio en **Arch Linux** (pantalla de bloqueo, apps Qt5 en Wayland con `environment.d`, GNOME Terminal dinámico, Fastfetch y tema de GRUB) y la solución a los problemas más comunes.

---

## 1. Personalización del reloj en la pantalla de bloqueo

Se utiliza la extensión de GNOME **Customize Clock on Lock Screen** (`CustomizeClockOnLockScreen@pratap.fastmail.fm`).

1. Abre **Extension Manager** → pestaña **Explorar** → busca **"Customize Clock on Lock Screen"** e instálala.
2. Configura una imagen para la pantalla de bloqueo desde **Configuración de GNOME → Apariencia** o mediante comando:
   ```bash
   gsettings set org.gnome.desktop.screensaver picture-uri "file://${HOME}/.local/share/backgrounds/tu-fondo-bloqueo.jpg"
   ```
3. Abre las preferencias de la extensión (o aplica `config/gnome/desktop-settings.dconf`) para ajustar el color del reloj y la fecha según tu fondo (por ejemplo texto negro `rgba(0, 0, 0, 1)` sobre fondos claros, o blanco/turquesa sobre fondos oscuros).

---

## 2. Colores dinámicos en GNOME Terminal *(opcional en Arch)*

Si tienes instalado `gnome-terminal` (`sudo pacman -S gnome-terminal`), `widget.py` detecta automáticamente el UUID de tu perfil predeterminado ejecutando:

```bash
gsettings get org.gnome.Terminal.ProfilesList default
```

Cada vez que cambia la canción en Spotify, aplica `background-color='#000000'`, `foreground-color`, color de cursor, selección y los 16 colores de la paleta en tiempo real con `dconf load`.

Si en Arch utilizas únicamente **Alacritty**, **GNOME Console (`kgx`)** o **Ptyxis** y no tienes `gnome-terminal`, `widget.py` omite este paso automáticamente sin mostrar errores.

---

## 3. Tema oscuro consistente en apps Qt5 sobre Wayland (`qt5ct` + `environment.d`)

En Arch Linux con GDM + GNOME Wayland, las variables de `~/.profile` a menudo no se cargan para aplicaciones lanzadas desde el lanzador gráfico. La forma recomendada por systemd/Arch es **`~/.config/environment.d/`**:

Al ejecutar `./install.sh --extras`, el instalador crea automáticamente:
- `~/.config/environment.d/aurora-qt5ct.conf` con `QT_QPA_PLATFORMTHEME=qt5ct`
- `~/.config/qt5ct/qt5ct.conf` configurado con:
  - Estilo: `Fusion`
  - Esquema de color oficial de Arch: `/usr/share/qt5ct/colors/darker.conf`
  - Iconos: `Adwaita`
  - Fuentes: `Cantarell` (interfaz) y `Fira Code` (monoespaciada)

Solo necesitas **cerrar sesión y volver a entrar** para que systemd aplique la variable a toda tu sesión GNOME.

---

## 4. Fastfetch

`./install.sh --extras` instala [`config/fastfetch/config.jsonc`](../../config/fastfetch/config.jsonc) en `~/.config/fastfetch/config.jsonc`. Ejecuta `fastfetch` en el widget de terminal inferior izquierdo para mostrar el logo de Arch Linux y un resumen limpio del sistema.

---

## 5. Opcional: Tema de menú de arranque GRUB (`GreyFocus`)

> **Nota para usuarios de Arch Linux:** esta sección aplica únicamente si usas **GRUB** como gestor de arranque. Si instalaste Arch con **`systemd-boot`** (común con `archinstall` sobre UEFI), puedes omitir este apartado.

> **Advertencia:** modificar GRUB afecta al gestor de arranque. Haz siempre una copia de respaldo de `/etc/default/grub` y verifica que la ruta del tema exista antes de regenerar `grub.cfg`.

1. Descarga el tema **GreyFocus** para GRUB (disponible en [GNOME-Look / Pling](https://www.gnome-look.org/)).
2. Extráelo en `/boot/grub/themes/GreyFocus/` verificando que exista `/boot/grub/themes/GreyFocus/theme.txt`:
   ```bash
   sudo mkdir -p /boot/grub/themes/GreyFocus
   sudo cp -r GreyFocus/* /boot/grub/themes/GreyFocus/
   ```
3. Respalda y edita `/etc/default/grub`:
   ```bash
   sudo cp /etc/default/grub /etc/default/grub.bak
   sudo nano /etc/default/grub
   ```
   Añade o actualiza:
   ```ini
   GRUB_THEME="/boot/grub/themes/GreyFocus/theme.txt"
   GRUB_TIMEOUT=5
   ```
4. Regenera la configuración de GRUB en Arch Linux:
   ```bash
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

---

## 6. Solución de problemas en Arch Linux

### `aurora-bar@phel` no aparece o indica "incompatible" tras actualizar Arch
- **Instalación nueva en Wayland:** cierra sesión y vuelve a entrar antes de ejecutar `gnome-extensions enable aurora-bar@phel`.
- **Actualización de GNOME Shell (rolling release):** revisa `gnome-shell --version`. Si Arch ya recibió una versión superior a `51`, agrega ese número al arreglo `"shell-version"` dentro de `~/.local/share/gnome-shell/extensions/aurora-bar@phel/metadata.json`.
- **Ver errores en vivo:** `journalctl -f -o cat /usr/bin/gnome-shell`.

### Los widgets de Alacritty aparecen en Alt+Tab o tapan otras ventanas
- Verifica que estén instalados `wmctrl`, `xorg-xprop` y `xorg-xwayland`:
  ```bash
  sudo pacman -S --needed wmctrl xorg-xprop xorg-xwayland
  ```
- Comprueba que Alacritty corre en XWayland (`env -u WAYLAND_DISPLAY`).
- Revisa los logs de los servicios de usuario:
  ```bash
  systemctl --user status antigravity-widget.service terminal-widget.service
  journalctl --user -u terminal-widget.service -n 50
  ```

### El widget de letras o el visualizador no se muestran
- Ambos widgets **se ocultan automáticamente si Spotify está cerrado** y aparecen en cuanto `playerctl -p spotify` detecta una sesión activa.
- Comprueba que `playerctl` ve a Spotify (`spotify` AUR, `spotify-launcher` o Flatpak):
  ```bash
  playerctl -l
  ```
- Ejecútalos desde una terminal para ver cualquier error de Python o Qt:
  ```bash
  python3 ~/.scripts/spotify_widget/widget.py
  python3 ~/.scripts/spotify_widget/visualizer.py
  ```

### El visualizador de audio aparece plano (Cava no recibe audio en Arch)
- Verifica que tengas instalado **PipeWire** con el puente PulseAudio (`pipewire`, `pipewire-pulse`, `wireplumber`) y que estén activos:
  ```bash
  systemctl --user status pipewire pipewire-pulse wireplumber
  ```
- Prueba `cava` directamente en una terminal mientras suena música para confirmar que captura la salida de audio predeterminada.

### Los colores dinámicos no cambian en `aurora-bar@phel`
- Cambia de canción en Spotify y verifica que se actualice `~/.scripts/spotify_widget/spotify_theme.json`.
- Comprueba que se esté generando `~/.cache/aurora-bar/aurora-dynamic-0.css` (o `-1.css`).
