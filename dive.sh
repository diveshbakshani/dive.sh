#!/usr/bin/env bash
#      _ _                 _
#   __| (_)_   _____   ___| |__
#  / _` | \ \ / / _ \ / __| '_ \
# | (_| | |\ V /  __/_\__ \ | | |
#  \__,_|_| \_/ \___(_)___/_| |_|
#
# Turns a fresh Arch Linux install into dive.sh: CachyOS kernel and gaming
# stack, NVIDIA driver, your apps, fish + LazyVim, and the dive.sh desktop
# (Pond's niri shell, restyled).
#
#   ./dive.sh            everything, in order
#   ./dive.sh <step>...  only some steps, e.g.  ./dive.sh desktop
#
# Steps: base  apps  desktop  dotfiles  grub  splash
#        shell        (rebuild just the sidebar after a theme tweak)
#        lockscreen   (rebuild just the lock/login screen)
#        pond-update  (move to Pond's newest version and rebuild)
# Safe to re-run: every step skips what's already done.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$HOME/dive.sh-install.log"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"
ACID=$'\e[38;2;230;255;0m'; VIOLET=$'\e[38;2;157;78;221m'; DIM=$'\e[2m'; BOLD=$'\e[1m'; RST=$'\e[0m'

STEP_NUM=0; STEP_TOTAL=0
# Step header with a dot progress bar: ■■■□□ 3/5  APPS
step() {
  local bar="" i
  (( STEP_NUM += 1 ))
  (( STEP_NUM > STEP_TOTAL )) && STEP_TOTAL=$STEP_NUM
  for ((i = 1; i <= STEP_TOTAL; i++)); do
    if (( i <= STEP_NUM )); then bar+="${ACID}■"; else bar+="${VIOLET}□"; fi
  done
  printf '\n%s %s%d/%d  %s%s%s\n' "$bar" "$DIM" "$STEP_NUM" "$STEP_TOTAL" "$RST$BOLD" "$*" "$RST"
}

# The d_ emblem filling in dot by dot, like the boot splash. Drawn straight
# to the terminal (not the log), and only when there is a terminal.
EMBLEM=("........##." "........##." "........##." "..########." ".##.....##." "##......##." "##......##."
        "##......##." "##......##." ".##.....##." "..########." "..........." "###########")
