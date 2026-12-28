# 01 — Step-by-Step Installation Guide for Arch Linux

This guide explains how to set up **Aurora Arch Desktop** on a fresh or existing **Arch Linux + GNOME** installation (also compatible with EndeavourOS, CachyOS, and other Arch derivatives).

---

## 1. Prerequisites & Base Environment

- **Operating System:** Up-to-date Arch Linux (`sudo pacman -Syu`).
- **Desktop Environment:** **GNOME Shell 48, 49, 50, or 51** on **Wayland** (`gnome` + `gdm`, with `xorg-xwayland` enabled).
- **Audio Stack:** PipeWire with PulseAudio compatibility (`pipewire`, `pipewire-pulse`, `wireplumber` — default on Arch).
- **AUR Helper *(recommended)*:** `paru` or `yay` (if neither is installed, the installer falls back cleanly to the official `spotify-launcher` package in `extra`).
- **Screen Resolution:** Left widgets default to `624px` wide (tuned for `1920x1080`, customizable via `WIDGET_WIDTH`), while heights are computed dynamically from `_NET_WORKAREA`.

---

## 2. Recommended Automated Installation

`install.sh` handles official `pacman` packages, detects `paru`/`yay` for AUR, configures Flathub & Hidamari, and installs the GNOME extension, widget scripts, `systemd --user` services, and autostart entries:

```bash
git clone https://github.com/Phel53/aurora-arch-desktop.git
cd aurora-arch-desktop
chmod +x install.sh uninstall.sh

# Full recommended setup:
./install.sh --apply-dconf --extras
```

### Available `./install.sh` Flags

| Option | Behavior |
| --- | --- |
| `--apply-dconf` | Applies dark GNOME theme, `teal` accent, `adw-gtk3-dark`, `Adwaita` icons, clean dock (`favorite-apps=[]`), and enabled extensions. |
| `--extras` | Installs `qt5ct`, `fastfetch`, `dconf-editor`, `cantarell-fonts`, deploys `qt5ct.conf` (`darker.conf`), `fastfetch/config.jsonc`, and creates `~/.config/environment.d/aurora-qt5ct.conf`. |
| `--spotify auto\|aur\|pacman\|flatpak\|none` | Chooses how Spotify is installed when missing (`auto` uses AUR `spotify` with `paru`/`yay`, otherwise official `spotify-launcher`). |
| `--no-deps` | Skips `pacman`/AUR/Flatpak installation and only verifies dependencies + deploys user files. |
| `--no-flatpak` | Skips Flathub setup and Flatpak apps (Hidamari & Extension Manager). |
| `--no-start` | Deploys files without enabling `aurora-bar@phel` immediately. |
| `-y`, `--yes` | Non-interactive mode (`--noconfirm` for `pacman`/AUR helper and `-y` for Flatpak). |

---

## 3. Manual Package Installation on Arch Linux

If you prefer installing dependencies manually before running `./install.sh --no-deps`:

### Official Repositories (`extra`)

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

### Spotify (choose ONE)

1. **AUR (recommended with `paru` or `yay`):**
   ```bash
   paru -S --needed spotify
   # or with yay:
   # yay -S --needed spotify
   ```
2. **Official Arch `extra` repo (no AUR required):**
   ```bash
   sudo pacman -S --needed spotify-launcher
   ```
3. **Flatpak:**
   ```bash
   flatpak install -y flathub com.spotify.Client
   ```

Verify MPRIS works while playing a song:

```bash
playerctl -p spotify metadata --format "{{ artist }} - {{ title }} | {{ mpris:artUrl }}"
```

### Hidamari & Flatpak Utilities

```bash
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

flatpak install -y flathub \
  io.github.jeffshee.Hidamari \
  com.mattjakeman.ExtensionManager \
  io.github.realmazharhussain.GdmSettings \
  io.github.seadve.Kooha
```

> **Note on Extension Manager:** if you prefer native packages over Flatpak, `extension-manager` is also available in the AUR (`paru -S extension-manager`).

### Configure Hidamari

1. Download your looping `.mp4` live wallpaper (e.g., from [MoeWalls](https://moewalls.com/) or [MyLiveWallpapers](https://mylivewallpapers.com/)) and place it in `~/Videos/Hidamari/`.
2. Open **Hidamari**, select your video, and enable:
   - **Autostart** (runs in background with `-b`).
   - **Static Wallpaper** with `blur radius = 5` (keeps a matching blurred wallpaper in GNOME Overview).
   - **Pause when maximized** (saves CPU/GPU while working with maximized windows).
   - **Hide systray icon** to keep the top bar minimal.
3. See [`config/hidamari/config.example.json`](../../config/hidamari/config.example.json) for reference.

---

## 4. Enable Zsh Plugins on Arch Linux

On Arch Linux, `zsh-autosuggestions` and `zsh-syntax-highlighting` are installed under `/usr/share/zsh/plugins/`. Add these lines to the end of `~/.zshrc`:

```zsh
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
```

If Zsh is not yet your default shell:

```bash
chsh -s "$(which zsh)"
```

---

## 5. Install Antigravity CLI *(Optional for the Top-Left Widget)*

The top-left widget runs `agy` (Antigravity CLI) in a loop via `scripts/antigravity_widget_loop.sh`.

- If `agy` is in your `PATH` (e.g., `~/.local/bin/agy`), it launches automatically with `colorScheme: "terminal"` inheriting Spotify's dynamic colors.
- If you do **not** use `agy`, it automatically falls back to an interactive shell — or you can edit `~/.scripts/antigravity_widget_loop.sh` to run `btop`, `fastfetch`, `tmux`, or any terminal dashboard.

---

## 6. Enable Extensions & Clean Up GNOME

1. **Log out and log back in** (required on GNOME Wayland so GNOME Shell discovers new extensions and loads `~/.config/environment.d/`).
2. Enable `aurora-bar@phel`:
   ```bash
   gnome-extensions enable aurora-bar@phel
   ```
3. *(Optional)* Open **Extension Manager** and install **Customize Clock on Lock Screen** (`CustomizeClockOnLockScreen@pratap.fastmail.fm`).
4. *(Recommended)* Disable cluttering desktop/bar extensions (`dash-to-dock`, `ding`, `apps-menu`, `places-menu`) if installed:
   ```bash
   for ext in dash-to-dock@micxgx.gmail.com ding@rastersoft.com apps-menu@gnome-shell-extensions.gcampax.github.com places-menu@gnome-shell-extensions.gcampax.github.com; do
     gnome-extensions disable "$ext" 2>/dev/null || true
   done
   ```
5. When Arch rolls to a future GNOME Shell release beyond `51`, add the new major version to `"shell-version"` inside `~/.local/share/gnome-shell/extensions/aurora-bar@phel/metadata.json`.
