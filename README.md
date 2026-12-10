# Dynamite — Standalone Dynamic Island for Hyprland (Quickshell)

A smooth, 144 Hz-optimized **3-Satellite Dynamic Island** built in QML for **Hyprland** and **Quickshell**, inspired by saneAspect's Dynamite showcase (*"My Quickshell Dynamic Island just got 10x better."*).

Featuring pure `#000000` pills with single-pass `RectangularShadow` depth, an optional **Liquid Glass** refractive blur mode (real Hyprland Kawase vibrancy backdrop blur + specular rim bevel), zero per-frame Wayland surface resizes, clean top window clearance (`exclusiveZone`), tactile scroll & click gestures, a modular drag-and-resize Bento Control Center, drill-down hardware sub-pages, 7 live themes + custom accent overrides, and zero-lag spring morphs.

---

## Screenshots

### Liquid Glass Mode (Real Hyprland Kawase Blur + Specular Rim)
![Liquid Glass Idle Island](assets/screenshots/11-liquid-glass-idle.png)

| Liquid Glass Control Center | Liquid Glass Settings & Appearance |
| :---: | :---: |
| ![Liquid Glass Control Center](assets/screenshots/12-liquid-glass-cc.png) | ![Liquid Glass Settings](assets/screenshots/15-liquid-glass-settings.png) |

| Liquid Glass Display Sub-Page | Liquid Glass Calendar + Focus Timer |
| :---: | :---: |
| ![Liquid Glass Display](assets/screenshots/16-liquid-glass-display.png) | ![Liquid Glass Calendar](assets/screenshots/17-liquid-glass-calendar.png) |

### Classic Pitch-Black Mode — Idle 3-Satellite Island
![Idle Dynamic Island](assets/screenshots/01-idle.png)

### Modular Bento Control Center — Gruvbox Material & Horizon
| Gruvbox Material | Horizon |
| :---: | :---: |
| ![Control Center Gruvbox](assets/screenshots/02-control-center-gruvbox.png) | ![Control Center Horizon](assets/screenshots/03-control-center-horizon.png) |

### Hardware Drill-Down Sub-Pages
| Display & Night Light | Bluetooth (Connected / Saved / Nearby) |
| :---: | :---: |
| ![Display Sub-Page](assets/screenshots/04-display-subpage.png) | ![Bluetooth Sub-Page](assets/screenshots/05-bluetooth-subpage.png) |

### Standalone Media Popup & Full Month Calendar
| Standalone Media Popup | Full Month Calendar + Focus Timer |
| :---: | :---: |
| ![Media Popup](assets/screenshots/06-media-popup.png) | ![Calendar](assets/screenshots/07-calendar.png) |

### Live Theme Switcher Carousel (7 Presets including Liquid Glass)
![Theme Switcher](assets/screenshots/14-liquid-glass-themes.png)

### Settings & Interactive Control Center Grid Editor
| Bar & Island Geometry | Drag-and-Resize Control Center Grid |
| :---: | :---: |
| ![Settings Bar](assets/screenshots/09-settings-bar.png) | ![Settings Grid Editor](assets/screenshots/10-settings-grid.png) |

---

## Features

### 3-Satellite Dynamic Island & Tactile Gestures
| Satellite | Hover | Left-Click | Middle-Click | Scroll Wheel | Right-Click |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Left (Album Art Circle)** | Subtle scale | Standalone **Media Player Popup** (blurred art, seek bar, multi-player switcher) | Play / Pause | Previous / Next track | Settings (`Bar & Island`) |
| **Center (Clock Pill)** | **7-day fading Date Strip** (110 ms intent delay) | **Full Month Calendar** + quick **Focus Timer** (`5m`/`15m`/`25m`) | **Theme Switcher Carousel** (6 presets + keyboard arrows/Enter) | Switch Hyprland workspaces (`e-1`/`e+1`) | Settings (`Bar & Island`) |
| **Right (Status Circle)** | Subtle scale | Modular **Bento Control Center** | Searchable **Clipboard History** | Volume ±5% · `Shift`+Scroll: Brightness ±5% | Settings (`Control Center`) |

- **Live Morphs**: Brightness/Volume **OSD capsule**, **Color Swatch `#HEX` flash pill**, **Screenshot/Copied flash**, searchable **`cliphist` Clipboard History**, **Notification Toast**, **Live Recording `MM:SS` badge**, **Focus Timer badge**, **Caffeine indicator**, and **Polkit Auth** dialog.
- **Window-Friendly & Fullscreen-Safe**: Reserves a clean `~48 px` top `exclusiveZone` (toggleable in Settings → `Bar & Island` → `Reserve top space`) so tiled windows never sit underneath the island, while using `WlrLayer.Top` so fullscreen games and videos remain unobstructed.

### Modular Bento Control Center & Sub-Pages
- Default 7-column layout: **Wi-Fi**, **Bluetooth**, **accent-tinted Now Playing**, **Display** (smooth brightness ramping), **Sound**, and live **Notifications**.
- **Addable Modular Tiles** (via Settings → Control Center grid editor, `5–9` columns):
  - **Power Profile** (`Power Saver` / `Balanced` / `Performance` via `UPower.PowerProfiles`)
  - **Caffeine** (keep screen awake via native Wayland `IdleInhibitor`)
  - **Focus Timer** (Pomodoro countdown)
  - **Capture Tools** (`Shot`, `Rec`, `Pick`)
  - **Clipboard** (`cliphist` history)
  - **System Stats** (zero-idle-cost CPU %, RAM GB, CPU Temp °C)
  - **Peace (DND)**, **Night Light**, **Game Mode**, **Lock**