d_loader() {
  { : >/dev/tty; } 2>/dev/null || return 0
  local rows=${#EMBLEM[@]} cols=${#EMBLEM[0]} r c i line cells=()
  local dim=$'\e[38;2;42;31;66m'
  for ((r = 0; r < rows; r++)); do
    for ((c = 0; c < cols; c++)); do [[ ${EMBLEM[r]:c:1} == "#" ]] && cells+=("$r,$c"); done
  done
  mapfile -t cells < <(printf '%s\n' "${cells[@]}" | shuf)
  local -A on=()
  {
    printf '\e[?25l'
    for ((r = 0; r < rows; r++)); do printf '\n'; done
    for ((i = 0; i <= ${#cells[@]}; i++)); do
      (( i > 0 )) && on[${cells[i-1]}]=1
      printf '\e[%dA' "$rows"
      for ((r = 0; r < rows; r++)); do
        line="  "
        for ((c = 0; c < cols; c++)); do
          if [[ -n ${on[$r,$c]:-} ]]; then line+="${ACID}██"; else line+="${dim}██"; fi
        done
        printf '%s%s\e[K\n' "$line" "$RST"
      done
      sleep 0.015
    done
    printf '\n  %sdive.sh%s %s// %s%s\n\e[?25h' "$VIOLET" "$RST" "$DIM" "$*" "$RST"
  } >/dev/tty
}
say()  { printf '%s//%s %s\n' "$VIOLET" "$RST" "$*"; }
note() { printf '   %s%s%s\n' "$DIM" "$*" "$RST"; }
warn() { printf '   %s!%s %s\n' "$VIOLET" "$RST" "$*"; }
die()  { printf '\n%s✗ %s%s\n' "$VIOLET" "$*" "$RST"; exit 1; }

# Read a package list, dropping comments and blank lines
list() { sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$HERE/lists/$1"; }

pac() { sudo pacman -S --needed --noconfirm "$@"; }

# ---------------------------------------------------------------- checks
preflight() {
  [[ $EUID -ne 0 ]] || die "Run as your normal user, not root. It asks for sudo itself."
  [[ -f /etc/arch-release ]] || die "This is for Arch Linux."
  ping -c1 -W3 archlinux.org >/dev/null 2>&1 || die "No internet connection."
  say "This asks for your password once."
  sudo -v
  ( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &

  # Package builds call `sudo pacman` many times, and sudo's remembered
  # password doesn't reliably carry over to them. For the length of this run
  # only, let pacman run without asking again; the rule is deleted on exit
  # (also on errors and Ctrl+C), and a leftover from a crash is cleared first.
  SUDO_RULE=/etc/sudoers.d/90-dive-sh-running
  sudo rm -f "$SUDO_RULE"
  local staged; staged=$(sudo mktemp /etc/sudoers.d/.dive-sh.XXXXXX)
  echo "$USER ALL=(root) NOPASSWD: /usr/bin/pacman, /usr/bin/rm -f $SUDO_RULE" | sudo tee "$staged" >/dev/null
  if sudo visudo -cqf "$staged"; then
    sudo chmod 0440 "$staged" && sudo mv "$staged" "$SUDO_RULE"
    trap 'sudo rm -f "$SUDO_RULE"' EXIT
    trap 'exit 130' INT TERM
  else
    sudo rm -f "$staged"
  fi
}

# ---------------------------------------------------------------- base
step_base() {
  step "BASE: CachyOS repos, kernel, NVIDIA, scheduler"

  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    say "Enabling multilib (32-bit libraries for Steam)"
    sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
  fi
  sudo pacman -Syu --noconfirm
  pac base-devel git curl pciutils

  if grep -q '^\[cachyos' /etc/pacman.conf; then
    note "CachyOS repos already added"
  else
    say "Adding CachyOS repos (it picks the best build for your CPU)"
    local tmp; tmp=$(mktemp -d)
    curl -fsSL https://mirror.cachyos.org/cachyos-repo.tar.xz -o "$tmp/cachyos-repo.tar.xz"
    tar -xf "$tmp/cachyos-repo.tar.xz" -C "$tmp"
    ( cd "$tmp/cachyos-repo" && sudo ./cachyos-repo.sh )
    rm -rf "$tmp"
  fi

  say "CachyOS kernel"
  pac linux-cachyos linux-cachyos-headers
  say "Backup kernel (pick it in GRUB if the main one ever breaks)"
  pac linux-cachyos-lts linux-cachyos-lts-headers || warn "No LTS kernel installed; Arch's stock 'linux' kernel stays as the backup."

  local gpus; gpus=$(lspci)
  if grep -qiE '(vga|3d).*nvidia' <<<"$gpus"; then
    say "NVIDIA driver (open modules, required for RTX 50 series)"
    pac linux-cachyos-nvidia-open nvidia-utils lib32-nvidia-utils nvidia-settings
    if pacman -Q linux-cachyos-lts >/dev/null 2>&1; then
      pac linux-cachyos-lts-nvidia-open || warn "No NVIDIA modules for the backup kernel; it will boot with the basic driver."
    fi
  fi
  if grep -qiE '(vga|display).*(amd|ati)' <<<"$gpus"; then
    say "AMD graphics (integrated GPU)"
    pac mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon
  fi

  if grep -qiE 'ethernet.*realtek.*(8125|2\.5g)' <<<"$gpus"; then
    say "Realtek 2.5G Ethernet: turning off Energy Efficient Ethernet (it can cut download speeds)"
    pac ethtool
    sudo install -Dm755 /dev/stdin /etc/NetworkManager/dispatcher.d/50-dive-eee-off <<'SH'
#!/bin/sh
# dive.sh: turn off Energy Efficient Ethernet on Realtek ports whenever they
# connect. The default Linux driver handles EEE poorly on RTL8125 2.5G chips.
[ "$2" = "up" ] || exit 0
driver=$(basename "$(readlink -f "/sys/class/net/$1/device/driver")" 2>/dev/null)
case "$driver" in
  r8169|r8125) /usr/bin/ethtool --set-eee "$1" eee off 2>/dev/null ;;
esac
exit 0
SH
    sudo systemctl enable --now NetworkManager-dispatcher.service >/dev/null 2>&1 || true
    local nic
    for nic in /sys/class/net/*; do
      case "$(basename "$(readlink -f "$nic/device/driver")" 2>/dev/null)" in
        r8169|r8125) sudo ethtool --set-eee "$(basename "$nic")" eee off 2>/dev/null || true ;;
      esac
    done
  fi

  say "CachyOS system tuning + sched-ext gaming scheduler"
  pac cachyos-settings scx-scheds scx-tools
  if [[ ! -f /etc/scx_loader/config.toml ]]; then
    sudo install -Dm644 /dev/stdin /etc/scx_loader/config.toml <<'TOML'
# Scheduler started at boot. Change it any time with: scxctl switch -s <name> -m <mode>
default_sched = "scx_lavd"
default_mode = "Gaming"
TOML
  fi
  sudo systemctl enable scx_loader.service

  say "Memory for big games (Star Citizen etc.)"
  # More memory maps than Arch's default, and compressed swap in RAM at half the RAM size.
  printf 'vm.max_map_count = 16777216\n' | sudo install -Dm644 /dev/stdin /etc/sysctl.d/80-dive-games.conf
  sudo sysctl -q --system
  if [[ ! -f /etc/systemd/zram-generator.conf ]] || ! grep -q 'ram / 2' /etc/systemd/zram-generator.conf; then
    printf '[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\n' |
      sudo install -Dm644 /dev/stdin /etc/systemd/zram-generator.conf
    note "zram swap set to half your RAM (applies after a reboot)"
  fi
}

# ---------------------------------------------------------------- gaming + apps
ensure_paru() {
  command -v paru >/dev/null && return
  say "Installing paru (AUR helper)"
  local tmp; tmp=$(mktemp -d)
  git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  ( cd "$tmp/paru-bin" && makepkg -si --noconfirm )
  rm -rf "$tmp"
}

step_apps() {
  step "APPS: gaming, apps, shell tools"
  grep -q '^\[cachyos' /etc/pacman.conf || die "Run './dive.sh base' first (gaming packages come from CachyOS)."
  # Stable graphics drivers first. Otherwise the gaming bundles' "any OpenGL /
  # Vulkan driver" dependencies can resolve to CachyOS's mesa-git, which
  # conflicts with the stable mesa and stops the install.
  say "Graphics drivers (stable builds)"
  # All in ONE transaction: naming the stable drivers alongside the loaders is
  # what stops pacman from picking mesa-git for their "any driver" dependency.
  local gfx=(mesa lib32-mesa vulkan-icd-loader lib32-vulkan-icd-loader)
  local gpus; gpus=$(lspci)
  grep -qiE '(vga|display).*(amd|ati)' <<<"$gpus" && gfx+=(vulkan-radeon lib32-vulkan-radeon)
  grep -qiE '(vga|3d).*nvidia' <<<"$gpus" && gfx+=(nvidia-utils lib32-nvidia-utils)
  pac "${gfx[@]}"

  mapfile -t pkgs < <(list pacman.txt)
  pac "${pkgs[@]}"

  ensure_paru
  mapfile -t aur < <(list aur.txt)
  for p in "${aur[@]}"; do
    paru -S --needed --noconfirm "$p" || warn "$p failed to install from the AUR (skipped)"
  done
}

# ---------------------------------------------------------------- desktop
build_pkg() {  # build_pkg <dir in packages/>
  export SRCDEST="$HERE/.cache/sources"
  mkdir -p "$SRCDEST"
  say "Building $1"
  ( cd "$HERE/packages/$1" && makepkg -scf --noconfirm )
  # The sidebar live-reloads its files and can crash if they're swapped
  # underneath it, so stop it just before installing its package.
  [[ $1 == dive-shell ]] && stop_shell
  sudo pacman -U --noconfirm "$HERE/packages/$1/"*.pkg.tar.zst
  rm -rf "$HERE/packages/$1/"{src,pkg} "$HERE/packages/$1/"*.pkg.tar.zst
}

stop_shell() {
  pkill -f "qs -c pond-shell" 2>/dev/null || true
  sleep 1
}

restart_shell() {  # one clean copy of the sidebar, if we're inside niri
  [[ -n ${NIRI_SOCKET:-} ]] || return 0
  stop_shell
  niri msg action spawn -- qs -c pond-shell
  note "sidebar restarted"
}

# Rebuild only the sidebar/settings package (after editing desktop/shell or desktop/config)
step_shell() {
  step "SHELL: rebuild the sidebar and restart it"
  build_pkg dive-shell
  restart_shell
}

# Rebuild only the lock/login screen package and restart its background copy
step_lockscreen() {
  step "LOCK SCREEN: rebuild and restart"
  build_pkg dive-lockscreen
  local lock=/usr/share/pond-interface/lockscreen
  if [[ $(qs -p "$lock" ipc call lockscreen isLocked 2>/dev/null) == true ]]; then
    warn "Screen is locked right now; the new lock screen takes over after you log out and back in."
  else
    pkill -f "qs -d -p $lock" 2>/dev/null || true
    note "lock screen restarted (it starts again the next time you lock)"
  fi
}

# Move to Pond's newest version (if dive.sh's patches still fit) and rebuild
step_pond_update() {
  step "POND UPDATE: newest Pond, with your dive.sh changes"
  local code=0
  "$HERE/scripts/pond-update.sh" || code=$?
  case $code in
    0)  step_desktop
        say "Updated. To save this in your repo:"
        note "cd $HERE && git commit -am 'Update Pond' && git push" ;;
    10) note "Nothing to update." ;;
    20) warn "Pond changed something a dive.sh patch relies on; nothing was changed. See the FAILED line above." ;;
    *)  die "The update check failed (exit $code)." ;;
  esac
}

step_desktop() {
  step "DESKTOP: dive.sh shell, lock screen, login screen"
  pac git python

  # Build order matters: later packages depend on earlier ones.
  local p
  for p in ttf-onest ttf-advent-pro ttf-chakra-petch ttf-dive-fonts dive-wallpaper dive-screenshot dive-lockscreen dive-shell; do
    build_pkg "$p"
  done
  restart_shell

  say "Desktop configs for your user"
  if [[ -e $CFG/niri/config.kdl ]] && ! grep -q 'include "./shell/config.kdl"' "$CFG/niri/config.kdl"; then
    mv "$CFG/niri" "$CFG/niri.before-dive-$STAMP"
    note "old niri config moved to $CFG/niri.before-dive-$STAMP"
  fi
  mkdir -p "$CFG" "$HOME/Pictures/Wallpapers" "$CFG/dive"
  # Fonts & colors settings (Settings > System > Fonts & colors edits this)
  [[ -e $CFG/dive/look.json ]] || printf '{\n  "displayFont": "Chakra Petch",\n  "textFont": "Oxanium",\n  "accent": "#e6ff00",\n  "secondary": "#9d4edd"\n}\n' > "$CFG/dive/look.json"
  [[ -e $CFG/niri/config.kdl ]] || { cp -a /etc/skel/.config/niri "$CFG/"; note "niri config installed"; }
  [[ -e $CFG/kitty/kitty.conf ]] || { cp -a /etc/skel/.config/kitty "$CFG/"; note "kitty config installed"; }

  say "Launcher"
  if [[ -f /usr/lib/systemd/user/vicinae.service ]]; then
    systemctl --user enable vicinae.service >/dev/null 2>&1 && note "Vicinae starts with the desktop (Super+Space)"
  else
    warn "Vicinae isn't installed, so Super+Space won't open anything. Install it with: paru -S vicinae-bin"
  fi

  say "Stay awake during video"
  # niri has no D-Bus screensaver inhibit, so apps like Steam, Electron players and
  # XWayland games can't stop the idle lock. This keeps the screen on while sound plays.
  command -v wayland-pipewire-idle-inhibit >/dev/null ||
    paru -S --needed --noconfirm wayland-pipewire-idle-inhibit ||
    warn "wayland-pipewire-idle-inhibit didn't install; the screen may lock during videos"
  mkdir -p "$CFG/wayland-pipewire-idle-inhibit"
  cp "$HERE/dotfiles/idle-inhibit/config.toml" "$CFG/wayland-pipewire-idle-inhibit/config.toml"
  if command -v wayland-pipewire-idle-inhibit >/dev/null; then
    systemctl --user enable wayland-pipewire-idle-inhibit.service >/dev/null 2>&1 &&
      systemctl --user restart wayland-pipewire-idle-inhibit.service >/dev/null 2>&1 &&
      note "screen stays on while something plays sound (not Spotify or Discord)"
  fi

  say "Services"
  local svc
  for svc in NetworkManager bluetooth power-profiles-daemon; do
    sudo systemctl enable "$svc" >/dev/null 2>&1 && note "$svc on" || note "$svc: not available"
  done
  # Only if another login manager is actually enabled (the link exists)
  local dm=""
  [[ -L /etc/systemd/system/display-manager.service ]] && dm=$(readlink -f /etc/systemd/system/display-manager.service)
  if [[ -n $dm && $dm != *sddm* ]]; then
    warn "Turning off $(basename "$dm") so SDDM (the dive.sh login screen) runs instead"
    sudo systemctl disable "$(basename "$dm")"
  fi
  sudo systemctl enable sddm
}

# ---------------------------------------------------------------- dotfiles
step_dotfiles() {
  step "DOTFILES: fish, LazyVim"
  pac fish fisher fzf fd bat eza zoxide neovim git

  say "fish"
  mkdir -p "$CFG/fish"
  if [[ -e $CFG/fish/config.fish ]] && ! cmp -s "$HERE/dotfiles/fish/config.fish" "$CFG/fish/config.fish"; then
    cp "$CFG/fish/config.fish" "$CFG/fish/config.fish.before-dive-$STAMP"
    note "old config.fish saved as config.fish.before-dive-$STAMP"
  fi
  cp "$HERE/dotfiles/fish/config.fish" "$CFG/fish/config.fish"
  cp "$HERE/dotfiles/fish/fish_plugins" "$CFG/fish/fish_plugins"
  fish -c 'fisher update' || warn "fish plugins didn't install; run 'fisher update' in fish later"
  if [[ $(getent passwd "$USER" | cut -d: -f7) != */fish ]]; then
    sudo chsh -s /usr/bin/fish "$USER"
    note "fish is now your default shell"
  fi

  say "App installer (install-app / uninstall-app)"
  pac fzf
  ensure_paru
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
  install -m755 "$HERE"/dotfiles/bin/* "$HOME/.local/bin/"
  # Launcher entries: Super+Space, then type "install" or "uninstall"
  local name title icon
  for name in install-app uninstall-app; do
    if [[ $name == install-app ]]; then title="Install apps"; icon=system-software-install
    else title="Uninstall apps"; icon=edit-delete; fi
    cat > "$HOME/.local/share/applications/dive-$name.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$title
Comment=Search Arch, CachyOS and the AUR
Icon=$icon
Exec=kitty --title "$title" -e $HOME/.local/bin/$name --pause
Terminal=false
Categories=System;PackageManager;
DESKTOP
  done
  note "Super+Space → \"install\" (or run install-app in a terminal)"

  if [[ -f /usr/share/applications/firefox.desktop ]]; then
    xdg-mime default firefox.desktop x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml
    xdg-settings set default-web-browser firefox.desktop 2>/dev/null || true
    note "Firefox is the default browser"
  fi

  say "Vesktop theme"
  # Discord theme: Vesktop and Equicord (official Discord) read different folders
  for d in vesktop Equicord; do
    mkdir -p "$CFG/$d/themes"
    cp "$HERE/dotfiles/vesktop/dive.theme.css" "$CFG/$d/themes/"
  done
  note "Turn it on in Vesktop: Settings → Vencord → Themes → dive.sh"

  say "LazyVim"
  if [[ -e $CFG/nvim ]]; then
    note "you already have an nvim config; leaving it alone"
  else
    git clone --depth 1 https://github.com/LazyVim/starter "$CFG/nvim"
    rm -rf "$CFG/nvim/.git"
    note "first time you open nvim it downloads its plugins (takes a minute)"
  fi
}

# ---------------------------------------------------------------- grub
step_grub() {
  step "GRUB: stock look, Windows in the menu"
  local g=/etc/default/grub
  # /boot is often readable by root only (archinstall sets the ESP to 0700), so check with sudo
  [[ -f $g ]] && sudo test -d /boot/grub || { warn "GRUB isn't installed (different bootloader?); skipping"; return; }
  pac os-prober ntfs-3g
  [[ -e $g.before-dive ]] || sudo cp "$g" "$g.before-dive"

  set_grub() {  # set_grub KEY VALUE
    if grep -qE "^#?$1=" "$g"; then
      sudo sed -i -E "s|^#?$1=.*|$1=$2|" "$g"
    else
      echo "$1=$2" | sudo tee -a "$g" >/dev/null
    fi
  }
  set_grub GRUB_DISABLE_OS_PROBER false
  set_grub GRUB_TIMEOUT 10
  set_grub GRUB_TIMEOUT_STYLE menu

  # Boot whatever you picked last time (Arch or Windows). GRUB can only save
  # that choice when /boot/grub isn't on btrfs, so check first.
  if [[ $(findmnt -no FSTYPE --target /boot) == btrfs ]]; then
    warn "/boot is on btrfs, where GRUB can't remember the last choice; it will default to Arch"
    set_grub GRUB_DEFAULT 0
    set_grub GRUB_SAVEDEFAULT false
  else
    set_grub GRUB_DEFAULT saved
    set_grub GRUB_SAVEDEFAULT true
    note "GRUB will boot whatever you picked last time"
  fi
  sudo test -e /boot/vmlinuz-linux-cachyos && set_grub GRUB_TOP_LEVEL '"/boot/vmlinuz-linux-cachyos"'

  # CachyOS's GRUB adds extra entries: a duplicate "Arch Linux" (15_uki) and an
  # "(EFI BootNext)" copy of every firmware boot entry (31_efi_bootnext).
  # Switch those scripts off, and keep them off when GRUB updates.
  local extra=(/etc/grub.d/15_uki /etc/grub.d/31_efi_bootnext) s
  for s in "${extra[@]}"; do [[ -e $s ]] && sudo chmod -x "$s"; done
  sudo install -Dm644 /dev/stdin /etc/pacman.d/hooks/00-dive-grub-menu.hook <<HOOK
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = grub

[Action]
Description = Keeping the dive.sh GRUB menu tidy...
When = PostTransaction
Exec = /usr/bin/sh -c 'chmod -x ${extra[*]} 2>/dev/null; grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1; true'
HOOK

  sudo grub-mkconfig -o /boot/grub/grub.cfg
  if sudo grep -qi "windows" /boot/grub/grub.cfg; then
    note "Windows found and added to the boot menu"
  else
    warn "Windows wasn't found. If it's on another drive, check that drive shows up in 'lsblk', then run: ./dive.sh grub"
  fi
}

# ---------------------------------------------------------------- splash
# Boot splash: Plymouth with the d_ dot-fill theme
step_splash() {
  step "BOOT SPLASH: d_ dot-fill animation"
  pac plymouth
  build_pkg dive-plymouth

  local conf=/etc/mkinitcpio.conf
  if grep -qE '^HOOKS=.*\bplymouth\b' "$conf" || grep -qsE '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf.d/*.conf; then
    note "Plymouth already in the boot image"
  elif grep -qsE '^HOOKS=' /etc/mkinitcpio.conf.d/*.conf; then
    warn "Your boot image hooks are set in /etc/mkinitcpio.conf.d; add 'plymouth' after 'systemd' (or 'udev') there, then run ./dive.sh splash again"
    return
  elif grep -qE '^HOOKS=.*\bsystemd\b' "$conf"; then
    sudo sed -i -E '/^HOOKS=/ s/\bsystemd\b/systemd plymouth/' "$conf"
  else
    sudo sed -i -E '/^HOOKS=/ s/\budev\b/udev plymouth/' "$conf"
  fi

  local g=/etc/default/grub
  if [[ -f $g ]] && ! grep -qE '^GRUB_CMDLINE_LINUX_DEFAULT=.*\bsplash\b' "$g"; then
    sudo sed -i -E 's/^(GRUB_CMDLINE_LINUX_DEFAULT=")/\1splash /' "$g"
    grep -qE '^GRUB_CMDLINE_LINUX_DEFAULT=.*\bquiet\b' "$g" || sudo sed -i -E 's/^(GRUB_CMDLINE_LINUX_DEFAULT=")/\1quiet /' "$g"
  fi

  say "Rebuilding the boot image with the splash (takes a minute)"
  sudo plymouth-set-default-theme -R dive
  [[ -f $g ]] && sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null
  note "Reboot to see it. Press Esc during boot to see the boot messages instead."
}

# ---------------------------------------------------------------- main
ALL=(base apps desktop dotfiles grub splash)
EXTRA=(shell lockscreen pond-update)  # not part of a full run
STEPS=("$@")
(( ${#STEPS[@]} )) || STEPS=("${ALL[@]}")
for s in "${STEPS[@]}"; do
  [[ " ${ALL[*]} ${EXTRA[*]} " == *" $s "* ]] || die "Unknown step '$s'. Steps: ${ALL[*]} ${EXTRA[*]}"
done

exec > >(tee -a "$LOG") 2>&1
STEP_TOTAL=${#STEPS[@]}
d_loader "${STEPS[*]}"
echo "dive.sh: ${STEPS[*]} ($(date))"
preflight
for s in "${STEPS[@]}"; do
  "step_${s//-/_}"
done

printf '\n%s██ %sDONE%s\n' "$ACID" "$BOLD" "$RST"
say "Reboot, log in on the dive.sh login screen, and you're in."
note "Log of everything that happened: $LOG"
note "Change apps: edit lists/*.txt, then ./dive.sh apps"
note "Change the look: edit desktop/, then ./dive.sh shell (sidebar) or ./dive.sh desktop (everything)"
