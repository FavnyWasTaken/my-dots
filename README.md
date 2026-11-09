<div align="center">

# ✦ My Dots
<img width="2557" height="1437" alt="image" src="https://github.com/user-attachments/assets/ba142651-b99b-41b0-b801-e2f5e1403c9d" />

### Arch / CachyOS · Hyprland · Caelestia

Personal desktop setup bundled into one install script. Fresh install, a couple of commands, and the shell, apps, configs, themes, and bootloader look are ready to go.

[![Arch Linux](https://img.shields.io/badge/OS-Arch%20Linux-1793D1?logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![Hyprland](https://img.shields.io/badge/WM-Hyprland-58E1FF)](https://hyprland.org/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

> [!NOTE]
> This setup is designed for Arch-based systems, especially CachyOS and Arch Linux. Other distributions are not supported.

## ✨ What’s included

- **Caelestia shell** v2.5.0, plus 17 upstream commits from my [`my-caelestia-shell`](https://github.com/FavnyWasTaken/my-caelestia-shell) fork (`custom` branch)
- Hyprland configuration written in Lua
- Kitty, Fish, Starship, Neovim, Yazi, and Fastfetch
- EasyEffects, MPD, mpDris2, and ncmpcpp
- Equibop and nwg-look settings
- Dark GTK, Qt, and browser themes
- Monocraft font, custom cursor, and Papirus-Dark icons
- Custom **pixel-cyberpunk** SDDM theme
- Custom Limine bootloader styling: font, palette, and splash screen
- Animated wallpaper service using mpvpaper
- Package lists for the full setup

The overall theme is monochrome, with subtle dark-green shades.

## 🚀 Installation

Create a normal user account and log in to a graphical session. CachyOS with Hyprland is the easiest starting point.

```bash
sudo pacman -S --needed git
git clone https://github.com/FavnyWasTaken/my-dots.git ~/my-dots
cd ~/my-dots
chmod +x install.sh
./install.sh
```

When the script finishes, reboot to load the new setup.

> [!WARNING]
> The installer changes system and user configuration. Review the script and package lists before running it, especially on a system you already use.

## 💻 System requirements and usage

- Installed system size: approximately **14.1 GB**
- Installation time: approximately **10–15 minutes** under the conditions described below
- Idle RAM usage: approximately **2.3–2.9 GB**, without `gpu-screen-recorder`

The installation-time estimate assumes an internet connection of at least 80 Mbps and a drive read speed of at least 2000 MB/s.

## 🛠️ Troubleshooting

<details>
<summary><strong>RAM usage keeps increasing after login</strong></summary>

The setup starts continuous local screen recording with `gpu-screen-recorder`. To disable it, open:

```text
~/.config/hypr/hyprland/execs.lua
```

Find the replay-buffer command around lines 38–41 and comment it out or remove it:

```lua
-- Replay buffer
hl.exec_cmd("gpu-screen-recorder -w screen -s 2560x1440 -f 60 -a default_output -c mp4 -r 1800 -restart-replay-on-save yes -bm cbr -q 20000 -o /home/favny/Videos/Replays")
```

Then re-enter the session. If you keep the feature enabled, press **SUPER + F1** to save a replay. The original configuration points to `~/Videos/Replays`.

</details>

<details>
<summary><strong>Caelestia shell theme does not change correctly</strong></summary>

On slower SSDs or HDDs, restarting the shell service may help:

```bash
systemctl --user restart quickshell-caelestia.service
```

Then try changing the theme again.

</details>

<details>
<summary><strong>Music widget shows no covers or “Unknown”</strong></summary>

Check that `python-mutagen` is installed and that your music files have metadata tags. Untagged files may appear as “Unknown.”

</details>

## 🎵 Music setup

The music files are not included in this repository. They are several gigabytes in size and are not mine to redistribute. The script configures MPD, mpDris2, and ncmpcpp.

After copying your music to `~/Music`, run:

```bash
mpc clear
mpc update
mpd add /
```

Open ncmpcpp with **SUPER + M**. Use **TAB** to switch views and browse albums, playlists, and your music library.

## 📦 Support

These dotfiles are intended for Arch-based distributions. CachyOS and Arch Linux are the recommended systems; other Arch-based distributions may need adjustments.

Windows, Ubuntu, Gentoo, NixOS, and other non-Arch distributions are not supported.

- Found a critical vulnerability or a reproducible bug? [Open an issue](https://github.com/FavnyWasTaken/my-dots/issues).
- For small configuration questions, please check the relevant config and logs first.

## 🙏 Credits

- [caelestia-dots/shell](https://github.com/caelestia-dots/shell) — the shell this setup is built around
- [Darkkal44/qylock](https://github.com/Darkkal44/qylock) — base for the SDDM theme; licensed under GPL
- [Monocraft](https://github.com/IdreesInc/Monocraft) — font
- The authors and maintainers of the packages used by this setup

## 📄 License

My own work is licensed under the [MIT License](LICENSE).

The SDDM theme in `sddm/pixel-cyberpunk` retains its upstream GPL license. Third-party fonts, images, and videos belong to their respective authors.

