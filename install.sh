#!/usr/bin/env bash
# Arch Linux installer for Aurora Arch Desktop (GNOME Shell + pacman/AUR + Flatpak Hidamari).
# Safe to re-run: backs up existing configs before replacing them.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DEST="${HOME}/.scripts"
EXT_UUID="aurora-bar@phel"
EXT_DEST="${HOME}/.local/share/gnome-shell/extensions/${EXT_UUID}"
AUTOSTART_DEST="${HOME}/.config/autostart"
SYSTEMD_DEST="${HOME}/.config/systemd/user"
ENVD_DEST="${HOME}/.config/environment.d"

INSTALL_DEPS=true
INSTALL_FLATPAK=true
APPLY_GNOME_DCONF=false
INSTALL_EXTRAS=false
SKIP_START=false
AUTO_CONFIRM=false
SPOTIFY_SOURCE="auto"

usage() {
  cat <<EOF
Usage: ./install.sh [options]

Arch Linux installer for Aurora GNOME Desktop (pacman + yay/paru + Flatpak).

Options:
  --apply-dconf           Apply GNOME interface, WM, and shell extension settings (dconf)
  --extras                Install qt5ct, environment.d (QT_QPA_PLATFORMTHEME), fastfetch, and dconf-editor
  --spotify <mode>        Spotify install source when missing: auto | aur | pacman | flatpak | none (default: auto)
                          - auto: uses AUR 'spotify' if yay/paru is present, otherwise 'spotify-launcher' (extra)
  --no-deps               Skip automatic pacman/AUR/Flatpak package installation (only verify & deploy files)
  --no-flatpak            Skip Flathub setup and Flatpak apps (Hidamari & Extension Manager)
  --no-start              Install files without enabling the GNOME extension immediately
  -y, --yes               Pass --noconfirm / -y to pacman, AUR helper, and flatpak
  -h, --help              Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply-dconf) APPLY_GNOME_DCONF=true; shift ;;
    --extras)      INSTALL_EXTRAS=true; shift ;;
    --no-deps|--skip-packages) INSTALL_DEPS=false; shift ;;
    --no-flatpak)  INSTALL_FLATPAK=false; shift ;;
    --no-start)    SKIP_START=true; shift ;;
    -y|--yes)      AUTO_CONFIRM=true; shift ;;
    --spotify)
      if [[ $# -lt 2 ]]; then
        echo "Missing value for --spotify (expected: auto|aur|pacman|flatpak|none)" >&2
        exit 1
      fi
      SPOTIFY_SOURCE="$2"
      shift 2
      ;;
    -h|--help)     usage; exit 0 ;;
    *)             echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

case "${SPOTIFY_SOURCE}" in
  auto|aur|pacman|flatpak|none) ;;
  *)
    echo "Invalid --spotify value: ${SPOTIFY_SOURCE} (expected: auto|aur|pacman|flatpak|none)" >&2
    exit 1
    ;;
esac

info()  { printf '\033[1;36m[INFO]\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m[ OK ]\033[0m %s\n' "$*"; }
err()   { printf '\033[1;31m[ERR ]\033[0m %s\n' "$*" >&2; }

if [ "$(id -u)" -eq 0 ]; then
  err "Do not run ./install.sh as root. Run it as your regular Arch user (sudo will be prompted when needed)."
  exit 1
fi

detect_aur_helper() {
  if command -v paru >/dev/null 2>&1; then
    echo "paru"
  elif command -v yay >/dev/null 2>&1; then
    echo "yay"
  else
    echo ""
  fi
}

spotify_installed() {
  command -v spotify >/dev/null 2>&1 \
    || command -v spotify-launcher >/dev/null 2>&1 \
    || (command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1)
}

detect_spotify_exec() {
  if command -v spotify >/dev/null 2>&1; then
    command -v spotify
  elif command -v spotify-launcher >/dev/null 2>&1; then
    command -v spotify-launcher
  elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then
    echo "flatpak run com.spotify.Client"
  else
    echo "spotify"
  fi
}

