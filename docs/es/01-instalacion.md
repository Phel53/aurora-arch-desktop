# 01 — Guía de Instalación Paso a Paso en Arch Linux

Esta guía explica cómo instalar y replicar todo el escritorio **Aurora Arch Desktop** en una instalación limpia o existente de **Arch Linux con GNOME** (también compatible con EndeavourOS, CachyOS y derivadas).

---

## 1. Requisitos previos y entorno base

- **Sistema operativo:** Arch Linux actualizado (`sudo pacman -Syu`).
- **Entorno de escritorio:** **GNOME Shell 48, 49, 50 o 51** sobre **Wayland** (`gnome` + `gdm`, con `xorg-xwayland` habilitado).
- **Audio:** PipeWire con capa de compatibilidad PulseAudio (`pipewire`, `pipewire-pulse`, `wireplumber` — estándar en Arch).
- **Helper de AUR *(recomendado)*:** `paru` o `yay` (si no tienes ninguno, el instalador usa automáticamente el paquete oficial `spotify-launcher` de `extra`).
- **Resolución de pantalla:** el ancho de los widgets izquierdos por defecto es `624px` (pensado para `1920x1080`, ajustable con `WIDGET_WIDTH`), y la altura se calcula automáticamente con `_NET_WORKAREA`.

---

## 2. Instalación automática recomendada

El instalador se encarga de instalar paquetes con `pacman`, detectar `paru`/`yay` para AUR, configurar Flathub e Hidamari, y desplegar la extensión, scripts, servicios `systemd --user` y autostart:

```bash
git clone https://github.com/Phel53/aurora-arch-desktop.git
cd aurora-arch-desktop
chmod +x install.sh uninstall.sh

# Instalación completa recomendada:
./install.sh --apply-dconf --extras
```

### Flags disponibles en `./install.sh`

| Opción | Qué hace |
| --- | --- |
| `--apply-dconf` | Aplica el tema oscuro de GNOME, acento `teal`, `adw-gtk3-dark`, iconos `Adwaita`, dock limpio (`favorite-apps=[]`) y extensiones activas. |
| `--extras` | Instala `qt5ct`, `fastfetch`, `dconf-editor`, `cantarell-fonts`, copia `qt5ct.conf` (`darker.conf`), `fastfetch/config.jsonc` y crea `~/.config/environment.d/aurora-qt5ct.conf`. |
| `--spotify auto\|aur\|pacman\|flatpak\|none` | Selecciona el método de instalación de Spotify si aún no está instalado (`auto` usa AUR `spotify` si hay `paru`/`yay`, si no `spotify-launcher`). |
| `--no-deps` | Omite la instalación de paquetes (`pacman`/AUR/Flatpak) y despliega únicamente los archivos del usuario. |
| `--no-flatpak` | Omite Flathub y la instalación de Hidamari / Extension Manager por Flatpak. |
| `--no-start` | Instala los archivos sin habilitar inmediatamente `aurora-bar@phel`. |
| `-y`, `--yes` | Modo no interactivo (`--noconfirm` en `pacman`/AUR y `-y` en Flatpak). |

---

## 3. Instalación manual de paquetes en Arch Linux

Si prefieres instalar las dependencias paso a paso antes de ejecutar `./install.sh --no-deps`:

### Paquetes oficiales (`extra`)

```bash
sudo pacman -S --needed \
  alacritty \
  cava \
  playerctl \
  wmctrl \
  xorg-xprop \
  xorg-xwayland \
  python \
  python-pyqt5 \
  ttf-hack \
  ttf-fira-code \
  cantarell-fonts \
  flatpak \
  dconf \
  dconf-editor \
  fastfetch \
  qt5ct \
  adw-gtk-theme \
  zsh \
  zsh-autosuggestions \
  zsh-syntax-highlighting
```

### Spotify (elige UNA opción)

1. **AUR (recomendado si usas `paru` o `yay`):**
   ```bash
   paru -S --needed spotify
   # o con yay:
   # yay -S --needed spotify
   ```
2. **Repositorio oficial de Arch `extra` (sin AUR):**
   ```bash
   sudo pacman -S --needed spotify-launcher
   ```
