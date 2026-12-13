# MrWhoKnows' Linux Workflow/Rice

## dwm on X11

### Packages

```sh
pacman -S git vim ranger alacritty make sxhkd dmenu lynx feh zsh pulseaudio pulseaudio-alsa pavucontrol alsa-utils xorg-xinit mesa xf86-video-amdgpu otf-font-awesome ttf-joypixels
```

### Other setup

1. OhMyZsh
1. VimPlug
1. GTK Themes
1. Icons and Cursor Themes
1. Screen Tearing Fix

## Hyprland on Arch

This Wayland session uses Hyprland 0.57 Lua, the master layout, and the warm charcoal, dusty rose, and olive palette from [mrwhoknows.com](https://mrwhoknows.com). The existing X11 setup still starts on tty2.

```sh
./install.sh                     # Preview
./install.sh --apply --packages  # Upgrade Arch, install dependencies, and deploy configs
./install.sh --apply             # Deploy configs only when dependencies are already installed
```

Sign in on a free TTY other than tty2 and run `start-hyprland`. For the first trial, log out of dwm before starting Hyprland so the notification daemon and desktop portal can bind to the new session. Search for **Power menu** and choose **Logout** to return to the TTY.

The installer prints a deployment ID when it changes files. Run `./install.sh --restore <backup-id>` to restore the files and symlinks from that deployment and remove files it added. Restore newer deployments first. The installer stops if any file in that deployment was edited afterward. Backups live under `${XDG_STATE_HOME:-~/.local/state}/hypr-workstation`. Restore covers configuration files. Package changes and clipboard data are managed separately.

Alacritty shares one configuration across Hyprland, dwm, and app-launcher entry points. Rofi, Dunst, GTK app surfaces, and X11 resources use the same warm background, ink, and rose selection colors. New app windows pick up the installed theme. The X11 startup script loads `.Xresources` on the next dwm login.

### Daily shortcuts

The Hyprland touchpad uses natural scrolling. Drag two fingers up to move page content up. Mouse wheels use the standard direction. The touchpad setting is `input.touchpad.natural_scroll` in `.config/hypr/hyprland.lua`.

| Keyboard | Trackpad or bar | Action |
| --- | --- | --- |
| Super+1–9, Super+Tab | Three-finger horizontal swipe or click a workspace | Switch workspace or return to the previous one |
| Super+Shift+1–9 | | Send a window to a workspace |
| Super+Ctrl+Space | Four fingers up | Search open windows |
| Super+grave | Four fingers down | Toggle the scratch terminal |
| Super+F1 | | Find controls and the shortcut reference |
| Super+Alt+1 / 2 / 3 | | Open Zed / Alacritty / Brave on workspace 1 / 2 / 3 |
| Super+P or Super+F12 | Click **Search** | Search apps, open windows, and desktop actions |
| Alt+Space | | Run a command |
| Super+V | Search for **Clipboard history** | Copy an earlier text item |
| Brightness and volume keys | Scroll over **Light** or **Vol** | Adjust the backlight or default audio output |
| Print / Super+Print | | Capture the desktop / choose full, region, or active window |
| Super+Ctrl+L / Super+Shift+E | Search for **Power menu** | Lock / power controls |

Clipboard history stores up to 100 text entries across logins. Delete individual items or wipe the history from **Tools**. Screenshots save under the XDG Pictures directory in `Screenshots` and copy as images. Search for **Toggle night light** to switch the display to or from 4200 K. The display locks after five idle minutes and turns off after ten.

### Waybar and wallpaper

Run this command from a terminal inside Hyprland to restart the bar for the current session.

```sh
"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/workstation/desktop" bar restart
```

Waybar starts visible. The manual Hyprland session can inherit `GDK_BACKEND=x11` from the X11 environment, which makes Waybar exit with “Bar need to run under Wayland.” The session starts Waybar with GTK’s Wayland backend. Look for individual helper logs, including `waybar.log`, `systemd-environment.log`, and `wallpaper.log`, under `${XDG_STATE_HOME:-$HOME/.local/state}/hypr-workstation/sessions/$HYPRLAND_INSTANCE_SIGNATURE/`.

The wallpaper uses local images and the site’s offline schedule. Dawn starts at 05:30, morning at 07:30, midday at 11:00, golden hour at 16:00, dusk at 18:00, and night at 19:45. It refreshes at phase changes, after resume, and when a display connects. Check a fixed time with `"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/workstation/wallpaper" phase 05:30`.

### Existing bindings

- **Window management** keeps Super+J/K for focus, Super+H/L for master width, Super+I/D for master count, Super+Shift+Return for promote to master, and Super+Shift+C for close. Super+T/C/M selects left master, centered master, or monocle. Super+Space and Super+Ctrl+comma/period switch between master and monocle. Super+Shift+Space floats the focused window, and Super+Shift+F toggles fullscreen. Hold Super and drag with the left or right button to move or resize a window. Super+middle-click toggles floating.
- **Monitors and bar** use Super+comma/period to focus the display to the left/right and Super+Shift+comma/period to send a window there. Super+B toggles Waybar. Caps Lock and Escape are swapped, and Menu maps to Super.
- **Apps and utilities** keep Super+Return/F11 for a terminal (Alacritty), Super+E for Thunar, Super+W for Brave, Super+Shift+W for Firefox, Super+Z for emoji, and Super+F10 for removable drives. Super+A launches `~/Desktop/Android.desktop`. Super+X and Super+Shift+X invoke the installed scrcpy and ADB helpers from `~/.local/bin/scripts`. The media keys keep their playback, mail, Dropbox, Spotify, and calculator actions. Mail falls back to Brave when Chromium is unavailable.
- **dwm-only behavior** includes viewing or assigning multiple tags at once (Super+Ctrl+1–9, Super+Ctrl+Shift+1–9, Super+0, Super+Shift+0), alternate tag labels (Super+N), and the floating, centered-floating-master, and deck layouts (Super+F/U/O). Those chords are unassigned in the Hyprland session. Standard workspace clicks switch workspaces.

### First-session checks

Run `hyprctl configerrors` after launch. Try the keyboard and trackpad shortcuts, then check lock and resume, brightness, screenshots, notifications, and browser screen sharing. Screen sharing uses PipeWire and the Hyprland portal. Audio controls use the default PulseAudio-protocol output and work with PulseAudio or PipeWire's PulseAudio server, so this installer does not require changing the existing audio server.
