# 04 — Extras, Lock Screen, Qt5ct on Wayland, GRUB & Troubleshooting (Arch Linux)

This guide covers optional polish components on **Arch Linux** (lock screen clock, Qt5 dark theming via `environment.d`, dynamic GNOME Terminal colors, Fastfetch, and GRUB theme) plus Arch-specific troubleshooting.

---

## 1. Customizing the Lock Screen Clock

This setup uses the GNOME extension **Customize Clock on Lock Screen** (`CustomizeClockOnLockScreen@pratap.fastmail.fm`).

1. Open **Extension Manager** → **Browse** tab → search for **"Customize Clock on Lock Screen"** and install it.
2. Set a lock screen wallpaper via **GNOME Settings → Appearance** or CLI:
   ```bash
   gsettings set org.gnome.desktop.screensaver picture-uri "file://${HOME}/.local/share/backgrounds/your-lockscreen.jpg"
   ```
3. Open the extension preferences (or apply `config/gnome/desktop-settings.dconf`) to tune clock/date colors for contrast against your chosen wallpaper.

---

## 2. Dynamic Colors in GNOME Terminal *(Optional on Arch)*

If you have `gnome-terminal` installed (`sudo pacman -S gnome-terminal`), `widget.py` automatically discovers your default profile UUID via:

```bash
gsettings get org.gnome.Terminal.ProfilesList default
```

Whenever Spotify switches tracks, it updates `background-color='#000000'`, `foreground-color`, cursor, highlight, and all 16 ANSI palette colors live via `dconf load`.

If your Arch GNOME setup only uses **Alacritty**, **GNOME Console (`kgx`)**, or **Ptyxis** without `gnome-terminal`, `widget.py` skips this step cleanly with zero errors.

---

## 3. Consistent Dark Theme for Qt5 Apps on Wayland (`qt5ct` + `environment.d`)

On Arch Linux with GDM + GNOME Wayland, `~/.profile` is often not sourced for GUI applications. The clean Arch/systemd approach is **`~/.config/environment.d/`**:

Running `./install.sh --extras` automatically installs:
- `~/.config/environment.d/aurora-qt5ct.conf` exporting `QT_QPA_PLATFORMTHEME=qt5ct`
- `~/.config/qt5ct/qt5ct.conf` configured with:
  - Style: `Fusion`
  - Official Arch dark palette: `/usr/share/qt5ct/colors/darker.conf`
  - Icon theme: `Adwaita`
  - Fonts: `Cantarell` (UI) and `Fira Code` (monospace)

Simply **log out and log back in** for systemd to apply `QT_QPA_PLATFORMTHEME=qt5ct` to your entire GNOME Wayland session.

---

## 4. Fastfetch

`./install.sh --extras` deploys [`config/fastfetch/config.jsonc`](../../config/fastfetch/config.jsonc) to `~/.config/fastfetch/config.jsonc`. Run `fastfetch` inside the bottom-left desktop terminal widget to display the Arch Linux logo and a clean hardware/theme overview.

---

## 5. Optional: Dark GRUB Boot Theme (`GreyFocus`)

> **Note for Arch Linux users:** this section only applies if you use **GRUB**. If you installed Arch with **`systemd-boot`** (the default in many `archinstall` UEFI setups), you can skip this section.

> **Warning:** editing GRUB affects your bootloader. Always back up `/etc/default/grub` and verify the theme path exists before regenerating `grub.cfg`.

1. Download the **GreyFocus** GRUB theme from [GNOME-Look / Pling](https://www.gnome-look.org/).
2. Extract it to `/boot/grub/themes/GreyFocus/` and confirm `/boot/grub/themes/GreyFocus/theme.txt` exists:
   ```bash
   sudo mkdir -p /boot/grub/themes/GreyFocus
   sudo cp -r GreyFocus/* /boot/grub/themes/GreyFocus/
   ```
3. Back up and edit `/etc/default/grub`:
   ```bash
   sudo cp /etc/default/grub /etc/default/grub.bak
   sudo nano /etc/default/grub
   ```
   Add or update:
   ```ini
   GRUB_THEME="/boot/grub/themes/GreyFocus/theme.txt"
   GRUB_TIMEOUT=5
   ```
4. Regenerate GRUB on Arch Linux:
   ```bash
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

---

## 6. Arch Linux Troubleshooting

### `aurora-bar@phel` does not appear or says "incompatible" after an Arch upgrade
- **Fresh install on Wayland:** log out and log back in before running `gnome-extensions enable aurora-bar@phel`.
- **GNOME Shell rolling update:** check `gnome-shell --version`. If Arch has rolled past GNOME `51`, add the new major version to `"shell-version"` in `~/.local/share/gnome-shell/extensions/aurora-bar@phel/metadata.json`.
- **Inspect live logs:** `journalctl -f -o cat /usr/bin/gnome-shell`.

### Alacritty widgets appear in Alt+Tab or cover regular windows
- Verify `wmctrl`, `xorg-xprop`, and `xorg-xwayland` are installed:
  ```bash
  sudo pacman -S --needed wmctrl xorg-xprop xorg-xwayland
  ```
- Confirm Alacritty launches under XWayland (`env -u WAYLAND_DISPLAY`).
- Inspect user service logs:
  ```bash
  systemctl --user status antigravity-widget.service terminal-widget.service
  journalctl --user -u terminal-widget.service -n 50
  ```

### Lyrics widget or visualizer is not visible
- Both widgets **auto-hide when Spotify is closed** and appear once `playerctl -p spotify` detects an active session.
- Check that `playerctl` sees your Spotify client (`spotify` AUR, `spotify-launcher`, or Flatpak):
  ```bash
  playerctl -l
  ```
- Launch them from a terminal to check for Python/Qt errors:
  ```bash
  python3 ~/.scripts/spotify_widget/widget.py
  python3 ~/.scripts/spotify_widget/visualizer.py
  ```

### Audio visualizer stays flat (Cava not receiving audio on Arch)
- Make sure **PipeWire** and its PulseAudio compatibility layer (`pipewire`, `pipewire-pulse`, `wireplumber`) are installed and running:
  ```bash
  systemctl --user status pipewire pipewire-pulse wireplumber
  ```
- Run `cava` directly in a terminal while playing audio to confirm it captures your default output sink.

### Dynamic colors do not update in `aurora-bar@phel`
- Switch tracks in Spotify and verify `~/.scripts/spotify_widget/spotify_theme.json` updates.
- Confirm `~/.cache/aurora-bar/aurora-dynamic-0.css` (or `-1.css`) is being generated.
