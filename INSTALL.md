# Installing dive.sh

From a wiped drive to the dive.sh desktop. Windows stays untouched on its own drive.

**You'll need:** a USB stick (2 GB+), about an hour, and an internet connection (Ethernet is easiest during setup).

---

## 1. Make the Arch USB

Download the ISO from [archlinux.org/download](https://archlinux.org/download/) and write it to the USB with [Rufus](https://rufus.ie) or [balenaEtcher](https://etcher.balena.io) from Windows, or `dd` from Linux.

Secure Boot must be **off** in your BIOS (it already is if Pond was running).

## 2. Boot it and find the right drive

Boot from the USB (on Gigabyte boards like yours, press F12 at power-on for the boot menu). At the prompt, list your drives:

```bash
lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL
```

- **Windows drive:** has `ntfs` partitions. **Don't touch it.**
- **Pond drive** (the one to wipe): has `btrfs` or `ext4` plus a small `vfat` partition.

Note the Pond drive's name, e.g. `nvme1n1`. Match it by size and model, not by letter or number, since those can change between boots.

## 3. Install Arch with archinstall

On Wi-Fi? Connect first with `iwctl` → `station wlan0 connect "Network Name"`. On Ethernet it just works.

```bash
archinstall
```

| Setting | Choose |
|---|---|
| Mirrors | Your region (United States) |
| Disk configuration | Partitioning → **Use a best-effort default partition layout** → select **only the Pond drive** → wipe it |
| Filesystem | `btrfs` (with the default subvolumes and compression) or `ext4` if you'd rather keep it simple |
| Bootloader | **GRUB** |
| Swap | zram: yes |
| Hostname | anything, e.g. `dive` |
| Authentication | set a root password and **add your user as superuser (sudo)** |
| Profile | **Minimal** (dive.sh brings the desktop) |
| Audio | **pipewire** |
| Kernels | `linux` (leave the default; dive.sh adds the CachyOS ones) |
| Network | **Use NetworkManager** |
| Additional packages | `git` |
| Timezone | `America/Chicago` |

Install, then reboot and remove the USB. You'll land on a black text login: that's expected with the Minimal profile.

## 4. Run dive.sh

Log in with your user, then:

```bash
git clone https://github.com/diveshbakshani/dives.sh
cd dives.sh
./dive.sh
```

It asks for your password once, then does everything in order:

1. **base:** CachyOS repos, `linux-cachyos` kernel, NVIDIA driver, gaming scheduler
2. **apps:** gaming stack, Firefox, Vesktop, Spotify, VS Code, and so on
3. **desktop:** builds the dive.sh desktop from source (the longest part)
4. **dotfiles:** fish as your shell, LazyVim
5. **grub:** adds Windows to the boot menu

Everything it prints is also saved to `~/dive.sh-install.log`. If something fails partway, fix it (or tell me what the log says) and run `./dive.sh` again: finished steps go quickly the second time.

When it finishes:

```bash
reboot
```

## 5. First boot

- **GRUB menu:** you'll see Arch (CachyOS kernel first) and Windows. Don't see a menu at all? Your monitor might be slow to wake. Try plugging it into the RTX 5080 rather than the motherboard, or set the BIOS's primary display to PCIe.
- **Login screen:** the dive.sh login. Log in to land in the desktop.

Quick checks in a terminal (**Super+Enter**):

```bash
fastfetch                # Arch logo in acid/violet, CachyOS kernel
nvidia-smi               # your RTX 5080 listed = driver working
scxctl get               # scx_lavd running
```

## 6. Clean up the old Pond boot entry

Your firmware still has a boot entry pointing at the wiped Pond install:

```bash
sudo efibootmgr
```

Find the line that says **Pond** and note its number (e.g. `Boot0001`), then delete it:

```bash
sudo efibootmgr -b 0001 -B
```

Use the number from your own output, and leave `Windows Boot Manager` and the new GRUB entry alone.

---

## Everyday use

| Want to… | Do |
|---|---|
| Update everything | `paru` (updates official repos, CachyOS and AUR in one go). The sidebar also shows when updates are available. |
| Add or remove apps | edit `lists/*.txt` → `./dive.sh apps` |
| Change the look | edit `desktop/` → `./dive.sh desktop` |
| Use CachyOS's Proton for a game | Steam → game → Properties → Compatibility → **proton-cachyos-slr** |
| Show the FPS overlay | Steam launch options: `mangohud %command%` |
| Try another CPU scheduler | `scxctl switch -s scx_bpfland -m gaming` (set the boot default in `/etc/scx_loader/config.toml`) |

## Troubleshooting

**Black screen or no login screen after reboot.** Press **Ctrl+Alt+F2** for a text login. Then `sudo systemctl disable sddm`, reboot, log in on the text screen, and start the desktop with `niri-session`. Send the end of `~/dive.sh-install.log` to figure out what broke.

**Sidebar missing.** Open a terminal (Super+Enter) and run `qs -c pond-shell` to see its error messages.

**CachyOS kernel won't boot.** In the GRUB menu, pick **Advanced options** → the `linux-cachyos-lts` kernel (or plain `linux`).

**`./dive.sh desktop` stops with `[FAILED]`.** Pond changed something one of the patches relies on (this only happens after changing `_commit`). Set `_commit` back to the previous value, or update the pattern in `desktop/patch.py`.