install_arch_packages() {
  if [ ! -f /etc/arch-release ] && ! command -v pacman >/dev/null 2>&1; then
    warn "pacman / Arch Linux not detected. Skipping automatic package installation."
    return 0
  fi

  local pacman_flags=(--needed)
  if [ "${AUTO_CONFIRM}" = true ]; then
    pacman_flags+=(--noconfirm)
  fi

  local core_pkgs=(
    alacritty
    cava
    playerctl
    wmctrl
    xorg-xprop
    xorg-xwayland
    python
    python-pyqt5
    ttf-hack
    ttf-fira-code
    zsh
    zsh-autosuggestions
    zsh-syntax-highlighting
    adw-gtk-theme
    dconf
  )

  if [ "${INSTALL_FLATPAK}" = true ]; then
    core_pkgs+=(flatpak)
  fi

  if [ "${INSTALL_EXTRAS}" = true ]; then
    core_pkgs+=(qt5ct fastfetch dconf-editor cantarell-fonts)
  fi

  info "Installing official Arch Linux packages via pacman..."
  sudo pacman -S "${pacman_flags[@]}" "${core_pkgs[@]}"
  ok "Official Arch packages installed."

  local aur_helper
  aur_helper="$(detect_aur_helper)"
  if [ -n "${aur_helper}" ]; then
    ok "Detected AUR helper: ${aur_helper}"
  else
    warn "No AUR helper (paru/yay) detected. Will use official repos/Flatpak where available."
  fi

  # Install Spotify if not already present
  if spotify_installed; then
    ok "Spotify is already installed ($(detect_spotify_exec))."
  elif [ "${SPOTIFY_SOURCE}" != "none" ]; then
    local chosen_source="${SPOTIFY_SOURCE}"
    if [ "${chosen_source}" = "auto" ]; then
      if [ -n "${aur_helper}" ]; then
        chosen_source="aur"
      else
        chosen_source="pacman"
      fi
    fi

    case "${chosen_source}" in
      aur)
        if [ -n "${aur_helper}" ]; then
          info "Installing Spotify from AUR via ${aur_helper}..."
          "${aur_helper}" -S "${pacman_flags[@]}" spotify
          ok "Spotify (AUR) installed."
        else
          warn "Requested --spotify aur, but neither paru nor yay is installed. Falling back to 'spotify-launcher' (extra)."
          sudo pacman -S "${pacman_flags[@]}" spotify-launcher
          ok "spotify-launcher installed."
        fi
        ;;
      pacman)
        info "Installing official Arch 'spotify-launcher' package..."
        sudo pacman -S "${pacman_flags[@]}" spotify-launcher
        ok "spotify-launcher installed."
        ;;
      flatpak)
        if command -v flatpak >/dev/null 2>&1; then
          info "Installing Spotify via Flatpak (Flathub)..."
          flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
          flatpak install -y flathub com.spotify.Client
          ok "Spotify (Flatpak) installed."
        else
          warn "flatpak not available; skipping Spotify Flatpak installation."
        fi
        ;;
    esac
  fi

  # Install Hidamari & Extension Manager via Flatpak (or AUR for Extension Manager if preferred)
  if [ "${INSTALL_FLATPAK}" = true ] && command -v flatpak >/dev/null 2>&1; then
    info "Ensuring Flathub remote and installing Hidamari..."
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

    local flatpak_apps=(io.github.jeffshee.Hidamari)
    if ! command -v extension-manager >/dev/null 2>&1; then
      flatpak_apps+=(com.mattjakeman.ExtensionManager)
    fi

    flatpak install -y flathub "${flatpak_apps[@]}"
    ok "Flatpak apps installed (${flatpak_apps[*]})."
  fi
}