3. **Flatpak:**
   ```bash
   flatpak install -y flathub com.spotify.Client
   ```

Comprueba que `playerctl` detecta Spotify reproduciendo una canción:

```bash
playerctl -p spotify metadata --format "{{ artist }} - {{ title }} | {{ mpris:artUrl }}"
```

### Hidamari y utilidades Flatpak

```bash
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

flatpak install -y flathub \
  io.github.jeffshee.Hidamari \
  com.mattjakeman.ExtensionManager \
  io.github.realmazharhussain.GdmSettings \
  io.github.seadve.Kooha
```

> **Nota sobre Extension Manager:** si prefieres evitar Flatpak para esta utilidad, también existe el paquete `extension-manager` en AUR (`paru -S extension-manager`).

### Configurar Hidamari

1. Descarga el video `.mp4` en bucle que prefieras (por ejemplo de [MoeWalls](https://moewalls.com/) o [MyLiveWallpapers](https://mylivewallpapers.com/)) y guárdalo en `~/Videos/Hidamari/` (o `~/Vídeos/Hidamari/`).
2. Abre **Hidamari**, elige tu video y activa:
   - **Autostart** (se inicia en segundo plano con `-b`).
   - **Static Wallpaper** con `blur radius = 5` (mantiene un fondo desenfocado acorde al video en la Vista de Actividades).
   - **Pause when maximized** (ahorra CPU/GPU cuando trabajas con ventanas maximizadas).
   - **Ocultar icono en bandeja (systray)** para mantener limpia la barra superior.
3. Consulta la referencia en [`config/hidamari/config.example.json`](../../config/hidamari/config.example.json).

---

## 4. Activar plugins de Zsh en Arch Linux

En Arch Linux, los paquetes `zsh-autosuggestions` y `zsh-syntax-highlighting` se instalan bajo `/usr/share/zsh/plugins/`. Añade estas líneas al final de tu `~/.zshrc`:

```zsh
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
```

Y si aún no usas Zsh como shell predeterminada:

```bash
chsh -s "$(which zsh)"
```

---

## 5. Instalar Antigravity CLI *(Opcional para el widget superior izquierdo)*

El widget superior izquierdo ejecuta `agy` (Antigravity CLI) en bucle mediante `scripts/antigravity_widget_loop.sh`.

- Si tienes `agy` en tu `PATH` (por ejemplo `~/.local/bin/agy`), arrancará automáticamente con `colorScheme: "terminal"` heredando los colores dinámicos de Spotify.
- Si **no** usas `agy`, el script caerá automáticamente a una shell interactiva, o puedes editar `~/.scripts/antigravity_widget_loop.sh` para ejecutar `btop`, `fastfetch`, `tmux` o cualquier monitor de terminal.

---

## 6. Habilitar extensiones y limpiar el escritorio de GNOME

1. **Cierra sesión y vuelve a entrar** (obligatorio en GNOME Wayland para cargar extensiones recién instaladas y `~/.config/environment.d/`).
2. Activa `aurora-bar@phel`:
   ```bash
   gnome-extensions enable aurora-bar@phel
   ```
3. *(Opcional)* Desde **Extension Manager**, instala **Customize Clock on Lock Screen** (`CustomizeClockOnLockScreen@pratap.fastmail.fm`) para personalizar el reloj de la pantalla de bloqueo.
4. *(Recomendado)* Si tienes extensiones que recargan el escritorio o la barra (`dash-to-dock`, `ding`, `apps-menu`, `places-menu`), desactívalas para mantener la estética minimalista:
   ```bash
   for ext in dash-to-dock@micxgx.gmail.com ding@rastersoft.com apps-menu@gnome-shell-extensions.gcampax.github.com places-menu@gnome-shell-extensions.gcampax.github.com; do
     gnome-extensions disable "$ext" 2>/dev/null || true
   done
   ```
5. Si Arch actualiza GNOME a una versión futura superior a `51`, agrega el nuevo número mayor al arreglo `"shell-version"` dentro de `~/.local/share/gnome-shell/extensions/aurora-bar@phel/metadata.json`.
