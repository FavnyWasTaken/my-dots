#!/usr/bin/env bash
set -euo pipefail

DOTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
readonly DOTS_DIR TIMESTAMP
readonly CONFIG_DIR="$HOME/.config"
readonly BACKUP_DIR="$HOME/.dots-backup/$TIMESTAMP"
readonly OLD_HOME="/home/favny"
readonly SHELL_REPO="https://github.com/FavnyWasTaken/my-caelestia-shell.git"
readonly SHELL_BRANCH="custom"
readonly SHELL_DIR="$CONFIG_DIR/quickshell/caelestia"
readonly LIVE_WALLPAPER="$HOME/Pictures/Wallpapers/live.mp4"
readonly WALLPAPER_URL="https://github.com/FavnyWasTaken/my-dots/releases/download/assets-v1/live.mp4"
readonly SDDM_THEME_DEST="/usr/share/sddm/themes/pixel-cyberpunk"
readonly LIMINE_CONF="/boot/limine.conf"
readonly LIMINE_KEYS="remember_last_entry|term_font|term_font_size|term_font_scale|term_palette|term_palette_bright|term_foreground|term_foreground_bright|term_margin|interface_branding|wallpaper"
readonly PACKAGE_LISTS=(system apps)
readonly USER_UNITS=(quickshell-caelestia.service mpd.service linux-soundboard-engine.target)
readonly UNNEEDED_PKGS=(vim micro nano meld alacritty firefox)
readonly DEFAULT_STEPS=(packages shell configs services theme sddm limine cleanup)

log()  { echo "==> $*"; }
warn() { echo "warning: $*" >&2; }
die()  { echo "error: $*" >&2; exit 1; }

backup() {
  [[ -e "$1" ]] || return 0
  mkdir -p "$BACKUP_DIR"
  cp -a "$1" "$BACKUP_DIR/${2:-$(basename "$1")}"
}

preflight() {
  [[ $EUID -ne 0 ]] || die "don't run this as root"
  command -v pacman >/dev/null || die "only Arch-based systems are supported"
  command -v sudo >/dev/null || die "sudo is required"
  curl -fsI https://archlinux.org >/dev/null || die "no internet connection"
}

ensure_paru() {
  command -v paru >/dev/null && return 0
  sudo pacman -S --needed --noconfirm git base-devel
  local tmp
  tmp="$(mktemp -d)"
  git clone https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
  rm -rf "$tmp"
}