check_dependencies() {
  local missing=()
  local cmds=(alacritty cava playerctl wmctrl xprop python3)
  for cmd in "${cmds[@]}"; do
    if ! command -v "${cmd}" >/dev/null 2>&1; then
      missing+=("${cmd}")
    fi
  done

  if ! python3 -c "import PyQt5" >/dev/null 2>&1; then
    missing+=("python-pyqt5")
  fi

  if [ "${#missing[@]}" -gt 0 ]; then
    warn "Missing required tools/libraries: ${missing[*]}"
    warn "On Arch Linux, install them with:"
    echo "  sudo pacman -S --needed alacritty cava playerctl wmctrl xorg-xprop xorg-xwayland python-pyqt5 ttf-hack ttf-fira-code"
    echo
  else
    ok "All core CLI and PyQt5 dependencies are installed."
  fi

  if command -v flatpak >/dev/null 2>&1 && flatpak info io.github.jeffshee.Hidamari >/dev/null 2>&1; then
    ok "Hidamari (Flatpak) detected."
  else
    warn "Hidamari Flatpak not detected. Install it for animated video wallpapers:"
    echo "  flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo"
    echo "  flatpak install -y flathub io.github.jeffshee.Hidamari"
  fi

  if ! command -v agy >/dev/null 2>&1; then
    warn "Antigravity CLI ('agy') not found in PATH. The top-left widget will fall back to an interactive shell until installed."
  fi
}

backup_if_exists() {
  local target="$1"
  if [ -e "${target}" ] && [ ! -L "${target}" ]; then
    local backup="${target}.bak.$(date +%Y%m%d%H%M%S)"
    cp -a "${target}" "${backup}"
    info "Backed up ${target} -> ${backup}"
  fi
}

render_template() {
  local src="$1"
  local dst="$2"
  local spotify_exec="$3"
  sed \
    -e "s|__HOME__|${HOME}|g" \
    -e "s|__SPOTIFY_EXEC__|${spotify_exec}|g" \
    "${src}" > "${dst}"
}

