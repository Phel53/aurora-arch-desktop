# 02 — Desktop Architecture & Reactive Pipeline

Understanding how every layer of **Aurora Arch Desktop** stacks and communicates lets you customize, debug, or extend the workspace cleanly.

---

## 1. Visual Layering (Desktop Z-Order)

From back to front, the desktop is composed of 5 distinct layers:

```text
┌──────────────────────────────────────────────────────────┐
│ Layer 5: GNOME Shell Top Bar (aurora-bar@phel)           │  Transparent, pill-free, live MPRIS controller
├──────────────────────────────────────────────────────────┤
│ Layer 4: Regular Application Windows                     │  Browser, VS Code, Spotify, etc.
├──────────────────────────────────────────────────────────┤
│ Layer 3: Transparent Floating Widgets (bottom-right)     │  visualizer.py (Cava) + widget.py (Lyrics)
├──────────────────────────────────────────────────────────┤
│ Layer 2: Desktop-Pinned Terminals (left column)          │  Alacritty (agy_widget top, terminal_widget bottom)
│          [_NET_WM_STATE_BELOW + STICKY + SKIP_TASKBAR]   │
├──────────────────────────────────────────────────────────┤
│ Layer 1: Hidamari Animated Video Wallpaper               │  Looping MP4 on the desktop layer
└──────────────────────────────────────────────────────────┘
```

Because **Layer 2** uses `wmctrl` (`below` + `sticky`), both left-side Alacritty terminals render **above** Hidamari's live wallpaper, stay visible across all workspaces, stay hidden from Alt+Tab and Activities Overview, and always stay **behind** normal apps.

---

## 2. Screen Layout (1920×1080 Reference)

```text
+----------------------------------------------------------------------+
|  Activities            [ 14:32  |  Song     | ◄ ❚❚ ► ]       Sys     |  36px Aurora Bar
+----------------------+-----------------------------------------------+
|                      |                                               |
|  agy_widget          |                                               |
|  Alacritty (XWayland)|                                               |
|  624px × (height/2)  |           Hidamari Live Wallpaper             |
|  opacity: 0.78       |              (clean center stage)             |
|                      |                                               |
+----------------------+                                               |
|                      |                        +-------------------+  |
|  terminal_widget     |                        | visualizer.py     |  |
|  Alacritty (XWayland)|                        | 480×110 (32 bars) |  |
|  624px × (height/2)  |                      +---------------------+  |
|  opacity: 0.78       |                      | widget.py (Lyrics)  |  |
|                      |                      | 520×150             |  |
+----------------------+----------------------+---------------------+--+
```

- Left column width is configurable via `WIDGET_WIDTH` (`624px` by default).
- Top and bottom half heights are computed dynamically at startup from `xprop -root _NET_WORKAREA`, automatically adapting to your top bar height and monitor resolution.
- Right-side widgets (`widget.py` and `visualizer.py`) query `QApplication.primaryScreen().availableGeometry()` to anchor to the bottom-right corner and auto-hide whenever Spotify is closed.

---

## 3. Event-Driven Reactive Color Pipeline

Instead of running heavy polling loops over GNOME config files, **`widget.py` acts as the single palette producer**, and every consumer reloads natively:

1. **Track Detection (`400ms` timer in `widget.py`):**
   - Queries `playerctl -p spotify metadata title/artist` and `position`.
   - When `artist — title` changes, spawns a background `threading.Thread` so the UI never freezes.
2. **Dominant Color Extraction (`extraer_color_portada`):**
   - Downloads the album cover (`mpris:artUrl`), rewriting legacy `open.spotify.com/image/` URLs to `i.scdn.co/image/`.
   - Downscales to `20×20` pixels and scores each pixel by `saturation × (value / 255)`, filtering out dark pixels (`v <= 60`).
   - Normalizes saturation (`<= 220`) and brightness (`>= 225`) for high contrast on dark backgrounds (falling back to `#FFFFFF` on monochrome covers with `s < 35`).
3. **Harmonized HSV Palette (`generar_paleta_dinamica`):**
   - Derives 20 coordinated color tokens (`accent`, `fg`, `agent_fg`, `link`, `border`, `selection`, `hover_bg`, and all 16 ANSI colors with ±12°–±22° hue rotations).
4. **Atomic Fan-Out (`_escribir_atomico`):**
   - Writes to `<file>.tmp` and calls `os.replace()` to eliminate half-written reads.
   - **Alacritty** picks up `alacritty_colors.toml` instantly via `live_config_reload = true`.
   - **`aurora-bar@phel`'s `ThemeManager`** watches `~/.scripts/spotify_widget/spotify_theme.json` via `Gio.FileMonitor` (`80ms` debounce + `2s` fallback), generates `~/.cache/aurora-bar/aurora-dynamic-{0,1}.css`, and hot-swaps stylesheets on `St.ThemeContext`.
   - **Antigravity CLI** reloads `~/.gemini/antigravity-cli/themes/spotify.json` live.
   - **GNOME Terminal** (when installed on Arch) updates live via `dconf load /org/gnome/terminal/legacy/profiles:/:<default-profile>/`.

---

## 4. Why Widgets Use XWayland on GNOME Wayland

By design, pure Wayland clients cannot self-position at absolute `(x, y)` coordinates or set EWMH stacking hints like `_NET_WM_STATE_BELOW`, `_NET_WM_STATE_STICKY`, or `_NET_WM_STATE_SKIP_TASKBAR`.

To achieve Rainmeter/Conky-style pinned desktop widgets **while staying on GNOME Wayland** on Arch Linux (`xorg-xwayland` + `xorg-xprop` + `wmctrl`):

- **PyQt5 widgets** set `os.environ["QT_QPA_PLATFORM"] = "xcb"` before importing Qt, enabling exact `self.move(x, y)` placement and `Qt.FramelessWindowHint | Qt.Tool`.
- **Alacritty widgets** launch with `env -u WAYLAND_DISPLAY alacritty ...`, routing through XWayland so `xprop` and `wmctrl` can strip borders, block `Alt+F4`, pin them beneath normal apps, and snap them pixel-perfectly into the left column.

---

## 5. Session Startup & Self-Healing (`systemd --user`)

```mermaid
sequenceDiagram
    participant GNOME as GNOME Autostart
    participant SYS as systemd --user
    participant SP as Spotify & Hidamari
    participant W as PyQt5 Widgets
    participant SH as Alacritty Scripts

    GNOME->>SP: Starts Hidamari (-b) and Spotify (AUR / spotify-launcher / Flatpak)
    GNOME->>W: Starts widget.py and visualizer.py
    GNOME->>SYS: systemctl --user start antigravity-widget & terminal-widget
    SYS->>SH: Executes antigravity_widget.sh & terminal_widget.sh
    SH->>SH: Waits briefly for Spotify on first boot (boot marker)
    SH->>SH: Launches Alacritty (XWayland) and applies xprop/wmctrl twice
    Note over SYS,SH: If a widget exits or crashes, Restart=always revives it in 1s
```
