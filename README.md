# dive.sh

My Arch Linux setup in one script: install plain Arch, run `./dive.sh`, reboot.

```
 acid #E6FF00 · violet #9D4EDD · void #0A0A0D · square corners everywhere
```

## What it sets up

| | |
|---|---|
| **System** | CachyOS repos (CPU-optimized packages), `linux-cachyos` kernel + an LTS backup kernel, NVIDIA open driver, CachyOS tuning, `scx_lavd` gaming scheduler |
| **Gaming** | Steam, Proton-CachyOS, Lutris, Heroic, MangoHud, Gamescope, GameMode, Wine |
| **Apps** | Firefox, Vesktop, Spotify, VS Code, Nautilus |
| **Apps on demand** | `install-app` / `uninstall-app` (or Super+Space → "install"): fuzzy search across Arch, CachyOS and the AUR, installs with paru |
| **Shell** | fish (autosuggestions, autopair, Pure prompt, fzf history/file search, zoxide, `done` notifications), eza, bat |
| **Editor** | Neovim with LazyVim |
| **Desktop** | niri scrolling tiling + a restyled build of [Pond](https://butterfly.so/pond)'s shell: sidebar with workspace minimap, settings, notifications, lock screen, login screen, launcher (Vicinae), kitty and fastfetch themes |
| **Boot** | Stock GRUB with Windows in the menu (remembers your last choice), and a boot splash where the d_ emblem fills in dot by dot |
| **Keybind cheat sheet** | **Super+/**: every shortcut from your niri config, grouped and searchable, plus a "Getting around" guide; stays in sync when you change keybinds |
| **Discord** | `dive.theme.css` for Vesktop: acid and violet on void, square corners, Oxanium and JetBrains Mono |
| **Look settings** | Settings → System → **Fonts & colors**: headings font, text font, main and second color, applied live |

## Quick start

On a fresh Arch install (see [INSTALL.md](INSTALL.md) for the whole walkthrough, from wiping the drive):

```bash
sudo pacman -S --needed git
git clone https://github.com/diveshbakshani/dive.sh
cd dive.sh
./dive.sh
```

Takes a while (it compiles the desktop). Then reboot.

## Changing things

| To change… | Edit | Then run |
|---|---|---|
| Apps | `lists/pacman.txt`, `lists/aur.txt` | `./dive.sh apps` |
| Fonts and the two theme colors | Settings → System → Fonts & colors (no rebuild needed) | — |
| Sidebar / settings look | `desktop/shell/` | `./dive.sh shell` (rebuilds and restarts just the sidebar) |
| Lock / login screen | `desktop/lockscreen/Theme.qml` | `./dive.sh lockscreen` |
| Terminal / launcher / fastfetch | `desktop/config/` | `./dive.sh shell` |
| fish | `dotfiles/fish/` | `./dive.sh dotfiles` |

Steps can be run on their own or together: `base`, `apps`, `desktop`, `dotfiles`, `grub`, `splash`. Extras: `shell` (rebuild just the sidebar), `lockscreen` (just the lock screen) and `pond-update`.

## How the desktop works

The desktop is Pond's open-source interface ([bflycomputer/pond-interface](https://github.com/bflycomputer/pond-interface), BSD-3-Clause), built from source into my own packages (`dive-shell`, `dive-lockscreen`, `dive-wallpaper`, `dive-screenshot`).

This repo doesn't copy Pond's code. Each package downloads a pinned upstream commit, and `desktop/patch.py` applies my changes while it builds:

- the dive.sh theme as the default (named "Dive" in Settings → Appearance)
- every rounded corner squared off (230+ of them)
- Chakra Petch as the display font
- manual, Butterfly logo, links and fonts removed
- update checks via Arch's `checkupdates` + `pacman` instead of Pond's package manager

**Updating to a newer Pond** happens two ways:

- **Automatically:** every Monday a GitHub Action checks Pond for new commits and tests these patches against them. If they still fit, it opens a **pull request** with the update and a list of what changed in Pond: merge it, then `git pull && ./dive.sh desktop`. If a patch broke, it opens an **issue** naming the patch and changes nothing. You can also run it from the Actions tab → *Check for Pond updates* → *Run workflow*.
- **By hand:** `./dive.sh pond-update` does the same check, then rebuilds the desktop right away.

Either way, you never end up with a half-themed desktop.

## Credits

- Desktop interface: [Pond](https://github.com/bflycomputer/pond-interface) by Butterfly Interaction (BSD-3-Clause; the license ships with each package)
- Kernel, repos and gaming packages: [CachyOS](https://cachyos.org)
- Fonts: Chakra Petch, Onest, Advent Pro (SIL Open Font License)