main() {
  if [ "${INSTALL_DEPS}" = true ]; then
    install_arch_packages
  fi

  info "Checking dependencies..."
  check_dependencies

  info "Installing desktop widget scripts to ${SCRIPTS_DEST}..."
  mkdir -p "${SCRIPTS_DEST}/spotify_widget"
  install -m 755 "${REPO_DIR}/scripts/antigravity_widget.sh" "${SCRIPTS_DEST}/antigravity_widget.sh"
  install -m 755 "${REPO_DIR}/scripts/antigravity_widget_loop.sh" "${SCRIPTS_DEST}/antigravity_widget_loop.sh"
  install -m 755 "${REPO_DIR}/scripts/terminal_widget.sh" "${SCRIPTS_DEST}/terminal_widget.sh"
  install -m 644 "${REPO_DIR}/scripts/spotify_widget/widget.py" "${SCRIPTS_DEST}/spotify_widget/widget.py"
  install -m 644 "${REPO_DIR}/scripts/spotify_widget/visualizer.py" "${SCRIPTS_DEST}/spotify_widget/visualizer.py"
  install -m 644 "${REPO_DIR}/scripts/spotify_widget/agy_widget_settings.json" "${SCRIPTS_DEST}/spotify_widget/agy_widget_settings.json"

  if [ ! -f "${SCRIPTS_DEST}/spotify_widget/alacritty_colors.toml" ]; then
    install -m 644 "${REPO_DIR}/scripts/spotify_widget/alacritty_colors.toml" "${SCRIPTS_DEST}/spotify_widget/alacritty_colors.toml"
  fi
  if [ ! -f "${SCRIPTS_DEST}/spotify_widget/spotify_theme.json" ]; then
    install -m 644 "${REPO_DIR}/scripts/spotify_widget/spotify_theme.json" "${SCRIPTS_DEST}/spotify_widget/spotify_theme.json"
  fi
  ok "Scripts installed."

  info "Installing GNOME Shell extension (${EXT_UUID}) to ${EXT_DEST}..."
  mkdir -p "$(dirname "${EXT_DEST}")"
  if [ -d "${EXT_DEST}" ]; then
    backup_if_exists "${EXT_DEST}"
    rm -rf "${EXT_DEST}"
  fi
  cp -r "${REPO_DIR}/extensions/${EXT_UUID}" "${EXT_DEST}"
  ok "Aurora Bar extension installed."

  info "Installing systemd user services to ${SYSTEMD_DEST}..."
  mkdir -p "${SYSTEMD_DEST}"
  local spotify_exec
  spotify_exec="$(detect_spotify_exec)"
  render_template "${REPO_DIR}/config/systemd/antigravity-widget.service.template" "${SYSTEMD_DEST}/antigravity-widget.service" "${spotify_exec}"
  render_template "${REPO_DIR}/config/systemd/terminal-widget.service.template" "${SYSTEMD_DEST}/terminal-widget.service" "${spotify_exec}"
  ok "systemd user services installed."

  info "Installing autostart desktop entries to ${AUTOSTART_DEST}..."
  mkdir -p "${AUTOSTART_DEST}"
  render_template "${REPO_DIR}/config/autostart/antigravity-widget.desktop.template" "${AUTOSTART_DEST}/antigravity-widget.desktop" "${spotify_exec}"
  render_template "${REPO_DIR}/config/autostart/terminal-widget.desktop.template" "${AUTOSTART_DEST}/terminal-widget.desktop" "${spotify_exec}"
  render_template "${REPO_DIR}/config/autostart/spotify-widget.desktop.template" "${AUTOSTART_DEST}/spotify-widget.desktop" "${spotify_exec}"
  render_template "${REPO_DIR}/config/autostart/spotify-visualizer.desktop.template" "${AUTOSTART_DEST}/spotify-visualizer.desktop" "${spotify_exec}"
  render_template "${REPO_DIR}/config/autostart/spotify.desktop.template" "${AUTOSTART_DEST}/spotify.desktop" "${spotify_exec}"
  if command -v flatpak >/dev/null 2>&1 && flatpak info io.github.jeffshee.Hidamari >/dev/null 2>&1; then
    install -m 644 "${REPO_DIR}/config/autostart/io.github.jeffshee.Hidamari.desktop" "${AUTOSTART_DEST}/io.github.jeffshee.Hidamari.desktop"
  fi
  ok "Autostart entries installed."

  if [ "${INSTALL_EXTRAS}" = true ]; then
    info "Installing optional qt5ct, environment.d, and fastfetch configs..."
    mkdir -p "${HOME}/.config/qt5ct" "${HOME}/.config/fastfetch" "${ENVD_DEST}"
    backup_if_exists "${HOME}/.config/qt5ct/qt5ct.conf"
    backup_if_exists "${HOME}/.config/fastfetch/config.jsonc"
    backup_if_exists "${ENVD_DEST}/aurora-qt5ct.conf"
    install -m 644 "${REPO_DIR}/config/qt5ct/qt5ct.conf" "${HOME}/.config/qt5ct/qt5ct.conf"
    install -m 644 "${REPO_DIR}/config/fastfetch/config.jsonc" "${HOME}/.config/fastfetch/config.jsonc"
    install -m 644 "${REPO_DIR}/config/environment.d/aurora-qt5ct.conf" "${ENVD_DEST}/aurora-qt5ct.conf"
    ok "Extra configs installed."
  fi

  if [ "${APPLY_GNOME_DCONF}" = true ]; then
    if command -v dconf >/dev/null 2>&1; then
      info "Applying GNOME dconf settings..."
      dconf load /org/gnome/ < "${REPO_DIR}/config/gnome/desktop-settings.dconf"
      ok "GNOME dconf settings applied."
    else
      warn "dconf command not found; skipping --apply-dconf."
    fi
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload 2>/dev/null || true
    systemctl --user enable antigravity-widget.service 2>/dev/null || true
    systemctl --user enable terminal-widget.service 2>/dev/null || true
  fi

  if [ "${SKIP_START}" = false ]; then
    info "Enabling GNOME extension..."
    if command -v gnome-extensions >/dev/null 2>&1; then
      gnome-extensions enable "${EXT_UUID}" 2>/dev/null || warn "Log out and log back in (Wayland) so GNOME Shell discovers ${EXT_UUID}, then run: gnome-extensions enable ${EXT_UUID}"
    fi
  fi

  echo
  ok "Aurora Arch Desktop installation complete!"
  echo "Next steps:"
  echo "  1. Log out and log back in so GNOME Shell (Wayland) loads '${EXT_UUID}', environment.d, and all autostart entries."
  echo "  2. If Aurora Bar is not yet active, run: gnome-extensions enable ${EXT_UUID}"
  echo "  3. Open Hidamari and select your animated video wallpaper."
  echo "  4. Play any song on Spotify to watch the whole desktop adapt to its album cover color!"
}

main
