// Dynamite V4 — Standalone Dynamic Island for Hyprland (Quickshell 0.3.2)
// Entry point: Backend services + 3-satellite DynamicIsland + SettingsWindow + IPC.
// Run with: quickshell -c dynamite  (or: quickshell -p <path-to-this-folder>)

import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root

    property bool _settingsEverOpened: false

    Backend {
        id: backendService
        onShowSettingsChanged: if (showSettings) root._settingsEverOpened = true
    }
    DynamicIsland { backend: backendService }

    // Native Quickshell LazyLoader: zero startup cost, load-once on first open (never destroys PanelWindow)
    LazyLoader {
        active: root._settingsEverOpened
        component: SettingsWindow { backend: backendService }
    }

    // Callable via: qs ipc -c dynamite call dynamite <method> [args...]
    IpcHandler {
        target: "dynamite"

        function toggleControlCenter(): void { backendService.openPopup("controlCenter"); }
        function openControlCenterSubPage(page: string): void {
            backendService.activePopup = "controlCenter";
            backendService.openCcSubPage(page);
        }
        function toggleMedia(): void { backendService.openPopup("media"); }
        function toggleCalendar(): void { backendService.openPopup("calendar"); }
        function toggleThemeSwitcher(): void { backendService.openPopup("themeSwitcher"); }
        function toggleClipboard(): void { backendService.openPopup("clipboard"); }
        function toggleSettings(page: string): void {
            if (backendService.showSettings) backendService.showSettings = false;
            else backendService.openSettings(page || "bar");
        }
        function closeAll(): void {
            backendService.showSettings = false;
            backendService.closePopup();
        }

        // Theme & layout controls
        function setTheme(themeId: string): void {
            Theme.applyTheme(themeId);
            backendService.saveSettings();
        }
        function setCustomAccent(hex: string): void {
            Theme.customAccent = hex;
            backendService.saveSettings();
        }
        function toggleLiquidGlass(): void {
            Theme.liquidGlass = !Theme.liquidGlass;
            backendService.saveSettings();
        }
        function setLiquidGlass(enabled: bool): void {
            Theme.liquidGlass = enabled;
            backendService.saveSettings();
        }
        function addTile(id: string): void { backendService.addTile(id); }
        function removeTile(id: string): void { backendService.removeTile(id); }
        function resetLayout(): void { backendService.resetLayout(); }

        // Hardware & OSDs
        function showOsd(kind: string, percent: int): void {
            backendService.triggerOsd(kind, Math.max(0, Math.min(100, percent)) / 100.0, false);
        }
        function flashDemo(kind: string, title: string, subtitle: string, hex: string): void {
            backendService.triggerFlash(kind, kind === "color" ? "colorize" : "check_circle", title, subtitle, hex);
        }
        function volumeUp(): void { backendService.adjustVolume(0.05); }
        function volumeDown(): void { backendService.adjustVolume(-0.05); }
        function volumeMute(): void { backendService.toggleMute(); }
        function brightnessUp(): void { backendService.adjustBrightness(0.05); }
        function brightnessDown(): void { backendService.adjustBrightness(-0.05); }

        // V4 Live Activities & Tools
        function pickColor(): void { backendService.pickColor(); }
        function screenshotRegion(): void { backendService.screenshotRegion(); }
        function toggleRecording(): void { backendService.toggleRecording(); }
        function startTimer(minutes: int): void { backendService.startTimer(minutes); }
        function resetTimer(): void { backendService.resetTimer(); }
        function cyclePowerProfile(): void { backendService.cyclePowerProfile(); }
        function toggleCaffeine(): void { backendService.toggleCaffeine(); }
    }
}
