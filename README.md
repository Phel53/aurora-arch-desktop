# Aurora Arch Desktop — Dynamic Spotify-Reactive GNOME Rice for Arch Linux

> **[Leer en Español (README.es.md)](./README.es.md)**

A clean, dark-glass **GNOME Shell (Wayland)** desktop setup crafted specifically for **Arch Linux** (and Arch-based distros like EndeavourOS or CachyOS) — featuring an animated video wallpaper, a custom transparent top bar with a built-in MPRIS music controller, pinned interactive desktop terminals, a real-time Cava audio visualizer, and synchronized Spotify lyrics.

**The core feature:** every time the song changes in Spotify, the desktop extracts the most vibrant color from the album artwork and **dynamically re-themes the entire workspace in real time** — GNOME Shell popovers/calendar/quick settings, both pinned Alacritty widgets, Antigravity CLI, GNOME Terminal (if installed), the lyrics overlay, and the 60 FPS audio visualizer.

<!--
Uncomment once you place your screenshots & GIF inside assets/:
![Desktop Overview](assets/desktop-overview.png)
![Dynamic Theme Demo](assets/dynamic-theme-demo.gif)
-->

---

## Features at a Glance

| Layer | Component | What it does |
| --- | --- | --- |
| **Live Wallpaper** | **Hidamari** (Flatpak) | Plays a looping MP4 wallpaper on the desktop layer + generates a blurred static fallback for GNOME Overview. |
| **Top Bar & Glass UI** | **`aurora-bar@phel`** (custom GNOME 48–51 extension) | Transparent, pill-free top bar, centered MPRIS music controller with dark-glass card, and live song-colored popovers/calendar/quick settings. |
| **Color Engine & Lyrics** | [`scripts/spotify_widget/widget.py`](scripts/spotify_widget/widget.py) | Transparent PyQt5 overlay (bottom-right) fetching synced LRC lyrics from **LRCLIB**, extracting the album cover accent color, and pushing a harmonized HSV palette to Alacritty, `aurora-bar@phel`, Antigravity CLI, and GNOME Terminal. |
| **Audio Visualizer** | [`scripts/spotify_widget/visualizer.py`](scripts/spotify_widget/visualizer.py) | Transparent 60 FPS PyQt5 spectrum bar widget powered by **Cava** (`extra` repo, `raw` ASCII output via PipeWire/PulseAudio), auto-positioned above the lyrics and tinted with Spotify's cover color. |
| **Pinned AI / CLI Widget** | [`scripts/antigravity_widget.sh`](scripts/antigravity_widget.sh) | Frameless translucent **Alacritty** window pinned to the **top-left half** of the desktop (above Hidamari, below apps, hidden from dock/Alt+Tab) running **Antigravity CLI (`agy`)** supervised by `systemd --user`. |
| **Pinned Desktop Terminal** | [`scripts/terminal_widget.sh`](scripts/terminal_widget.sh) | Frameless translucent **Alacritty** interactive **Zsh** terminal pinned to the **bottom-left half** of the desktop, supervised by `systemd --user`. |
| **Lock Screen** | **CustomizeClockOnLockScreen** | Custom lock screen clock styling over your chosen lock wallpaper. |
| **Arch Extras** | `qt5ct` (`darker.conf`), `environment.d`, `fastfetch`, `GRUB GreyFocus` | Native Arch dark Qt5 theming on Wayland, clean system summary, and optional dark GRUB boot menu. |

---

## How the Reactive Color Pipeline Works

```mermaid
flowchart LR
    SP["Spotify (MPRIS)"] -->|playerctl metadata & artUrl| W["widget.py (PyQt5 Lyrics + Color Engine)"]
    SP -->|MPRIS D-Bus| MP["aurora-bar@phel (Music Pill)"]
    SP -->|mpris:artUrl| VIS["visualizer.py (PyQt5 + Cava 60 FPS)"]
    W -->|atomic write| AL["alacritty_colors.toml"]
    W -->|atomic write| TH["spotify_theme.json"]
    W -->|dconf load (optional)| GT["GNOME Terminal Profile"]
    AL -->|live_config_reload| T1["Top-Left Widget (Alacritty + agy)"]
    AL -->|live_config_reload| T2["Bottom-Left Widget (Alacritty + zsh)"]
    TH -->|Gio.FileMonitor| TM["aurora-bar@phel (ThemeManager CSS)"]
    TH -->|copied theme| AGY["Antigravity CLI Theme"]
```

---

## Quick Start (Arch Linux)

