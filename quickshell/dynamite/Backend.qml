// Dynamite V4 — Reactive System & Hardware Backend
// Native Quickshell 0.3.2 services: MPRIS (multi-player), PipeWire (sinks + mic + per-app streams),
// UPower + PowerProfiles, Bluetooth, Notifications, Polkit, Hyprland workspaces, plus cliphist,
// wf-recorder, grim/slurp, hyprpicker, hyprsunset, smooth brightness ramping, Focus Timer & Telemetry.

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import Quickshell.Services.Polkit
import Quickshell.Bluetooth
import QtQuick

Item {
    id: root

    // =========================================================================
    // 1. UI / Popup State Machine
    // =========================================================================
    // "" | "calendar" | "media" | "controlCenter" | "themeSwitcher" | "clipboard" | "polkit"
    property string activePopup: ""
    // "" | "bluetooth" | "display" | "wifi" | "sound"
    property string ccSubPage: ""
    property bool showSettings: false
    property string settingsInitialPage: "bar"

    // Center-pill OSD state (Volume / Brightness / Mute)
    property bool osdVisible: false
    property string osdKind: "volume"       // "volume" | "brightness"
    property real osdValue: 0.5             // 0..1
    property bool osdMuted: false

    // Center-pill Action Flash state (Color Swatch / Screenshot / Copied / Timer Done)
    property bool flashVisible: false
    property string flashKind: "info"       // "info" | "color" | "screenshot"
    property string flashIcon: "check_circle"
    property string flashTitle: ""
    property string flashSubtitle: ""
    property string flashColor: ""

    // Top-island notification toast state
    property var toastNotification: null
    property bool toastVisible: false

    property bool _allowOsd: false
    property real _lastKnownVol: -1
    property bool _lastKnownMute: false
    property real _lastKnownBri: -1

    function openPopup(name) {
        if (activePopup === name) {
            closePopup();
            return;
        }
        osdVisible = false;
        toastVisible = false;
        flashVisible = false;
        ccSubPage = "";
        activePopup = name;
        if (name === "controlCenter") {
            // Defer non-critical subprocess spawns past the opening spring animation frames
            ccOpenRefreshTimer.restart();
        } else if (name === "clipboard") {
            refreshClipboard();
        }
    }

    Timer {
        id: ccOpenRefreshTimer
        interval: 220
        onTriggered: {
            if (root.activePopup !== "controlCenter") return;
            root.refreshWifi();
            root.refreshMonitors();
            root.refreshBrightness();
            root.refreshStats();
            root.refreshClipboard();
        }
    }

    function closePopup() {
        if (activePopup === "polkit" && polkitAgent.isActive) return;
        activePopup = "";
        ccSubPage = "";
        setBtScanning(false);
    }

    function openCcSubPage(page) {
        ccSubPage = page;
        if (page === "bluetooth") setBtScanning(true);
        else setBtScanning(false);
        if (page === "display") refreshMonitors();
        if (page === "wifi") scanWifi();
    }

    function closeCcSubPage() {
        ccSubPage = "";
        setBtScanning(false);
    }

    function openSettings(page) {
        if (page) settingsInitialPage = page;
        closePopup();
        showSettings = true;
        refreshStats();
    }

    function triggerOsd(kind, value, mutedFlag) {
        flashVisible = false;
        osdKind = kind;
        osdValue = Math.max(0, Math.min(1, value));
        osdMuted = !!mutedFlag;
        osdVisible = true;
        osdHideTimer.restart();
    }

    function triggerFlash(kind, icon, title, subtitle, colorHex) {
        osdVisible = false;
        flashKind = kind || "info";
        flashIcon = icon || "check_circle";
        flashTitle = title || "";
        flashSubtitle = subtitle || "";
        flashColor = colorHex || "";
        flashVisible = true;
        flashHideTimer.restart();
    }

    Timer {
        id: osdHideTimer
        interval: 1800
        onTriggered: root.osdVisible = false
    }

    Timer {
        id: flashHideTimer
        interval: 2800
        onTriggered: root.flashVisible = false
    }

    Timer {
        id: osdArmTimer
        interval: 1500
        running: true
        onTriggered: root._allowOsd = true
    }

    // =========================================================================
    // 2. Multi-Player MPRIS Media Service (Quickshell.Services.Mpris)
    // =========================================================================
    readonly property var playerList: Mpris.players.values ? Mpris.players.values : []
    property int selectedPlayerIndex: -1    // -1 = auto (prefer playing)

    readonly property var activePlayer: {
        var list = playerList;
        if (!list || list.length === 0) return null;
        if (selectedPlayerIndex >= 0 && selectedPlayerIndex < list.length && list[selectedPlayerIndex]) {
            return list[selectedPlayerIndex];
        }
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying) return list[i];
        }
        for (var j = 0; j < list.length; j++) {
            if (list[j] && list[j].trackTitle && list[j].trackTitle !== "") return list[j];
        }
        return list[0];
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool playing: activePlayer ? activePlayer.isPlaying : false
    readonly property string trackTitle: activePlayer && activePlayer.trackTitle ? activePlayer.trackTitle : ""
    readonly property string trackArtist: activePlayer && activePlayer.trackArtist ? activePlayer.trackArtist : ""
    readonly property string trackAlbum: activePlayer && activePlayer.trackAlbum ? activePlayer.trackAlbum : ""
    readonly property string trackArtUrl: activePlayer && activePlayer.trackArtUrl ? activePlayer.trackArtUrl : ""
    readonly property string playerIdentity: activePlayer && activePlayer.identity ? activePlayer.identity : ""
    readonly property real trackLength: (activePlayer && activePlayer.length > 0) ? activePlayer.length : 0
    readonly property bool canSeek: activePlayer ? activePlayer.canSeek : false
    property real trackPosition: 0

    function cyclePlayer() {
        if (playerList.length <= 1) return;
        var cur = playerList.indexOf(activePlayer);
        selectedPlayerIndex = (cur + 1) % playerList.length;
        syncMediaPosition();
    }

    function selectPlayer(idx) {
        if (idx >= 0 && idx < playerList.length) {
            selectedPlayerIndex = idx;
            syncMediaPosition();
        }
    }

    onActivePlayerChanged: syncMediaPosition()

    function syncMediaPosition() {
        if (activePlayer && activePlayer.positionSupported) {
            trackPosition = Math.max(0, activePlayer.position);
        } else {
            trackPosition = 0;
        }
    }

    Timer {
        interval: 1000
        running: root.hasPlayer && (root.playing || root.activePopup === "media" || root.activePopup === "controlCenter")
        repeat: true
        onTriggered: root.syncMediaPosition()
    }

    function mediaPlayPause() {
        if (!activePlayer) return;
        if (activePlayer.canTogglePlaying) activePlayer.togglePlaying();
        else if (activePlayer.isPlaying && activePlayer.canPause) activePlayer.pause();
        else if (activePlayer.canPlay) activePlayer.play();
    }
    function mediaNext() { if (activePlayer && activePlayer.canGoNext) activePlayer.next(); }
    function mediaPrev() { if (activePlayer && activePlayer.canGoPrevious) activePlayer.previous(); }

    function mediaSeek(seconds) {
        if (!activePlayer || !activePlayer.canSeek) return;
        var clamped = Math.max(0, Math.min(trackLength, seconds));
        activePlayer.position = clamped;
        trackPosition = clamped;
    }

    function formatTime(sec) {
        if (!sec || sec < 0 || isNaN(sec)) return "0:00";
        var total = Math.floor(sec);
        var m = Math.floor(total / 60);
        var s = total % 60;
        return m + ":" + (s < 10 ? "0" + s : s);
    }

    // =========================================================================
    // 3. PipeWire Audio: Sinks + Microphone + Per-App Streams
    // =========================================================================
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource
    readonly property bool pwReady: defaultSink !== null && defaultSink.ready && defaultSink.audio !== null
    readonly property bool micReady: defaultSource !== null && defaultSource.ready && defaultSource.audio !== null

    PwObjectTracker {
        objects: {
            var arr = [];
            if (Pipewire.defaultAudioSink) arr.push(Pipewire.defaultAudioSink);
            if (Pipewire.defaultAudioSource) arr.push(Pipewire.defaultAudioSource);
            var nodes = Pipewire.nodes.values;
            if (nodes) {
                for (var i = 0; i < nodes.length; i++) {
                    var n = nodes[i];
                    if (n && ((n.isSink && !n.isStream) || (n.isStream && n.audio !== null))) {
                        arr.push(n);
                    }
                }
            }
            return arr;
        }
    }

    readonly property var audioSinks: {
        var out = [];
        var nodes = Pipewire.nodes.values;
        if (!nodes) return out;
        for (var i = 0; i < nodes.length; i++) {
            var n = nodes[i];
            if (n && n.isSink && !n.isStream) out.push(n);
        }
        return out;
    }

    readonly property var audioStreams: {
        var out = [];
        var nodes = Pipewire.nodes.values;
        if (!nodes) return out;
        for (var i = 0; i < nodes.length; i++) {
            var n = nodes[i];
            if (n && n.isStream && n.ready && n.audio !== null) out.push(n);
        }
        return out;
    }

    property real _fallbackVolume: 0.5
    property bool _fallbackMuted: false

    readonly property real volume: pwReady ? Math.max(0, Math.min(1.5, defaultSink.audio.volume)) : _fallbackVolume
    readonly property bool muted: pwReady ? defaultSink.audio.muted : _fallbackMuted
    readonly property real micVolume: micReady ? Math.max(0, Math.min(1.5, defaultSource.audio.volume)) : 0.7
    readonly property bool micMuted: micReady ? defaultSource.audio.muted : false

    onVolumeChanged: {
        if (_allowOsd && Math.abs(volume - _lastKnownVol) > 0.005) {
            if (activePopup !== "controlCenter") triggerOsd("volume", Math.min(1, volume), muted);
        }
        _lastKnownVol = volume;
    }

    onMutedChanged: {
        if (_allowOsd && muted !== _lastKnownMute) {
            if (activePopup !== "controlCenter") triggerOsd("volume", Math.min(1, volume), muted);
        }
        _lastKnownMute = muted;
    }

    function setVolume(v) {
        var clamped = Math.max(0, Math.min(1, v));
        if (pwReady) {
            defaultSink.audio.volume = clamped;
            if (defaultSink.audio.muted && clamped > 0) defaultSink.audio.muted = false;
        } else {
            _fallbackVolume = clamped;
            wpctlSetVolProc.level = clamped.toFixed(2);
            if (!wpctlSetVolProc.running) wpctlSetVolProc.running = true;
        }
    }

    function adjustVolume(delta) {
        var target = Math.max(0, Math.min(1, volume + delta));
        setVolume(target);
        triggerOsd("volume", target, muted);
    }

    function toggleMute() {
        if (pwReady) defaultSink.audio.muted = !defaultSink.audio.muted;
        else {
            _fallbackMuted = !_fallbackMuted;
            if (!wpctlMuteProc.running) wpctlMuteProc.running = true;
        }
    }

    function setMicVolume(v) {
        var clamped = Math.max(0, Math.min(1, v));
        if (micReady) {
            defaultSource.audio.volume = clamped;
            if (defaultSource.audio.muted && clamped > 0) defaultSource.audio.muted = false;
        }
    }

    function toggleMicMute() {
        if (micReady) defaultSource.audio.muted = !defaultSource.audio.muted;
    }

    function setStreamVolume(node, v) {
        if (node && node.audio) {
            node.audio.volume = Math.max(0, Math.min(1, v));
            if (node.audio.muted && v > 0) node.audio.muted = false;
        }
    }

    function toggleStreamMute(node) {
        if (node && node.audio) node.audio.muted = !node.audio.muted;
    }

    function setDefaultSink(node) {
        if (!node) return;
        wpctlDefaultSinkProc.sinkId = String(node.id);
        if (!wpctlDefaultSinkProc.running) wpctlDefaultSinkProc.running = true;
    }

    Process {
        id: wpctlSetVolProc
        property string level: "0.50"
        command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", level]
        stdout: StdioCollector {}
    }

    Process {
        id: wpctlMuteProc
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        stdout: StdioCollector {}
    }

    Process {
        id: wpctlDefaultSinkProc
        property string sinkId: ""
        command: ["wpctl", "set-default", sinkId]
        stdout: StdioCollector {}
    }

    // =========================================================================
    // 4. UPower Battery + Native PowerProfiles
    // =========================================================================
    property int _sysfsBattery: -1
    property bool _sysfsCharging: false

    readonly property bool hasBattery: (UPower.displayDevice && UPower.displayDevice.ready && UPower.displayDevice.isPresent) || _sysfsBattery >= 0
    readonly property int battery: {
        if (UPower.displayDevice && UPower.displayDevice.ready && UPower.displayDevice.isPresent) {
            return Math.round(UPower.displayDevice.percentage * 100);
        }
        return _sysfsBattery;
    }
    readonly property bool charging: {
        if (UPower.displayDevice && UPower.displayDevice.ready && UPower.displayDevice.isPresent) {
            return !UPower.onBattery;
        }
        return _sysfsCharging;
    }

    readonly property int powerProfileEnum: PowerProfiles.profile
    readonly property string powerProfile: {
        if (powerProfileEnum === PowerProfile.Performance) return "performance";
        if (powerProfileEnum === PowerProfile.PowerSaver) return "power-saver";
        return "balanced";
    }
    readonly property string powerProfileLabel: {
        if (powerProfile === "performance") return "Performance";
        if (powerProfile === "power-saver") return "Power Saver";
        return "Balanced";
    }
    readonly property string powerProfileIcon: {
        if (powerProfile === "performance") return "bolt";
        if (powerProfile === "power-saver") return "eco";
        return "speed";
    }

    function setPowerProfile(name) {
        if (name === "performance" && PowerProfiles.hasPerformanceProfile) PowerProfiles.profile = PowerProfile.Performance;
        else if (name === "power-saver") PowerProfiles.profile = PowerProfile.PowerSaver;
        else PowerProfiles.profile = PowerProfile.Balanced;
    }

    function cyclePowerProfile() {
        if (powerProfile === "power-saver") setPowerProfile("balanced");
        else if (powerProfile === "balanced" && PowerProfiles.hasPerformanceProfile) setPowerProfile("performance");
        else setPowerProfile("power-saver");
    }

    Process {
        id: batteryFallbackProc
        command: ["sh", "-c", "c=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1); s=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1); echo \"$c|$s\""]
        stdout: StdioCollector {
            id: batOut
            onStreamFinished: {
                var parts = batOut.text.trim().split("|");
                var v = parseInt(parts[0]);
                if (!isNaN(v)) root._sysfsBattery = v;
                root._sysfsCharging = (parts[1] === "Charging" || parts[1] === "Full");
            }
        }
    }

    // =========================================================================
    // 5. V4 Live Activities: Caffeine, Focus Timer, Recording, Screenshot, Color Picker
    // =========================================================================
    property bool caffeineOn: false
    function toggleCaffeine() {
        caffeineOn = !caffeineOn;
        triggerFlash("info", "coffee", caffeineOn ? "Caffeine On" : "Caffeine Off",
            caffeineOn ? "Screen will stay awake" : "Normal sleep restored", "");
    }

    // Focus / Pomodoro Timer
    property bool timerRunning: false
    property bool timerPaused: false
    property int timerSecondsLeft: 0
    property int timerTotalSeconds: 1500

    readonly property bool timerActive: timerRunning || timerPaused
    readonly property string timerDisplay: {
        var m = Math.floor(timerSecondsLeft / 60);
        var s = timerSecondsLeft % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    function startTimer(minutes) {
        var mins = Math.max(1, Math.min(180, minutes || 25));
        timerTotalSeconds = mins * 60;
        timerSecondsLeft = timerTotalSeconds;
        timerRunning = true;
        timerPaused = false;
    }

    function toggleTimerPause() {
        if (!timerActive) {
            startTimer(25);
            return;
        }
        timerRunning = !timerRunning;
        timerPaused = !timerRunning;
    }

    function resetTimer() {
        timerRunning = false;
        timerPaused = false;
        timerSecondsLeft = 0;
    }

    Timer {
        interval: 1000
        running: root.timerRunning
        repeat: true
        onTriggered: {
            if (root.timerSecondsLeft > 1) {
                root.timerSecondsLeft -= 1;
            } else {
                root.timerSecondsLeft = 0;
                root.timerRunning = false;
                root.timerPaused = false;
                root.triggerFlash("info", "timer", "Focus Timer Complete!", "Time for a quick break", "");
            }
        }
    }

    // Screen Recorder (wf-recorder)
    property bool isRecording: false
    property int recordSeconds: 0
    readonly property string recordDisplay: {
        var m = Math.floor(recordSeconds / 60);
        var s = recordSeconds % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    function toggleRecording() {
        if (isRecording) {
            isRecording = false;
            if (!stopRecProc.running) stopRecProc.running = true;
            triggerFlash("info", "videocam_off", "Recording Saved", "~/Videos/dynamite-*.mp4", "");
        } else {
            closePopup();
            recordSeconds = 0;
            isRecording = true;
            startRecDelay.restart();
        }
    }

    Timer {
        id: startRecDelay
        interval: 220
        onTriggered: if (!recProc.running) recProc.running = true
    }

    Timer {
        interval: 1000
        running: root.isRecording
        repeat: true
        onTriggered: root.recordSeconds += 1
    }

    Process {
        id: recProc
        command: ["sh", "-c", "mkdir -p \"$HOME/Videos\" && wf-recorder -f \"$HOME/Videos/dynamite-$(date +%Y%m%d-%H%M%S).mp4\""]
        onExited: root.isRecording = false
    }

    Process {
        id: stopRecProc
        command: ["sh", "-c", "pkill -INT wf-recorder 2>/dev/null || true"]
        stdout: StdioCollector {}
    }

    // Region Screenshot (grim + slurp + wl-copy)
    function screenshotRegion() {
        closePopup();
        shotDelay.restart();
    }

    Timer {
        id: shotDelay
        interval: 220
        onTriggered: if (!shotProc.running) shotProc.running = true
    }

    Process {
        id: shotProc
        command: ["sh", "-c", "mkdir -p \"$HOME/Pictures/Screenshots\"; f=\"$HOME/Pictures/Screenshots/dynamite-$(date +%Y%m%d-%H%M%S).png\"; g=$(slurp 2>/dev/null) || exit 1; grim -g \"$g\" \"$f\" && wl-copy < \"$f\" && basename \"$f\""]
        stdout: StdioCollector {
            id: shotOut
            onStreamFinished: {
                var fname = shotOut.text.trim();
                if (fname !== "") {
                    root.triggerFlash("screenshot", "photo_camera", "Screenshot copied", fname, "");
                }
            }
        }
    }

    // Color Picker (hyprpicker) -> Live Color Swatch Feedback Pill!
    function pickColor() {
        closePopup();
        pickDelay.restart();
    }

    Timer {
        id: pickDelay
        interval: 220
        onTriggered: if (!pickProc.running) pickProc.running = true
    }

    Process {
        id: pickProc
        command: ["sh", "-c", "hyprpicker -a -n 2>/dev/null || true"]
        stdout: StdioCollector {
            id: pickOut
            onStreamFinished: {
                var hex = pickOut.text.trim();
                if (/^#[0-9a-fA-F]{6}$/.test(hex)) {
                    root.triggerFlash("color", "colorize", hex.toUpperCase(), "Copied to clipboard", hex);
                }
            }
        }
    }

    // =========================================================================
    // 6. Clipboard History (cliphist + wl-copy)
    // =========================================================================
    property var clipboardItems: []

    function refreshClipboard() {
        if (!clipListProc.running) clipListProc.running = true;
    }

    function copyClipboardItem(id) {
        if (!id) return;
        clipCopyProc.itemId = String(id);
        if (!clipCopyProc.running) clipCopyProc.running = true;
    }

    function deleteClipboardItem(id) {
        if (!id) return;
        clipDelProc.itemId = String(id);
        if (!clipDelProc.running) clipDelProc.running = true;
    }

    function clearClipboard() {
        if (!clipClearProc.running) clipClearProc.running = true;
    }

    Process {
        id: clipListProc
        command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 40"]
        stdout: StdioCollector {
            id: clipOut
            onStreamFinished: {
                var out = [];
                var lines = clipOut.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i];
                    if (!line) continue;
                    var tab = line.indexOf("\t");
                    if (tab <= 0) continue;
                    out.push({
                        id: line.slice(0, tab).trim(),
                        preview: line.slice(tab + 1).trim()
                    });
                }
                root.clipboardItems = out;
            }
        }
    }

    Process {
        id: clipCopyProc
        property string itemId: ""
        command: ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "--", itemId]
        stdout: StdioCollector {
            onStreamFinished: {
                root.closePopup();
                root.triggerFlash("info", "content_paste", "Copied to clipboard", "Ready to paste", "");
            }
        }
    }

    Process {
        id: clipDelProc
        property string itemId: ""
        command: ["sh", "-c", "cliphist list | grep -E \"^$1\\t\" | cliphist delete 2>/dev/null || true", "--", itemId]
        stdout: StdioCollector {
            onStreamFinished: root.refreshClipboard()
        }
    }

    Process {
        id: clipClearProc
        command: ["sh", "-c", "cliphist wipe 2>/dev/null || true"]
        stdout: StdioCollector {
            onStreamFinished: root.clipboardItems = []
        }
    }

    // =========================================================================
    // 7. Hyprland Workspaces (Quickshell.Hyprland)
    // =========================================================================
    readonly property int activeWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var workspaces: {
        var raw = Hyprland.workspaces.values;
        var out = [];
        if (raw) {
            for (var i = 0; i < raw.length; i++) {
                if (raw[i] && raw[i].id > 0) out.push(raw[i]);
            }
        }
        out.sort(function(a, b) { return a.id - b.id; });
        return out;
    }

    function switchWorkspace(wsId) {
        Hyprland.dispatch("workspace " + wsId);
    }

    function stepWorkspace(delta) {
        Hyprland.dispatch(delta > 0 ? "workspace e+1" : "workspace e-1");
    }

    // =========================================================================
    // 8. Lightweight System Telemetry (CPU / RAM / Temp — zero idle polling!)
    // =========================================================================
    property int cpuPercent: 0
    property int ramPercent: 0
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    property int cpuTempC: 0
    property var _prevCpu: null

    function refreshStats() {
        if (!statsProc.running) statsProc.running = true;
    }

    Timer {
        interval: 2500
        running: root.activePopup === "controlCenter" || root.showSettings
        repeat: true
        onTriggered: root.refreshStats()
    }

    Process {
        id: statsProc
        command: ["sh", "-c", "head -1 /proc/stat; awk '/MemTotal|MemAvailable/{print $1,$2}' /proc/meminfo; cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0"]
        stdout: StdioCollector {
            id: statsOut
            onStreamFinished: {
                var lines = statsOut.text.trim().split("\n");
                if (lines.length < 3) return;
                // CPU line
                var c = lines[0].trim().split(/\s+/);
                if (c.length >= 5) {
                    var idle = (parseInt(c[4]) || 0) + (parseInt(c[5]) || 0);
                    var total = 0;
                    for (var i = 1; i < Math.min(c.length, 9); i++) total += (parseInt(c[i]) || 0);
                    if (root._prevCpu) {
                        var dt = total - root._prevCpu.total;
                        var di = idle - root._prevCpu.idle;
                        if (dt > 0) root.cpuPercent = Math.max(0, Math.min(100, Math.round((1 - di / dt) * 100)));
                    }
                    root._prevCpu = { total: total, idle: idle };
                }
                // RAM lines
                var memTotal = 0; var memAvail = 0;
                for (var j = 1; j < lines.length; j++) {
                    if (lines[j].indexOf("MemTotal:") === 0) memTotal = parseInt(lines[j].split(/\s+/)[1]) || 0;
                    else if (lines[j].indexOf("MemAvailable:") === 0) memAvail = parseInt(lines[j].split(/\s+/)[1]) || 0;
                }
                if (memTotal > 0) {
                    var used = memTotal - memAvail;
                    root.ramPercent = Math.round((used / memTotal) * 100);
                    root.ramTotalGb = memTotal / 1048576.0;
                    root.ramUsedGb = used / 1048576.0;
                }
                // Temp line
                var tRaw = parseInt(lines[lines.length - 1]);
                if (!isNaN(tRaw) && tRaw > 0) {
                    root.cpuTempC = tRaw > 1000 ? Math.round(tRaw / 1000) : tRaw;
                }
            }
        }
    }

    // =========================================================================
    // 9. Bluetooth Service (Native Quickshell.Bluetooth)
    // =========================================================================
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btAvailable: btAdapter !== null
    readonly property bool btOn: btAdapter ? btAdapter.enabled : false
    readonly property bool btDiscovering: btAdapter ? btAdapter.discovering : false
    readonly property var btAllDevices: Bluetooth.devices.values ? Bluetooth.devices.values : []

    readonly property var btConnectedDevices: {
        var out = [];
        for (var i = 0; i < btAllDevices.length; i++) if (btAllDevices[i] && btAllDevices[i].connected) out.push(btAllDevices[i]);
        return out;
    }
    readonly property var btSavedDevices: {
        var out = [];
        for (var i = 0; i < btAllDevices.length; i++) {
            var d = btAllDevices[i];
            if (d && !d.connected && (d.paired || d.bonded)) out.push(d);
        }
        return out;
    }
    readonly property var btNearbyDevices: {
        var out = [];
        for (var i = 0; i < btAllDevices.length; i++) {
            var d = btAllDevices[i];
            if (d && !d.connected && !d.paired && !d.bonded && (d.name || d.address)) out.push(d);
        }
        return out;
    }
    readonly property string btSubtitle: {
        if (!btOn) return "Off";
        if (btConnectedDevices.length > 0) return btConnectedDevices[0].name || btConnectedDevices[0].deviceName || "Connected";
        return "On";
    }

    function toggleBt() { if (btAdapter) btAdapter.enabled = !btAdapter.enabled; }
    function setBtScanning(on) { if (btAdapter && btAdapter.enabled) btAdapter.discovering = !!on; }
    function btConnect(dev) { if (dev) dev.connect(); }
    function btDisconnect(dev) { if (dev) dev.disconnect(); }
    function btPair(dev) { if (dev) dev.pair(); }

    // =========================================================================
    // 10. Notifications & Polkit (Native Quickshell Services)
    // =========================================================================
    property bool peaceMode: false
    property var notificationHistory: []

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: function(n) {
            n.tracked = true;
            root.rebuildNotifications();
            if (!root.peaceMode && Theme.enableNotifToasts && root.activePopup !== "controlCenter") {
                root.toastNotification = n;
                root.toastVisible = true;
                toastTimer.restart();
            }
        }
    }

    function rebuildNotifications() {
        var vals = notifServer.trackedNotifications.values;
        var list = [];
        if (vals) {
            for (var i = vals.length - 1; i >= 0; i--) if (vals[i]) list.push(vals[i]);
        }
        notificationHistory = list;
    }

    Connections {
        target: notifServer.trackedNotifications
        function onValuesChanged() { root.rebuildNotifications(); }
    }

    Timer {
        id: toastTimer
        interval: Theme.notifTimeoutMs
        onTriggered: root.toastVisible = false
    }

    function dismissNotification(n) {
        if (!n) return;
        if (toastNotification === n) toastVisible = false;
        n.dismiss();
        rebuildNotifications();
    }

    function clearAllNotifications() {
        var vals = notifServer.trackedNotifications.values;
        if (vals) {
            var copy = vals.slice();
            for (var i = 0; i < copy.length; i++) if (copy[i]) copy[i].dismiss();
        }
        toastVisible = false;
        rebuildNotifications();
    }

    PolkitAgent {
        id: polkitAgent
        onAuthenticationRequestStarted: root.activePopup = "polkit"
        onIsActiveChanged: {
            if (isActive) root.activePopup = "polkit";
            else if (root.activePopup === "polkit") root.activePopup = "";
        }
    }
    readonly property bool polkitActive: polkitAgent.isActive
    readonly property var polkitFlow: polkitAgent.flow
    function submitPolkit(password) { if (polkitAgent.flow) polkitAgent.flow.submit(password); }
    function cancelPolkit() {
        if (polkitAgent.flow) polkitAgent.flow.cancelAuthenticationRequest();
        if (activePopup === "polkit") activePopup = "";
    }

    // =========================================================================
    // 11. Brightness (Smooth Ramping) & Wi-Fi & Monitors & Night Light
    // =========================================================================
    property real brightness: 0.5
    property real _briTarget: 0.5
    property int _briCur: -1
    property int _briMax: -1
    property bool _briRamping: false

    function refreshBrightness() {
        if (!briCurProc.running) briCurProc.running = true;
        if (_briMax <= 0 && !briMaxProc.running) briMaxProc.running = true;
    }

    function setBrightness(v, showOsdFlag) {
        var clamped = Math.max(0.02, Math.min(1.0, v));
        _briTarget = clamped;
        if (showOsdFlag) triggerOsd("brightness", clamped, false);
        if (!_briRamping) { _briRamping = true; briRampTimer.start(); }
    }

    function adjustBrightness(delta) { setBrightness(_briTarget + delta, true); }

    Timer {
        id: briRampTimer
        interval: 22
        repeat: true
        onTriggered: {
            var diff = root._briTarget - root.brightness;
            if (Math.abs(diff) <= 0.015) {
                root.brightness = root._briTarget;
                root._briRamping = false;
                briRampTimer.stop();
            } else {
                root.brightness += diff * 0.38;
            }
            briSetProc.pendingPct = Math.max(2, Math.round(root.brightness * 100));
            if (!briSetProc.running) {
                briSetProc.pct = briSetProc.pendingPct;
                briSetProc.pendingPct = -1;
                briSetProc.running = true;
            }
        }
    }

    Process {
        id: briCurProc
        command: ["brightnessctl", "g"]
        stdout: StdioCollector {
            id: briCurOut
            onStreamFinished: {
                var v = parseInt(briCurOut.text.trim());
                if (!isNaN(v)) {
                    root._briCur = v;
                    if (root._briMax > 0 && !root._briRamping) {
                        var ratio = v / root._briMax;
                        if (root._allowOsd && root._lastKnownBri >= 0 && Math.abs(ratio - root._lastKnownBri) > 0.015) {
                            if (root.activePopup !== "controlCenter") root.triggerOsd("brightness", ratio, false);
                        }
                        root.brightness = ratio;
                        root._briTarget = ratio;
                        root._lastKnownBri = ratio;
                    }
                }
            }
        }
    }

    Process {
        id: briMaxProc
        command: ["brightnessctl", "m"]
        stdout: StdioCollector {
            id: briMaxOut
            onStreamFinished: {
                var v = parseInt(briMaxOut.text.trim());
                if (!isNaN(v) && v > 0) {
                    root._briMax = v;
                    if (root._briCur >= 0 && !root._briRamping) {
                        var ratio = root._briCur / v;
                        root.brightness = ratio;
                        root._briTarget = ratio;
                        root._lastKnownBri = ratio;
                    }
                }
            }
        }
    }

    Process {
        id: briSetProc
        property int pct: 50
        property int pendingPct: -1
        command: ["brightnessctl", "s", pct + "%"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (briSetProc.pendingPct >= 0 && briSetProc.pendingPct !== briSetProc.pct) {
                    briSetProc.pct = briSetProc.pendingPct;
                    briSetProc.pendingPct = -1;
                    briSetProc.running = true;
                }
            }
        }
    }

    // Wi-Fi
    property bool wifiOn: false
    property string ssid: ""
    property var wifiNetworks: []
    property bool wifiScanning: false

    function refreshWifi() {
        if (!wifiStateProc.running) wifiStateProc.running = true;
        if (wifiOn && !wifiSsidProc.running) wifiSsidProc.running = true;
    }
    function scanWifi() { wifiScanning = true; if (!wifiListProc.running) wifiListProc.running = true; }
    function toggleWifi() {
        wifiOn = !wifiOn;
        wifiToggleProc.enable = wifiOn;
        if (!wifiToggleProc.running) wifiToggleProc.running = true;
    }
    function connectWifi(targetSsid) {
        if (!targetSsid) return;
        wifiConnectProc.targetSsid = targetSsid;
        if (!wifiConnectProc.running) wifiConnectProc.running = true;
    }

    Process {
        id: wifiStateProc
        command: ["nmcli", "-t", "-f", "WIFI", "g"]
        stdout: StdioCollector {
            id: wifiStateOut
            onStreamFinished: root.wifiOn = (wifiStateOut.text.trim() === "enabled")
        }
    }
    Process {
        id: wifiSsidProc
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            id: wifiSsidOut
            onStreamFinished: {
                var found = "";
                var lines = wifiSsidOut.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    if (lines[i].indexOf("yes:") === 0) { found = lines[i].slice(4); break; }
                }
                root.ssid = found;
            }
        }
    }
    Process {
        id: wifiListProc
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            id: wifiListOut
            onStreamFinished: {
                root.wifiScanning = false;
                var seen = {}; var out = [];
                var lines = wifiListOut.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (!line) continue;
                    var parts = line.split(":");
                    if (parts.length < 3) continue;
                    var name = parts[1];
                    if (!name || seen[name]) continue;
                    seen[name] = true;
                    out.push({ active: parts[0] === "yes", ssid: name, signal: parseInt(parts[2]) || 0, secured: (parts[3] || "") !== "" });
                }
                out.sort(function(a, b) { return a.active !== b.active ? (a.active ? -1 : 1) : b.signal - a.signal; });
                root.wifiNetworks = out.slice(0, 10);
            }
        }
    }
    Process {
        id: wifiToggleProc
        property bool enable: true
        command: ["nmcli", "radio", "wifi", enable ? "on" : "off"]
        stdout: StdioCollector { onStreamFinished: root.refreshWifi() }
    }
    Process {
        id: wifiConnectProc
        property string targetSsid: ""
        command: ["nmcli", "dev", "wifi", "connect", targetSsid]
        stdout: StdioCollector { onStreamFinished: root.refreshWifi() }
    }

    // Monitors, Night Light, Game Mode, Peace, Lock
    property var monitors: []
    property bool nightLight: false
    property int nightLightTemp: 3700
    property bool gameMode: false

    function refreshMonitors() { if (!monitorsProc.running) monitorsProc.running = true; }
    function setMonitorScale(monName, newScale) {
        for (var i = 0; i < monitors.length; i++) {
            var m = monitors[i];
            if (m.name === monName) {
                monitorApplyProc.rule = monName + "," + m.width + "x" + m.height + "@" + Math.round(m.refreshRate) + "," + m.x + "x" + m.y + "," + newScale;
                if (!monitorApplyProc.running) monitorApplyProc.running = true;
                break;
            }
        }
    }
    function setMonitorMode(monName, modeStr) {
        for (var i = 0; i < monitors.length; i++) {
            var m = monitors[i];
            if (m.name === monName) {
                monitorApplyProc.rule = monName + "," + modeStr + "," + m.x + "x" + m.y + "," + m.scale;
                if (!monitorApplyProc.running) monitorApplyProc.running = true;
                break;
            }
        }
    }
    function toggleNightLight() { nightLight = !nightLight; applyNightLight(); saveSettings(); }
    function setNightLightTemp(k) {
        nightLightTemp = Math.max(2500, Math.min(6500, Math.round(k / 100) * 100));
        if (nightLight) applyNightLight();
        saveSettings();
    }
    function applyNightLight() {
        nightLightProc.enable = nightLight;
        nightLightProc.temp = nightLightTemp;
        if (!nightLightProc.running) nightLightProc.running = true;
    }
    function toggleGameMode() {
        gameMode = !gameMode;
        gameModeProc.enable = gameMode;
        if (!gameModeProc.running) gameModeProc.running = true;
    }
    function togglePeace() {
        peaceMode = !peaceMode;
        if (peaceMode) toastVisible = false;
        peaceProc.enable = peaceMode;
        if (!peaceProc.running) peaceProc.running = true;
        saveSettings();
    }
    function lockNow() { closePopup(); if (!lockProc.running) lockProc.running = true; }

    // Dynamic Hyprland layer blur rules for Liquid Glass (debounced & race-free on rapid toggle / cold start)
    function applyGlassBlurRules() {
        if (!_settingsLoaded) return;
        glassBlurDebounce.restart();
    }

    Connections {
        target: Theme
        function onLiquidGlassChanged() { root.applyGlassBlurRules(); }
    }

    Timer {
        id: glassBlurDebounce
        interval: 50
        onTriggered: {
            if (!glassBlurProc.running) {
                glassBlurProc.enable = Theme.liquidGlass;
                glassBlurProc.running = true;
            }
        }
    }

    Process {
        id: glassBlurProc
        property bool enable: false
        command: ["sh", "-c", enable
            ? "hyprctl eval 'hl.layer_rule({ match = { namespace = \"dynamite-island\" }, blur = true, ignore_alpha = 0.30 }); hl.layer_rule({ match = { namespace = \"dynamite-settings\" }, blur = true, ignore_alpha = 0.30 })' >/dev/null 2>&1 || { hyprctl keyword layerrule 'blur, dynamite-island'; hyprctl keyword layerrule 'ignorealpha 0.30, dynamite-island'; hyprctl keyword layerrule 'blur, dynamite-settings'; hyprctl keyword layerrule 'ignorealpha 0.30, dynamite-settings'; } >/dev/null 2>&1 || true"
            : "hyprctl eval 'hl.layer_rule({ match = { namespace = \"dynamite-island\" }, blur = false }); hl.layer_rule({ match = { namespace = \"dynamite-settings\" }, blur = false })' >/dev/null 2>&1 || true"]
        stdout: StdioCollector {}
        onExited: {
            if (glassBlurProc.enable !== Theme.liquidGlass) {
                glassBlurDebounce.restart();
            }
        }
    }

    Process {
        id: monitorsProc
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            id: monOut
            onStreamFinished: {
                try { var p = JSON.parse(monOut.text); if (Array.isArray(p)) root.monitors = p; } catch (e) {}
            }
        }
    }
    Process {
        id: monitorApplyProc
        property string rule: ""
        command: ["hyprctl", "keyword", "monitor", rule]
        stdout: StdioCollector { onStreamFinished: root.refreshMonitors() }
    }
    Process {
        id: nightLightProc
        property bool enable: false
        property int temp: 3700
        command: ["sh", "-c", enable
            ? ("hyprctl hyprsunset temperature " + temp + " 2>/dev/null || hyprshade toggle 2>/dev/null || gammastep -O " + temp + " 2>/dev/null || true")
            : "hyprctl hyprsunset identity 2>/dev/null || hyprshade off 2>/dev/null || gammastep -x 2>/dev/null || true"]
        stdout: StdioCollector {}
    }
    Process {
        id: gameModeProc
        property bool enable: false
        command: ["sh", "-c", enable
            ? "hyprctl keyword animations:enabled 0; hyprctl keyword decoration:blur:enabled 0"
            : "hyprctl keyword animations:enabled 1; hyprctl keyword decoration:blur:enabled 1"]
        stdout: StdioCollector {}
    }
    Process {
        id: peaceProc
        property bool enable: false
        command: ["sh", "-c", enable ? "makoctl mode -s do-not-disturb 2>/dev/null || true" : "makoctl mode -r do-not-disturb 2>/dev/null || true"]
        stdout: StdioCollector {}
    }
    Process {
        id: lockProc
        command: ["sh", "-c", "hyprlock 2>/dev/null || loginctl lock-session 2>/dev/null || true"]
        stdout: StdioCollector {}
    }

    // =========================================================================
    // 12. Control Center Modular Grid Engine (16 tiles total, 5–9 cols)
    // =========================================================================
    property int ccColumns: 7
    property var ccTiles: defaultTiles()
    property var _undoStack: []
    readonly property bool canUndo: _undoStack.length > 0

    readonly property var tileCatalog: ({
        "wifi":          { label: "Wi-Fi",         icon: "wifi",              defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "bluetooth":     { label: "Bluetooth",     icon: "bluetooth",         defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "media":         { label: "Now Playing",   icon: "music_note",        defaultSize: [4, 2], sizes: [[1,1], [2,1], [4,1], [7,1], [2,2], [3,2], [4,2], [7,2]] },
        "display":       { label: "Display",       icon: "brightness_6",      defaultSize: [7, 1], sizes: [[3,1], [4,1], [5,1], [6,1], [7,1], [1,2], [1,3], [2,2]] },
        "sound":         { label: "Sound",         icon: "volume_up",         defaultSize: [7, 1], sizes: [[3,1], [4,1], [5,1], [6,1], [7,1], [1,2], [1,3], [2,2]] },
        "notifications": { label: "Notifications", icon: "notifications",     defaultSize: [7, 2], sizes: [[4,2], [5,2], [6,2], [7,2], [7,3], [7,4]] },
        "peace":         { label: "Peace",         icon: "do_not_disturb_on", defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "nightLight":    { label: "Night Light",   icon: "nightlight",        defaultSize: [1, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "gameMode":      { label: "Game Mode",     icon: "sports_esports",    defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "lock":          { label: "Lock",          icon: "lock",              defaultSize: [1, 1], sizes: [[1,1], [2,1], [3,1]] },
        // V4 New Modular Tiles
        "powerProfile":  { label: "Power Profile", icon: "bolt",              defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "caffeine":      { label: "Caffeine",      icon: "coffee",            defaultSize: [2, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "timer":         { label: "Focus Timer",   icon: "timer",             defaultSize: [2, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "capture":       { label: "Capture Tools", icon: "photo_camera",      defaultSize: [4, 1], sizes: [[1,1], [3,1], [4,1], [7,1]] },
        "clipboard":     { label: "Clipboard",     icon: "content_paste",     defaultSize: [3, 1], sizes: [[1,1], [2,1], [3,1], [4,1]] },
        "sysStats":      { label: "System Stats",  icon: "monitoring",        defaultSize: [7, 1], sizes: [[3,1], [4,1], [7,1]] }
    })

    readonly property var tileOrder: [
        "wifi", "bluetooth", "media", "display", "sound", "notifications",
        "powerProfile", "caffeine", "timer", "capture", "clipboard", "sysStats",
        "peace", "nightLight", "gameMode", "lock"
    ]

    function defaultTiles() {
        return [
            { id: "wifi",          col: 0, row: 0, colSpan: 3, rowSpan: 1 },
            { id: "bluetooth",     col: 0, row: 1, colSpan: 3, rowSpan: 1 },
            { id: "media",         col: 3, row: 0, colSpan: 4, rowSpan: 2 },
            { id: "display",       col: 0, row: 2, colSpan: 7, rowSpan: 1 },
            { id: "sound",         col: 0, row: 3, colSpan: 7, rowSpan: 1 },
            { id: "notifications", col: 0, row: 4, colSpan: 7, rowSpan: 2 }
        ];
    }

    function _cloneTiles(arr) { return JSON.parse(JSON.stringify(arr)); }

    function _pushUndo() {
        var stack = _undoStack.slice();
        stack.push({ cols: ccColumns, tiles: _cloneTiles(ccTiles) });
        if (stack.length > 25) stack.shift();
        _undoStack = stack;
    }

    function _collides(tiles, ignoreId, col, row, cSpan, rSpan, maxCols) {
        if (col < 0 || row < 0 || col + cSpan > maxCols) return true;
        for (var i = 0; i < tiles.length; i++) {
            var t = tiles[i];
            if (t.id === ignoreId) continue;
            if (col < t.col + t.colSpan && col + cSpan > t.col && row < t.row + t.rowSpan && row + rSpan > t.row) return true;
        }
        return false;
    }

    function _findSpot(tiles, ignoreId, cSpan, rSpan, maxCols) {
        var effSpan = Math.min(cSpan, maxCols);
        for (var r = 0; r < 24; r++) {
            for (var c = 0; c <= maxCols - effSpan; c++) {
                if (!_collides(tiles, ignoreId, c, r, effSpan, rSpan, maxCols)) {
                    return { col: c, row: r, colSpan: effSpan, rowSpan: rSpan };
                }
            }
        }
        return { col: 0, row: 12, colSpan: effSpan, rowSpan: rSpan };
    }

    function setCcColumns(newCols) {
        var cols = Math.max(5, Math.min(9, newCols));
        if (cols === ccColumns) return;
        _pushUndo();
        ccColumns = cols;
        var next = _cloneTiles(ccTiles);
        var placed = [];
        next.sort(function(a, b) { return a.row !== b.row ? a.row - b.row : a.col - b.col; });
        for (var i = 0; i < next.length; i++) {
            var t = next[i];
            if ((t.id === "display" || t.id === "sound" || t.id === "notifications" || t.id === "sysStats") && t.colSpan >= 5) {
                t.colSpan = cols;
            }
            t.colSpan = Math.min(t.colSpan, cols);
            if (_collides(placed, t.id, t.col, t.row, t.colSpan, t.rowSpan, cols)) {
                var spot = _findSpot(placed, t.id, t.colSpan, t.rowSpan, cols);
                t.col = spot.col; t.row = spot.row; t.colSpan = spot.colSpan;
            }
            placed.push(t);
        }
        ccTiles = placed;
        saveSettings();
    }

    function moveTile(id, newCol, newRow) {
        var next = _cloneTiles(ccTiles);
        var idx = -1;
        for (var i = 0; i < next.length; i++) if (next[i].id === id) { idx = i; break; }
        if (idx < 0) return false;
        var t = next[idx];
        var c = Math.max(0, Math.min(ccColumns - t.colSpan, newCol));
        var r = Math.max(0, newRow);
        if (c === t.col && r === t.row) return false;
        if (_collides(next, id, c, r, t.colSpan, t.rowSpan, ccColumns)) return false;
        _pushUndo();
        t.col = c; t.row = r;
        ccTiles = next;
        saveSettings();
        return true;
    }

    function resizeTile(id, newColSpan, newRowSpan) {
        var next = _cloneTiles(ccTiles);
        var idx = -1;
        for (var i = 0; i < next.length; i++) if (next[i].id === id) { idx = i; break; }
        if (idx < 0) return false;
        var t = next[idx];
        var cs = Math.max(1, Math.min(ccColumns, newColSpan));
        var rs = Math.max(1, Math.min(4, newRowSpan));
        var c = Math.min(t.col, ccColumns - cs);
        if (cs === t.colSpan && rs === t.rowSpan && c === t.col) return false;
        _pushUndo();
        if (_collides(next, id, c, t.row, cs, rs, ccColumns)) {
            var spot = _findSpot(next, id, cs, rs, ccColumns);
            t.col = spot.col; t.row = spot.row; t.colSpan = spot.colSpan; t.rowSpan = rs;
        } else {
            t.col = c; t.colSpan = cs; t.rowSpan = rs;
        }
        ccTiles = next;
        saveSettings();
        return true;
    }

    function addTile(id) {
        if (!tileCatalog[id]) return;
        for (var i = 0; i < ccTiles.length; i++) if (ccTiles[i].id === id) return;
        _pushUndo();
        var next = _cloneTiles(ccTiles);
        var def = tileCatalog[id].defaultSize;
        var spot = _findSpot(next, id, def[0], def[1], ccColumns);
        next.push({ id: id, col: spot.col, row: spot.row, colSpan: spot.colSpan, rowSpan: spot.rowSpan });
        ccTiles = next;
        if (id === "sysStats") refreshStats();
        if (id === "clipboard") refreshClipboard();
        saveSettings();
    }

    function removeTile(id) {
        _pushUndo();
        var next = [];
        for (var i = 0; i < ccTiles.length; i++) if (ccTiles[i].id !== id) next.push(ccTiles[i]);
        ccTiles = next;
        saveSettings();
    }

    function tidyTiles() {
        _pushUndo();
        var src = _cloneTiles(ccTiles);
        src.sort(function(a, b) { return a.row !== b.row ? a.row - b.row : a.col - b.col; });
        var placed = [];
        for (var i = 0; i < src.length; i++) {
            var t = src[i];
            var spot = _findSpot(placed, t.id, t.colSpan, t.rowSpan, ccColumns);
            t.col = spot.col; t.row = spot.row; t.colSpan = spot.colSpan;
            placed.push(t);
        }
        ccTiles = placed;
        saveSettings();
    }

    function undoLayout() {
        if (_undoStack.length === 0) return;
        var stack = _undoStack.slice();
        var prev = stack.pop();
        _undoStack = stack;
        ccColumns = prev.cols;
        ccTiles = prev.tiles;
        saveSettings();
    }

    function resetLayout() {
        _pushUndo();
        ccColumns = 7;
        ccTiles = defaultTiles();
        saveSettings();
    }

    readonly property var availableAddTiles: {
        var present = {};
        for (var i = 0; i < ccTiles.length; i++) present[ccTiles[i].id] = true;
        var out = [];
        for (var j = 0; j < tileOrder.length; j++) {
            var id = tileOrder[j];
            if (!present[id]) {
                out.push({ id: id, label: tileCatalog[id].label, icon: tileCatalog[id].icon, defaultSize: tileCatalog[id].defaultSize });
            }
        }
        return out;
    }

    readonly property int ccTotalRows: {
        var maxR = 1;
        for (var i = 0; i < ccTiles.length; i++) {
            var endR = ccTiles[i].row + ccTiles[i].rowSpan;
            if (endR > maxR) maxR = endR;
        }
        return maxR;
    }

    // =========================================================================
    // 13. Settings Persistence (~/.config/quickshell/dynamite/settings.json)
    // =========================================================================
    readonly property string settingsPath: Quickshell.env("HOME") + "/.config/quickshell/dynamite/settings.json"
    property bool _settingsLoaded: false

    FileView {
        id: settingsFile
        path: root.settingsPath
        printErrors: false
        onLoaded: { root.applySettingsJson(settingsFile.text()); root._settingsLoaded = true; root.applyGlassBlurRules(); }
        onLoadFailed: { root._settingsLoaded = true; root.applyGlassBlurRules(); }
    }

    function applySettingsJson(raw) {
        if (!raw || raw.trim() === "") return;
        try {
            var d = JSON.parse(raw);
            if (d.themeId) Theme.themeId = d.themeId;
            if (typeof d.customAccent === "string") Theme.customAccent = d.customAccent;
            if (typeof d.liquidGlass === "boolean") Theme.liquidGlass = d.liquidGlass;
            if (typeof d.glassOpacity === "number") Theme.glassOpacity = Math.max(0.32, Math.min(0.85, d.glassOpacity));
            if (typeof d.notchMode === "boolean") Theme.notchMode = d.notchMode;
            if (typeof d.reserveTopSpace === "boolean") Theme.reserveTopSpace = d.reserveTopSpace;
            if (typeof d.barHeight === "number") Theme.barHeight = d.barHeight;
            if (typeof d.collapsedWidth === "number") Theme.collapsedWidth = d.collapsedWidth;
            if (typeof d.expandedHeight === "number") Theme.expandedHeight = d.expandedHeight;
            if (typeof d.gapFromEdge === "number") Theme.gapFromEdge = d.gapFromEdge;
            if (typeof d.innerPadding === "number") Theme.innerPadding = d.innerPadding;
            if (typeof d.panelRadius === "number") Theme.panelRadius = d.panelRadius;
            if (typeof d.hoverLift === "number") Theme.hoverLift = d.hoverLift;
            if (typeof d.showStatusCircle === "boolean") Theme.showStatusCircle = d.showStatusCircle;
            if (typeof d.showAlbumCircle === "boolean") Theme.showAlbumCircle = d.showAlbumCircle;
            if (typeof d.enableScrollGestures === "boolean") Theme.enableScrollGestures = d.enableScrollGestures;
            if (typeof d.showPlayingBars === "boolean") Theme.showPlayingBars = d.showPlayingBars;
            if (typeof d.showHoverWorkspaces === "boolean") Theme.showHoverWorkspaces = d.showHoverWorkspaces;
            if (typeof d.calendarWidth === "number") Theme.calendarWidth = d.calendarWidth;
            if (typeof d.mediaPopupWidth === "number") Theme.mediaPopupWidth = d.mediaPopupWidth;
            if (typeof d.themeSwitcherWidth === "number") Theme.themeSwitcherWidth = d.themeSwitcherWidth;
            if (typeof d.clipboardWidth === "number") Theme.clipboardWidth = d.clipboardWidth;
            if (typeof d.notificationWidth === "number") Theme.notificationWidth = d.notificationWidth;
            if (typeof d.albumTintStrength === "number") Theme.albumTintStrength = d.albumTintStrength;
            if (typeof d.springStiffness === "number") Theme.springStiffness = d.springStiffness;
            if (typeof d.springDamping === "number") Theme.springDamping = d.springDamping;
            if (typeof d.animSpeed === "number") Theme.animSpeed = d.animSpeed;
            if (typeof d.use24Hour === "boolean") Theme.use24Hour = d.use24Hour;
            if (typeof d.showDateStripOnHover === "boolean") Theme.showDateStripOnHover = d.showDateStripOnHover;
            if (typeof d.enableNotifToasts === "boolean") Theme.enableNotifToasts = d.enableNotifToasts;
            if (typeof d.notifTimeoutMs === "number") Theme.notifTimeoutMs = d.notifTimeoutMs;
            if (typeof d.peaceMode === "boolean") peaceMode = d.peaceMode;
            if (typeof d.nightLightTemp === "number") nightLightTemp = d.nightLightTemp;
            if (typeof d.ccColumns === "number") ccColumns = Math.max(5, Math.min(9, d.ccColumns));
            if (Array.isArray(d.ccTiles) && d.ccTiles.length > 0) ccTiles = d.ccTiles;
        } catch (e) {}
    }

    function saveSettings() {
        if (!_settingsLoaded) return;
        saveDebounce.restart();
    }

    Timer {
        id: saveDebounce
        interval: 250
        onTriggered: {
            var payload = JSON.stringify({
                themeId: Theme.themeId,
                customAccent: Theme.customAccent,
                liquidGlass: Theme.liquidGlass,
                glassOpacity: Theme.glassOpacity,
                notchMode: Theme.notchMode,
                reserveTopSpace: Theme.reserveTopSpace,
                barHeight: Theme.barHeight,
                collapsedWidth: Theme.collapsedWidth,
                expandedHeight: Theme.expandedHeight,
                gapFromEdge: Theme.gapFromEdge,
                innerPadding: Theme.innerPadding,
                panelRadius: Theme.panelRadius,
                hoverLift: Theme.hoverLift,
                showStatusCircle: Theme.showStatusCircle,
                showAlbumCircle: Theme.showAlbumCircle,
                enableScrollGestures: Theme.enableScrollGestures,
                showPlayingBars: Theme.showPlayingBars,
                showHoverWorkspaces: Theme.showHoverWorkspaces,
                calendarWidth: Theme.calendarWidth,
                mediaPopupWidth: Theme.mediaPopupWidth,
                themeSwitcherWidth: Theme.themeSwitcherWidth,
                clipboardWidth: Theme.clipboardWidth,
                notificationWidth: Theme.notificationWidth,
                albumTintStrength: Theme.albumTintStrength,
                springStiffness: Theme.springStiffness,
                springDamping: Theme.springDamping,
                animSpeed: Theme.animSpeed,
                use24Hour: Theme.use24Hour,
                showDateStripOnHover: Theme.showDateStripOnHover,
                enableNotifToasts: Theme.enableNotifToasts,
                notifTimeoutMs: Theme.notifTimeoutMs,
                peaceMode: root.peaceMode,
                nightLightTemp: root.nightLightTemp,
                ccColumns: root.ccColumns,
                ccTiles: root.ccTiles
            }, null, 2);
            saveSettingsProc.payload = payload;
            if (!saveSettingsProc.running) saveSettingsProc.running = true;
        }
    }

    Process {
        id: saveSettingsProc
        property string payload: ""
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "--", root.settingsPath, payload]
        stdout: StdioCollector {}
    }

    Timer {
        interval: 12000
        running: true
        repeat: true
        onTriggered: {
            root.refreshWifi();
            root.refreshBrightness();
            if (!UPower.displayDevice || !UPower.displayDevice.ready) {
                if (!batteryFallbackProc.running) batteryFallbackProc.running = true;
            }
        }
    }

    Component.onCompleted: {
        refreshWifi();
        refreshBrightness();
        refreshMonitors();
        refreshClipboard();
        if (!batteryFallbackProc.running) batteryFallbackProc.running = true;
        settingsFile.reload();
        rebuildNotifications();
    }
}