install_packages() {
  ensure_paru
  sudo pacman -Syu
  local list pkgs
  for list in "${PACKAGE_LISTS[@]}"; do
    mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$DOTS_DIR/packages/$list.txt")
    if ((${#pkgs[@]})); then
      paru -S --needed --skipreview "${pkgs[@]}"
    fi
  done
}

install_shell() {
  mkdir -p "$(dirname "$SHELL_DIR")"
  if [[ -d "$SHELL_DIR/.git" ]]; then
    git -C "$SHELL_DIR" fetch origin
    git -C "$SHELL_DIR" checkout "$SHELL_BRANCH"
    git -C "$SHELL_DIR" pull --ff-only origin "$SHELL_BRANCH" || warn "could not fast-forward, keeping the local state"
  else
    if [[ -e "$SHELL_DIR" ]]; then
      mkdir -p "$BACKUP_DIR"
      mv "$SHELL_DIR" "$BACKUP_DIR/caelestia-shell"
    fi
    git clone --branch "$SHELL_BRANCH" "$SHELL_REPO" "$SHELL_DIR"
  fi
  cmake -B "$SHELL_DIR/build" -S "$SHELL_DIR" -G Ninja -DCMAKE_BUILD_TYPE=Release
  cmake --build "$SHELL_DIR/build"
}

download_wallpaper() {
  [[ -f "$LIVE_WALLPAPER" ]] && return 0
  mkdir -p "$(dirname "$LIVE_WALLPAPER")"
  if curl -fL "$WALLPAPER_URL" -o "$LIVE_WALLPAPER.part"; then
    mv "$LIVE_WALLPAPER.part" "$LIVE_WALLPAPER"
  else
    rm -f "$LIVE_WALLPAPER.part"
    warn "could not download live.mp4, the animated wallpaper will be skipped"
  fi
}

deploy_configs() {
  local stage item name
  stage="$(mktemp -d)"
  cp -a "$DOTS_DIR/config/." "$stage/"
  grep -rlI --null -- "$OLD_HOME" "$stage" | xargs -0 -r sed -i "s|$OLD_HOME|$HOME|g" || true
  for item in "$stage"/*; do
    [[ -e "$item" ]] || continue
    name="$(basename "$item")"
    backup "$CONFIG_DIR/$name"
    if [[ -d "$item" ]]; then
      mkdir -p "$CONFIG_DIR/$name"
      cp -a "$item/." "$CONFIG_DIR/$name/"
    else
      cp -a "$item" "$CONFIG_DIR/$name"
    fi
  done
  rm -rf "$stage"
}

deploy_home_assets() {
  mkdir -p "$HOME/Pictures" "$HOME/Music" "$HOME/Videos/Replays" "$CONFIG_DIR/mpd/playlists" "$HOME/.local/share/mpd"
  cp -a "$DOTS_DIR/Pictures/." "$HOME/Pictures/"
  if [[ -f "$DOTS_DIR/home/.gtkrc-2.0" ]]; then
    sed "s|$OLD_HOME|$HOME|g" "$DOTS_DIR/home/.gtkrc-2.0" > "$HOME/.gtkrc-2.0"
  fi
  if [[ -f "$DOTS_DIR/home/.face" ]]; then
    cp -a "$DOTS_DIR/home/.face" "$HOME/.face"
  fi
  backup "$HOME/.icons" icons
  mkdir -p "$HOME/.icons"
  cp -a "$DOTS_DIR/icons/." "$HOME/.icons/"
}

install_configs() {
  deploy_configs
  deploy_home_assets
  download_wallpaper
}

install_services() {
  mkdir -p "$CONFIG_DIR/systemd/user"
  cp -a "$DOTS_DIR"/systemd/*.service "$CONFIG_DIR/systemd/user/"
  systemctl --user daemon-reload || warn "systemctl --user is unavailable, enable the services after the first login"
  local unit
  for unit in "${USER_UNITS[@]}"; do
    systemctl --user enable "$unit" || warn "could not enable $unit"
  done
  if [[ -f "$LIVE_WALLPAPER" ]]; then
    systemctl --user enable wallpaper.service || warn "could not enable wallpaper.service"
  else
    warn "live.mp4 not found, wallpaper.service was not enabled"
  fi
  systemctl is-enabled display-manager.service &>/dev/null || sudo systemctl enable sddm.service || warn "could not enable sddm"
}

set_dark_theme() {
  command -v gsettings >/dev/null || { warn "gsettings not found, skipping the theme"; return 0; }
  [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]] || { warn "no desktop session, log in and run ./install.sh theme"; return 0; }
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark || warn "could not set color-scheme"
  gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark || warn "could not set gtk-theme"
  gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark || warn "could not set icon-theme"
  command -v dconf >/dev/null && dconf load /org/gnome/desktop/interface/ < "$DOTS_DIR/dconf/interface.ini" || warn "could not load the dconf settings"
}

install_sddm() {
  [[ -d "$DOTS_DIR/sddm/pixel-cyberpunk" ]] || die "sddm/pixel-cyberpunk is missing in the repo, run git pull"
  sudo mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
  sudo rm -rf "$SDDM_THEME_DEST"
  sudo cp -a "$DOTS_DIR/sddm/pixel-cyberpunk" "$SDDM_THEME_DEST"
  if [[ -f "$LIVE_WALLPAPER" ]]; then
    sudo cp "$LIVE_WALLPAPER" "$SDDM_THEME_DEST/bg.mp4"
  else
    warn "live.mp4 not found, the sddm theme will have no background video"
  fi
  sudo cp "$DOTS_DIR/sddm/99-theme.conf" /etc/sddm.conf.d/99-theme.conf
}

install_limine() {
  local src="$DOTS_DIR/limine"
  if ! sudo test -f "$LIMINE_CONF"; then
    warn "$LIMINE_CONF not found, skipping limine"
    return 0
  fi
  [[ -f "$src/header.conf" && -f "$src/limine-splash.png" && -f "$src/monocraft.bin" ]] || die "limine/ files are missing in the repo, run git pull"
  local tmp bak before after
  tmp="$(mktemp)"
  bak="$LIMINE_CONF.bak-$TIMESTAMP"
  sudo cp -a "$LIMINE_CONF" "$bak"
  echo "limine.conf backup: $bak"
  { cat "$src/header.conf"; sudo grep -vE "^($LIMINE_KEYS):" "$LIMINE_CONF" || true; } > "$tmp"
  before="$(sudo grep -c '^/' "$LIMINE_CONF" || true)"
  after="$(grep -c '^/' "$tmp" || true)"
  if [[ "$before" != "$after" ]]; then
    rm -f "$tmp"
    die "boot entry count changed ($before -> $after), limine.conf was not modified"
  fi
  sudo install -m 644 "$src/limine-splash.png" /boot/limine-splash.png
  sudo install -m 644 "$src/monocraft.bin" /boot/monocraft.bin
  sudo diff -u "$LIMINE_CONF" "$tmp" || true
  sudo install -m 644 "$tmp" "$LIMINE_CONF"
  rm -f "$tmp"
}

remove_unneeded() {
  local pkg found=()
  for pkg in "${UNNEEDED_PKGS[@]}"; do
    pacman -Qq "$pkg" &>/dev/null && found+=("$pkg")
  done
  [[ ${#found[@]} -gt 0 ]] || return 0
  sudo pacman -Rnsdd "${found[@]}" || warn "could not remove: ${found[*]}"
}

install_music() {
  mkdir -p "$HOME/Music"
  if [[ -n "${MUSIC_SRC:-}" && -d "$MUSIC_SRC" ]]; then
    rsync -a --info=progress2 "$MUSIC_SRC"/ "$HOME/Music"/
  elif [[ -n "${MUSIC_URL:-}" ]]; then
    local archive
    archive="$(mktemp)"
    curl -fL "$MUSIC_URL" -o "$archive"
    tar -xf "$archive" -C "$HOME/Music"
    rm -f "$archive"
  else
    die "set MUSIC_SRC=/path/to/Music or MUSIC_URL=https://... for this step"
  fi
}

run_step() {
  log "$1"
  case "$1" in
    packages) install_packages ;;
    shell)    install_shell ;;
    configs)  install_configs ;;
    services) install_services ;;
    theme)    set_dark_theme ;;
    sddm)     install_sddm ;;
    limine)   install_limine ;;
    cleanup)  remove_unneeded ;;
    music)    install_music ;;
    *)        die "unknown step: $1" ;;
  esac
}

main() {
  preflight
  local steps=("$@") step
  ((${#steps[@]})) || steps=("${DEFAULT_STEPS[@]}")
  for step in "${steps[@]}"; do
    run_step "$step"
  done
  log "done, log out and back in (or reboot) to start the desktop"
  [[ ! -d "$BACKUP_DIR" ]] || echo "backups: $BACKUP_DIR"
}

main "$@"