### 1. Clone & run the automated Arch installer

`install.sh` automatically installs official `extra` packages via `pacman`, detects your AUR helper (`paru` or `yay`) for **Spotify** (falling back to official `spotify-launcher` if no AUR helper is installed), and installs **Hidamari** + **Extension Manager** via Flatpak:

```bash
git clone https://github.com/Phel53/aurora-arch-desktop.git
cd aurora-arch-desktop
chmod +x install.sh uninstall.sh

# Full Arch setup (pacman + AUR/spotify-launcher + Flatpak Hidamari + GNOME dconf + qt5ct/fastfetch):
./install.sh --apply-dconf --extras

# Core install only (no dconf/extras changes):
# ./install.sh

# Skip package installation if you already installed dependencies manually:
# ./install.sh --no-deps --apply-dconf --extras
```

Useful installer options:
- `--spotify auto|aur|pacman|flatpak|none` — pick how Spotify is installed (`auto` prefers AUR `spotify` with `paru`/`yay`, otherwise official `spotify-launcher`).
- `-y` / `--yes` — non-interactive (`--noconfirm` for `pacman`/AUR helper).
- `--no-flatpak` — skip Flathub/Hidamari Flatpak setup.

### 2. Log out and log back in

Because GNOME runs on **Wayland**, log out and log back in so GNOME Shell discovers `aurora-bar@phel`, loads `~/.config/environment.d/aurora-qt5ct.conf`, and launches all autostart entries. If the top bar extension is not yet active, enable it with:

```bash
gnome-extensions enable aurora-bar@phel
```

Then open **Hidamari**, pick any looping `.mp4` wallpaper, and play a song on **Spotify**.

---

## Documentation

Complete Arch Linux guides and widget development tutorials are available in **English** and **Spanish**:

| Guide | English | Español |
| --- | --- | --- |
| **Step-by-Step Arch Installation** (`pacman`, AUR, Flatpak, PipeWire, Zsh, GNOME) | [01-installation.md](docs/en/01-installation.md) | [01-instalacion.md](docs/es/01-instalacion.md) |
| **System Architecture** (desktop layering, reactive color pipeline, XWayland trick) | [02-architecture.md](docs/en/02-architecture.md) | [02-arquitectura.md](docs/es/02-arquitectura.md) |
| **Widget & Extension Development Guide** (build every widget from scratch!) | [03-widget-development.md](docs/en/03-widget-development.md) | [03-desarrollo-widgets.md](docs/es/03-desarrollo-widgets.md) |
| **Extras, Lock Screen, Qt5ct Wayland, GRUB & Troubleshooting** | [04-extras-and-grub.md](docs/en/04-extras-and-grub.md) | [04-extras-y-grub.md](docs/es/04-extras-y-grub.md) |

---

## Repository Structure

```text
aurora-arch-desktop/
├── install.sh                       # Automated Arch installer (pacman + paru/yay + Flatpak)
├── uninstall.sh                     # Clean uninstaller
├── assets/                          # Screenshots & demo GIFs (see assets/README.md)
├── extensions/
│   └── aurora-bar@phel/             # GNOME Shell 48–51 transparent bar + MPRIS + dynamic CSS
├── scripts/
│   ├── antigravity_widget.sh        # Top-left pinned Alacritty + Antigravity CLI widget
│   ├── antigravity_widget_loop.sh
│   ├── terminal_widget.sh           # Bottom-left pinned Alacritty + interactive Zsh widget
│   └── spotify_widget/
│       ├── widget.py                # PyQt5 synced lyrics + album-art dynamic color engine
│       ├── visualizer.py            # PyQt5 + Cava 60 FPS audio visualizer
│       ├── alacritty_colors.toml
│       ├── spotify_theme.json
│       └── agy_widget_settings.json
├── config/
│   ├── autostart/                   # .desktop autostart templates
│   ├── environment.d/               # Wayland session QT_QPA_PLATFORMTHEME=qt5ct
│   ├── systemd/                     # systemd --user services (Restart=always)
│   ├── gnome/                       # Arch GNOME dconf settings (adw-gtk3-dark, Adwaita)
│   ├── hidamari/                    # Example Hidamari config.json
│   ├── qt5ct/                       # Dark Qt5 Fusion styling (darker.conf)
│   └── fastfetch/                   # Fastfetch module configuration
└── docs/
    ├── en/                          # Full English documentation
    └── es/                          # Full Spanish documentation
```

---

## Uninstall

```bash
./uninstall.sh
```

---

## License

Released under the [MIT License](LICENSE).
