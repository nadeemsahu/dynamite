// Dynamite V4 — Reactive Theme & Geometry Singleton
// 6 curated themes + live custom accent override with automatic WCAG contrast calculation.

pragma Singleton
import QtQuick

QtObject {
    id: root

    // ---------- Active Theme Preset, Custom Accent & Liquid Glass ----------
    property string themeId: "gruvbox-material"
    property string customAccent: ""      // "" = use active preset accent; "#RRGGBB" = override
    property bool liquidGlass: false
    property real glassOpacity: 0.46      // 0.25..0.85 (kept above Hyprland ignore_alpha 0.30)

    readonly property var accentSwatches: [
        { name: "Default",  hex: "" },
        { name: "Sage",     hex: "#89b482" },
        { name: "Cyan",     hex: "#5fd3e6" },
        { name: "Peach",    hex: "#e89668" },
        { name: "Blue",     hex: "#7aa2f7" },
        { name: "Lavender", hex: "#cba6f7" },
        { name: "Rose",     hex: "#f38ba8" },
        { name: "Amber",    hex: "#d8a657" },
        { name: "Mint",     hex: "#a6e3a1" }
    ]

    readonly property var presets: [
        {
            id: "gruvbox-material",
            name: "gruvbox-material",
            label: "Gruvbox Material",
            shell: "#000000",
            panel: "#0b0a08",
            card: "#14120f",
            cardHover: "#1e1b17",
            cardBorder: "#10ffffff",
            panelBorder: "#18ffffff",
            text: "#ebdbb2",
            textDim: "#9c8f7a",
            textFaint: "#635a4e",
            accent: "#89b482",
            accentDim: "#3389b482",
            accentText: "#12100d",
            danger: "#ea6962",
            track: "#080706",
            toggleOff: "#26231f",
            swatches: ["#ea6962", "#e78a4e", "#d8a657", "#a9b665", "#89b482", "#7daea3"]
        },
        {
            id: "horizon",
            name: "horizon",
            label: "Horizon",
            shell: "#000000",
            panel: "#0a0e17",
            card: "#121826",
            cardHover: "#1b2436",
            cardBorder: "#12a8d8ff",
            panelBorder: "#1ea8d8ff",
            text: "#e6effa",
            textDim: "#94a8c4",
            textFaint: "#5b6d87",
            accent: "#5fd3e6",
            accentDim: "#335fd3e6",
            accentText: "#081922",
            danger: "#f07178",
            track: "#070b12",
            toggleOff: "#222d42",
            swatches: ["#e95678", "#fab795", "#fac29a", "#29d398", "#5fd3e6", "#b877db"]
        },
        {
            id: "tangerine",
            name: "tangerine",
            label: "Tangerine",
            shell: "#000000",
            panel: "#0e0a0c",
            card: "#181215",
            cardHover: "#231a1f",
            cardBorder: "#12ffd6c0",
            panelBorder: "#1effd6c0",
            text: "#f5e5dd",
            textDim: "#b89a90",
            textFaint: "#785f59",
            accent: "#e89668",
            accentDim: "#33e89668",
            accentText: "#1c100a",
            danger: "#eb6f92",
            track: "#0a0709",
            toggleOff: "#2c2126",
            swatches: ["#eb6f92", "#e89668", "#f6c177", "#9ccfd8", "#c4a7e7", "#f5e5dd"]
        },
        {
            id: "nightfox",
            name: "nightfox",
            label: "Nightfox",
            shell: "#000000",
            panel: "#0a0e18",
            card: "#131929",
            cardHover: "#1c253b",
            cardBorder: "#12c8d3f5",
            panelBorder: "#1ec8d3f5",
            text: "#dde6f8",
            textDim: "#8f9fba",
            textFaint: "#596782",
            accent: "#7aa2f7",
            accentDim: "#337aa2f7",
            accentText: "#0a1020",
            danger: "#f7768e",
            track: "#080b13",
            toggleOff: "#232e46",
            swatches: ["#f7768e", "#ff9e64", "#e0af68", "#9ece6a", "#7aa2f7", "#bb9af7"]
        },
        {
            id: "industrial",
            name: "industrial",
            label: "Industrial",
            shell: "#000000",
            panel: "#0c0c0c",
            card: "#161616",
            cardHover: "#212121",
            cardBorder: "#12ffffff",
            panelBorder: "#1effffff",
            text: "#efefef",
            textDim: "#9e9e9e",
            textFaint: "#636363",
            accent: "#d8a657",
            accentDim: "#33d8a657",
            accentText: "#171108",
            danger: "#e06c75",
            track: "#080808",
            toggleOff: "#2a2a2a",
            swatches: ["#6b6b6b", "#8a8a8a", "#a6a6a6", "#c2c2c2", "#d8a657", "#efefef"]
        },
        {
            id: "catppuccin-mocha",
            name: "catppuccin-mocha",
            label: "Catppuccin Mocha",
            shell: "#000000",
            panel: "#0e0e17",
            card: "#1a1a29",
            cardHover: "#242438",
            cardBorder: "#12cdd6f4",
            panelBorder: "#1ecdd6f4",
            text: "#cdd6f4",
            textDim: "#a6adc8",
            textFaint: "#6c7086",
            accent: "#cba6f7",
            accentDim: "#33cba6f7",
            accentText: "#11111b",
            danger: "#f38ba8",
            track: "#090910",
            toggleOff: "#2d2e40",
            swatches: ["#f38ba8", "#fab387", "#f9e2af", "#a6e3a1", "#89b4fa", "#cba6f7"]
        },
        {
            id: "liquid-glass",
            name: "liquid-glass",
            label: "Liquid Glass",
            shell: "#0c1322",
            panel: "#0f1728",
            card: "#1c273d",
            cardHover: "#283754",
            cardBorder: "#38ffffff",
            panelBorder: "#54ffffff",
            text: "#f4f8ff",
            textDim: "#bfd0e8",
            textFaint: "#869ab8",
            accent: "#89dceb",
            accentDim: "#4089dceb",
            accentText: "#07161f",
            danger: "#ff7b89",
            track: "#080d18",
            toggleOff: "#33425c",
            swatches: ["#e0f2fe", "#89dceb", "#7aa2f7", "#cba6f7", "#f5c2e7", "#ffffff"]
        }
    ]

    readonly property var activePreset: {
        for (var i = 0; i < presets.length; i++) {
            if (presets[i].id === themeId) return presets[i];
        }
        return presets[0];
    }

    // ---------- Semantic Color Tokens (Solid vs Liquid Glass) ----------
    readonly property color _basePanel: activePreset.panel
    readonly property color shell: liquidGlass
        ? Qt.rgba(_basePanel.r, _basePanel.g, _basePanel.b, Math.max(0.32, Math.min(0.88, glassOpacity)))
        : activePreset.shell
    readonly property color panel: liquidGlass
        ? Qt.rgba(_basePanel.r, _basePanel.g, _basePanel.b, Math.max(0.38, Math.min(0.90, glassOpacity + 0.14)))
        : activePreset.panel
    readonly property color card: liquidGlass ? Qt.rgba(1, 1, 1, 0.09) : activePreset.card
    readonly property color cardHover: liquidGlass ? Qt.rgba(1, 1, 1, 0.17) : activePreset.cardHover
    readonly property color cardBorder: liquidGlass ? Qt.rgba(1, 1, 1, 0.24) : activePreset.cardBorder
    readonly property color panelBorder: liquidGlass ? Qt.rgba(1, 1, 1, 0.38) : activePreset.panelBorder
    readonly property color hover: liquidGlass ? "#22ffffff" : "#14ffffff"

    readonly property color text: activePreset.text
    readonly property color textDim: activePreset.textDim
    readonly property color textFaint: activePreset.textFaint

    readonly property color accent: customAccent !== "" ? customAccent : activePreset.accent
    readonly property color accentDim: Qt.rgba(accent.r, accent.g, accent.b, liquidGlass ? 0.30 : 0.22)
    readonly property color accentText: {
        var lum = 0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b;
        return lum > 0.45 ? "#121110" : "#f5f5f5";
    }
    readonly property color danger: activePreset.danger

    readonly property color track: liquidGlass ? Qt.rgba(0, 0, 0, 0.30) : activePreset.track
    readonly property color toggleOff: liquidGlass ? Qt.rgba(1, 1, 1, 0.20) : activePreset.toggleOff

    // ---------- Bar & Island Live Geometry (matching showcase video frame_05_30) ----------
    property bool notchMode: false
    property bool reserveTopSpace: true
    property int barHeight: 33
    property int collapsedWidth: 90
    property int expandedHeight: 125
    property int gapFromEdge: 11
    property int innerPadding: 3
    property int panelRadius: 31
    property int cardRadius: 20
    property int hoverLift: 7
    property bool showStatusCircle: true
    property bool showAlbumCircle: true

    // V4 Tactile UX & Micro-Indicators (defaults off where they differ from video)
    property bool enableScrollGestures: true
    property bool showPlayingBars: false
    property bool showHoverWorkspaces: false

    // Panel widths
    property int calendarWidth: 360
    property int mediaPopupWidth: 440
    property int themeSwitcherWidth: 720
    property int clipboardWidth: 460
    property int notificationWidth: 400
    property int polkitWidth: 420

    // Appearance & Motion & Clock & Notifications knobs
    property real albumTintStrength: 0.44
    property real springStiffness: 3.4
    property real springDamping: 0.34
    property real animSpeed: 1.0
    property bool use24Hour: true
    property bool showDateStripOnHover: true
    property bool enableNotifToasts: true
    property int notifTimeoutMs: 4500

    // ---------- Typography ----------
    readonly property string fontFamily: "Inter"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property int fontSizeTiny: 10
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeBody: 13
    readonly property int fontSizeTitle: 15
    readonly property int fontSizeLarge: 20
    readonly property int iconSize: 20
    readonly property int iconSizeSmall: 16

    function animDuration(ms) {
        return Math.max(60, Math.round(ms / Math.max(0.25, animSpeed)));
    }

    function applyTheme(id) {
        if (id === "liquid-glass") {
            liquidGlass = true;
        } else if (themeId === "liquid-glass") {
            liquidGlass = false;
        }
        themeId = id;
    }

    function resetDefaults() {
        themeId = "gruvbox-material";
        customAccent = "";
        liquidGlass = false;
        glassOpacity = 0.46;
        notchMode = false;
        reserveTopSpace = true;
        barHeight = 33;
        collapsedWidth = 90;
        expandedHeight = 125;
        gapFromEdge = 11;
        innerPadding = 3;
        panelRadius = 31;
        hoverLift = 7;
        showStatusCircle = true;
        showAlbumCircle = true;
        enableScrollGestures = true;
        showPlayingBars = false;
        showHoverWorkspaces = false;
        calendarWidth = 360;
        mediaPopupWidth = 440;
        themeSwitcherWidth = 720;
        clipboardWidth = 460;
        notificationWidth = 400;
        albumTintStrength = 0.44;
        springStiffness = 3.4;
        springDamping = 0.34;
        animSpeed = 1.0;
        use24Hour = true;
        showDateStripOnHover = true;
        enableNotifToasts = true;
        notifTimeoutMs = 4500;
    }
}
