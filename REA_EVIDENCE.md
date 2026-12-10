# REA Evidence & Verification Ledger — Dynamite V3

Target video: *"My Quickshell Dynamic Island just got 10x better."* by saneAspect (`https://www.youtube.com/watch?v=Ob98KFByTec`, 24m 14s).

## Full-Video Analysis (1080p60 + Original English Audio)
All 6 segments (00:00–24:14) were watched end-to-end with audio and verified against 1080p lossless keyframes:
- **00:00–00:15**: Intro showcase of the 3-satellite island, Control Center morph, Hover Date Strip morph, and Left Media Popup morph.
- **01:55–06:10**: Origin of the right-hand iPhone Duo–inspired Status Circle (symmetrical top-to-bottom battery arc ring around centered Wi-Fi icon) and symmetrical left-hand Album Art Circle.
- **07:10–11:45**: Standalone Media Popup vs Control Center Now Playing tile; theme switching (`gruvbox-material`, `horizon`, `tangerine`, `nightfox`, `industrial`) and why Control Center album art uses an accent color tint while the standalone popup uses blurred natural art + dark scrim.
- **15:30–17:10**: Center Clock -> Hover Date Strip -> Full Month Calendar; Control Center Bluetooth drill-down (Connected / Saved / Nearby scanning) and Display drill-down (per-monitor brightness, `1.0x–2.0x` scale chips, Resolution dropdown, Night Light Kelvin slider).
- **17:10–20:30**: Settings -> Bar & Island values and Control Center interactive drag-and-drop & resize grid editor (`5–9` columns, Tidy / Undo / Reset, adaptive vertical/compact tiles, Add a control tray).
- **20:50–23:55**: Polkit authentication dialog morphing from the center pill, single-row aligned sub-page header fix, and smooth brightness ramping + center-pill OSD capsule.

## Live Hyprland & Quickshell 0.3.2 Verification
- Tested directly under live Hyprland (`eDP-1`, 1920×1080 @ 144 Hz) on Quickshell 0.3.2 with zero QML errors or layout warnings.
- Visually inspected `grim` captures across: Idle 3-satellite island, Full Month Calendar, Standalone Media Popup (live MPRIS), Control Center default 7-col bento grid (live Wi-Fi, Bluetooth, PipeWire, Brightness, MPRIS), Bluetooth sub-page, Display sub-page, Brightness OSD capsule, Theme Switcher carousel, Horizon live re-theme, Settings Bar & Island, Settings Control Center Grid Editor, and Settings Appearance.