- **Drill-Down Sub-Pages**:
  - **Bluetooth**: Connected (with battery %), Saved, and live-scanning Nearby (`Quickshell.Bluetooth`).
  - **Display**: Per-monitor brightness, `1.0x–2.0x` scale chips, Resolution/Hz picker, and **Night Light** Kelvin slider (`hyprsunset`).
  - **Sound**: Master output, native **Microphone** slider + mute, **Per-App PipeWire stream mixer**, and output sink switcher.
  - **Wi-Fi**: Active network + nearby scanner (`nmcli`).

### 144 Hz Performance Architecture
- **Zero per-frame Wayland surface resizes**: Static `PanelWindow` surface envelope eliminates `zwlr_layer_surface_v1.set_size` and EGL buffer reallocations during spring morphs.
- **Decoupled popup layouts & fixed `StatusCircle`**: Inner layouts and `MultiEffect` blur FBOs never resize during spring animations; `StatusCircle` stays pinned to `barHeight × barHeight`.
- **Single-pass `RectangularShadow` & downscaled blur sources**: Crisp ambient drop shadows and `160×160` blur textures keep render times under the 144 Hz frame budget (`< 7 ms`).
- **Load-once lazy loading**: `SettingsWindow` (`LazyLoader`) and `ControlCenterSubPages` load only on first open and never destroy live Wayland surfaces on close.

---

## Installation

### 1. Prerequisites (Arch / CachyOS)

**Required:**
```bash
sudo pacman -S hyprland quickshell networkmanager brightnessctl wireplumber
```
*(Or build the latest Quickshell against your current Qt version from AUR: `yay -S aur/quickshell-git`)*

**Optional (for Capture Tools, Clipboard, Night Light, and Lock tiles):**
```bash
sudo pacman -S grim slurp wl-clipboard cliphist wf-recorder hyprpicker hyprsunset hyprlock
```

### 2. Clone & Install
```bash
git clone https://github.com/nadeemsahu/dynamite.git
cd dynamite
chmod +x install-island.sh
./install-island.sh
```

This installs:
- `~/.config/quickshell/dynamite/` (all QML modules)
- `~/.local/share/fonts/` (`Inter.ttf` and `MaterialSymbolsRounded.ttf`) and refreshes `fc-cache`

### 3. Run & Autostart on Hyprland

Test it immediately:
```bash
quickshell -c dynamite
```

To autostart with Hyprland, add this line to `~/.config/hypr/hyprland.conf`:
```ini
exec-once = quickshell -c dynamite
```

---

## Optional Hyprland IPC Keybinds

Add any of these to `~/.config/hypr/hyprland.conf`:

```ini
bind = SUPER, C, exec, qs ipc -c dynamite call dynamite toggleControlCenter
bind = SUPER, M, exec, qs ipc -c dynamite call dynamite toggleMedia
bind = SUPER, D, exec, qs ipc -c dynamite call dynamite toggleCalendar
bind = SUPER, V, exec, qs ipc -c dynamite call dynamite toggleClipboard
bind = SUPER, T, exec, qs ipc -c dynamite call dynamite toggleThemeSwitcher
bind = SUPER, G, exec, qs ipc -c dynamite call dynamite toggleLiquidGlass
bind = SUPER, COMMA, exec, qs ipc -c dynamite call dynamite toggleSettings bar
bind = SUPER SHIFT, S, exec, qs ipc -c dynamite call dynamite screenshotRegion
bind = SUPER SHIFT, R, exec, qs ipc -c dynamite call dynamite toggleRecording
bind = SUPER SHIFT, C, exec, qs ipc -c dynamite call dynamite pickColor
bindel = , XF86AudioRaiseVolume, exec, qs ipc -c dynamite call dynamite volumeUp
bindel = , XF86AudioLowerVolume, exec, qs ipc -c dynamite call dynamite volumeDown
bindl  = , XF86AudioMute, exec, qs ipc -c dynamite call dynamite volumeMute
bindel = , XF86MonBrightnessUp, exec, qs ipc -c dynamite call dynamite brightnessUp
bindel = , XF86MonBrightnessDown, exec, qs ipc -c dynamite call dynamite brightnessDown
```

---

## Troubleshooting

- **Qt ABI mismatch warning** (`Quickshell was built against Qt X but the system has updated to Qt Y`): Rebuild Quickshell against your current Qt version with `yay -S aur/quickshell-git` (or update via `sudo pacman -Syu` once your distro pushes the rebuilt package).
- **Resetting layout or settings**: Open **Settings → System → Reset to Defaults**, or delete `~/.config/quickshell/dynamite/settings.json` and restart `quickshell -c dynamite`.
- **Fonts not showing icons**: Run `fc-cache -fv ~/.local/share/fonts` and restart Quickshell.
