// Dynamite V4 — 3-Satellite Dynamic Island
// Tactile wheel gestures on all 3 satellites, native Wayland IdleInhibitor (Caffeine),
// animated playing waveform bars on album circle, live REC / Focus Timer badges in center pill,
// Clipboard History & Color Swatch flash pills, and spring-animated popups.

import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

PanelWindow {
    id: islandWindow
    property var backend: null

    anchors.top: true
    anchors.left: true
    anchors.right: true
    margins.top: 0
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: Theme.reserveTopSpace ? (Theme.notchMode ? Theme.barHeight : Theme.barHeight + Theme.gapFromEdge + 4) : 0
    color: "transparent"

    readonly property int baseTopY: Theme.notchMode ? 0 : Theme.gapFromEdge

    WlrLayershell.layer: isPolkitOpen ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "dynamite-island"
    WlrLayershell.keyboardFocus: (backend && backend.activePopup === "polkit")
        ? WlrKeyboardFocus.Exclusive
        : ((backend && (backend.activePopup === "themeSwitcher" || backend.activePopup === "clipboard"))
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    // Native Wayland IdleInhibitor for Caffeine mode!
    IdleInhibitor {
        window: islandWindow
        enabled: backend ? backend.caffeineOn : false
    }

    readonly property bool isMediaOpen: backend && backend.activePopup === "media"
    readonly property bool isCalendarOpen: backend && backend.activePopup === "calendar"
    readonly property bool isControlCenterOpen: backend && backend.activePopup === "controlCenter"
    readonly property bool isPolkitOpen: backend && backend.activePopup === "polkit"
    readonly property bool isThemeOpen: backend && backend.activePopup === "themeSwitcher"
    readonly property bool isClipboardOpen: backend && backend.activePopup === "clipboard"
    readonly property bool anyPopupOpen: backend && backend.activePopup !== ""

    readonly property bool showLeftSatellite: Theme.showAlbumCircle && backend && (backend.hasPlayer || isMediaOpen)
    readonly property bool showRightSatellite: Theme.showStatusCircle || isControlCenterOpen

    // Priority: Polkit > ThemeSwitcher > Clipboard > Calendar > Toast > Flash > OSD > HoverStrip > Idle
    readonly property string centerMode: {
        if (isPolkitOpen) return "polkit";
        if (isThemeOpen) return "themeSwitcher";
        if (isClipboardOpen) return "clipboard";
        if (isCalendarOpen) return "calendar";
        if (backend && backend.toastVisible && !anyPopupOpen) return "toast";
        if (backend && backend.flashVisible && !anyPopupOpen) return "flash";
        if (backend && backend.osdVisible && !anyPopupOpen) return "osd";
        if (centerHovered && Theme.showDateStripOnHover && !anyPopupOpen) return "strip";
        return "idle";
    }

    property bool leftHovered: false
    property bool centerHovered: false
    property bool rightHovered: false

    // Static surface envelope — NEVER bound to animated *.height so Wayland never resizes/reallocates buffers per frame!
    implicitHeight: Math.max(
        560,
        ccContent.implicitHeight + baseTopY + Theme.hoverLift + 56
    )

    mask: Region {
        regions: [
            Region { item: leftShell },
            Region { item: centerShell },
            Region { item: rightShell }
        ]
    }

    HyprlandFocusGrab {
        active: islandWindow.anyPopupOpen && !islandWindow.isPolkitOpen
        windows: [islandWindow]
        onCleared: if (backend) backend.closePopup()
    }

    Shortcut {
        sequence: "Escape"
        enabled: islandWindow.anyPopupOpen && !islandWindow.isPolkitOpen
        onActivated: if (backend) backend.closePopup()
    }

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    // =========================================================================
    // CENTER PILL: Clock (+ Live REC / Focus Timer) -> Strip / Calendar / Clipboard / Flash / OSD / Polkit / Theme
    // =========================================================================
    RectangularShadow {
        anchors.fill: centerShell
        radius: centerShell.radius
        blur: 22
        spread: 1
        offset: Qt.vector2d(0, 6)
        color: Theme.liquidGlass ? "#3d000000" : "#9a000000"
        visible: !Theme.notchMode
    }

    Rectangle {
        id: centerShell
        anchors.horizontalCenter: parent.horizontalCenter
        y: islandWindow.baseTopY
        scale: (islandWindow.centerMode === "idle" && islandWindow.centerHovered) ? 1.03 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }

        readonly property real targetW: {
            if (islandWindow.centerMode === "polkit") return Theme.polkitWidth;
            if (islandWindow.centerMode === "themeSwitcher") return Theme.themeSwitcherWidth;
            if (islandWindow.centerMode === "clipboard") return Theme.clipboardWidth;
            if (islandWindow.centerMode === "calendar") return Theme.calendarWidth;
            if (islandWindow.centerMode === "toast") return Theme.notificationWidth;
            if (islandWindow.centerMode === "flash") return 310;
            if (islandWindow.centerMode === "osd") return 316;
            if (islandWindow.centerMode === "strip") return 284;
            return Math.max(Theme.collapsedWidth, idleCenterRow.implicitWidth + 28);
        }

        readonly property real targetH: {
            if (islandWindow.centerMode === "polkit") return 276;
            if (islandWindow.centerMode === "themeSwitcher") return 178;
            if (islandWindow.centerMode === "clipboard") return 356;
            if (islandWindow.centerMode === "calendar") return 344;
            if (islandWindow.centerMode === "toast") return 76;
            if (islandWindow.centerMode === "flash") return 54;
            if (islandWindow.centerMode === "osd") return Math.max(42, Theme.barHeight + 10);
            if (islandWindow.centerMode === "strip") return Theme.expandedHeight;
            return Theme.barHeight;
        }

        width: targetW
        height: targetH

        radius: {
            if (islandWindow.centerMode === "idle" || islandWindow.centerMode === "osd" || islandWindow.centerMode === "flash") return height / 2;
            return Theme.panelRadius;
        }
        topLeftRadius: Theme.notchMode ? 0 : radius
        topRightRadius: Theme.notchMode ? 0 : radius

        color: Theme.shell
        border.color: (backend && backend.isRecording && islandWindow.centerMode === "idle") ? Theme.danger : "transparent"
        border.width: (backend && backend.isRecording && islandWindow.centerMode === "idle") ? 1 : 0
        clip: true

        Behavior on width {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on height {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.animDuration(220); easing.type: Easing.OutCubic }
        }
        Behavior on y {
            NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic }
        }

        GlassOverlay {}

        // Idle Center Row: Clock + optional live REC / Focus Timer / Caffeine micro-badges
        Row {
            id: idleCenterRow
            anchors.centerIn: parent
            spacing: 8
            opacity: islandWindow.centerMode === "idle" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(150) } }

            // Live Recording Badge (pulsing red dot + MM:SS)
            Row {
                visible: backend && backend.isRecording
                spacing: 5
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    id: recDot
                    width: 8; height: 8; radius: 4
                    color: Theme.danger
                    anchors.verticalCenter: parent.verticalCenter

                    SequentialAnimation on opacity {
                        running: backend && backend.isRecording
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.25; duration: 650 }
                        NumberAnimation { from: 0.25; to: 1.0; duration: 650 }
                    }
                }

                Text {
                    text: backend ? backend.recordDisplay : "00:00"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.danger
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Live Focus Timer Countdown Badge
            Row {
                visible: backend && backend.timerActive && !backend.isRecording
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    text: "timer"
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                    color: backend && backend.timerPaused ? Theme.textDim : Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: backend ? backend.timerDisplay : "25:00"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: backend && backend.timerPaused ? Theme.textDim : Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Subtle separator when live activity is shown beside clock
            Rectangle {
                visible: backend && (backend.isRecording || backend.timerActive)
                width: 1; height: 12
                color: "#28ffffff"
                anchors.verticalCenter: parent.verticalCenter
            }

            // Clock text
            Text {
                text: Qt.formatDateTime(sysClock.date, Theme.use24Hour ? "hh:mm" : "h:mm")
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(12, Math.round(Theme.barHeight * 0.42))
                font.weight: Font.DemiBold
                color: Theme.text
                anchors.verticalCenter: parent.verticalCenter
            }

            // Tiny Caffeine indicator icon when keep-awake is active
            Text {
                visible: backend && backend.caffeineOn && !backend.isRecording
                text: "coffee"
                font.family: Theme.iconFont
                font.pixelSize: 13
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Date Strip (hover) & Full Month Calendar (click) — fixed target geometry prevents per-frame GridLayout thrash
        ClockCalendarCard {
            id: clockCalCard
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: islandWindow.centerMode === "calendar" ? Theme.calendarWidth : 284
            height: islandWindow.centerMode === "calendar" ? 344 : Theme.expandedHeight
            backend: islandWindow.backend
            mode: islandWindow.centerMode === "calendar" ? "calendar" : "strip"
            currentDate: sysClock.date
            opacity: (islandWindow.centerMode === "strip" || islandWindow.centerMode === "calendar") ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(160) } }
        }

        // OSD / Flash / Toast / Clipboard / Polkit / Theme Switcher — fixed target geometry
        OsdsAndPolkit {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: centerShell.targetW
            height: centerShell.targetH
            backend: islandWindow.backend
            activeMode: (islandWindow.centerMode === "osd"
                      || islandWindow.centerMode === "flash"
                      || islandWindow.centerMode === "toast"
                      || islandWindow.centerMode === "clipboard"
                      || islandWindow.centerMode === "polkit"
                      || islandWindow.centerMode === "themeSwitcher")
                ? islandWindow.centerMode : ""
            opacity: activeMode !== "" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(160) } }
        }

        HoverHandler {
            id: centerHoverHandler
            onHoveredChanged: {
                if (hovered) {
                    centerHoverOffTimer.stop();
                    if (!islandWindow.centerHovered) centerHoverInTimer.restart();
                } else {
                    centerHoverInTimer.stop();
                    centerHoverOffTimer.restart();
                }
            }
        }

        Timer {
            id: centerHoverInTimer
            interval: 110
            onTriggered: if (centerHoverHandler.hovered) islandWindow.centerHovered = true
        }

        Timer {
            id: centerHoverOffTimer
            interval: 170
            onTriggered: if (!centerHoverHandler.hovered) islandWindow.centerHovered = false
        }

        // Scroll on Center Pill switches Hyprland Workspaces
        WheelHandler {
            enabled: Theme.enableScrollGestures && (islandWindow.centerMode === "idle" || islandWindow.centerMode === "strip")
            property int accum: 0
            onWheel: function(event) {
                accum += event.angleDelta.y;
                if (Math.abs(accum) >= 120) {
                    if (backend) backend.stepWorkspace(accum < 0 ? 1 : -1);
                    accum = 0;
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: islandWindow.centerMode === "idle" || islandWindow.centerMode === "strip" || islandWindow.centerMode === "toast" || islandWindow.centerMode === "flash"
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: function(mouse) {
                if (!backend) return;
                if (mouse.button === Qt.RightButton) {
                    backend.openSettings("bar");
                } else if (mouse.button === Qt.MiddleButton) {
                    backend.openPopup("themeSwitcher");
                } else if (backend.isRecording && islandWindow.centerMode === "idle") {
                    backend.toggleRecording();
                } else if (islandWindow.centerMode === "toast") {
                    backend.toastVisible = false;
                    backend.openPopup("controlCenter");
                } else if (islandWindow.centerMode === "flash") {
                    backend.flashVisible = false;
                } else {
                    clockCalCard.resetToToday();
                    backend.openPopup("calendar");
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: islandWindow.centerMode === "calendar"
            acceptedButtons: Qt.RightButton
            onClicked: if (backend) backend.openSettings("clock")
        }
    }

    // =========================================================================
    // LEFT SATELLITE: Album Art Circle (+ Wheel Skip) -> Media Popup
    // =========================================================================
    RectangularShadow {
        anchors.fill: leftShell
        radius: leftShell.radius
        blur: 22
        spread: 1
        offset: Qt.vector2d(0, 6)
        color: Theme.liquidGlass ? "#3d000000" : "#9a000000"
        visible: leftShell.visible && !Theme.notchMode
    }

    Rectangle {
        id: leftShell
        anchors.right: centerShell.left
        anchors.rightMargin: 10
        y: islandWindow.baseTopY
        scale: (!islandWindow.isMediaOpen && islandWindow.leftHovered) ? 1.06 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }

        visible: islandWindow.showLeftSatellite
        width: islandWindow.isMediaOpen ? Theme.mediaPopupWidth : Theme.barHeight
        height: islandWindow.isMediaOpen ? mediaPopupContent.implicitHeight : Theme.barHeight
        radius: islandWindow.isMediaOpen ? Theme.panelRadius : height / 2

        color: Theme.shell
        border.width: 0
        clip: true

        Behavior on width {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on height {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.animDuration(220); easing.type: Easing.OutCubic }
        }
        Behavior on y {
            NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic }
        }

        // Idle Album Art Bubble — pinned to top-right barHeight box so it never shifts/stretches while morphing
        GlassOverlay {}

        Item {
            anchors.top: parent.top
            anchors.right: parent.right
            width: Theme.barHeight
            height: Theme.barHeight
            opacity: islandWindow.isMediaOpen ? 0 : 1
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(140) } }

            ClippingRectangle {
                anchors.centerIn: parent
                width: Math.max(18, Theme.barHeight - (Theme.innerPadding * 2) - 6)
                height: width
                radius: 5
                color: Theme.card

                Image {
                    anchors.fill: parent
                    source: backend && backend.trackArtUrl ? backend.trackArtUrl : ""
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }

                Text {
                    anchors.centerIn: parent
                    text: "music_note"
                    font.family: Theme.iconFont
                    font.pixelSize: 13
                    color: Theme.accent
                    visible: !backend || backend.trackArtUrl === ""
                }

                // Optional animated 3-bar micro waveform visualizer (off by default to match video)
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 10
                    color: "#88000000"
                    visible: Theme.showPlayingBars && backend && backend.playing

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        spacing: 2

                        Repeater {
                            model: [
                                { lo: 3, hi: 8, dur: 380 },
                                { lo: 4, hi: 9, dur: 290 },
                                { lo: 2, hi: 7, dur: 440 }
                            ]
                            delegate: Rectangle {
                                width: 2.5
                                height: modelData.lo
                                radius: 1.2
                                color: Theme.accent
                                anchors.bottom: parent.bottom

                                SequentialAnimation on height {
                                    running: Theme.showPlayingBars && backend && backend.playing && !islandWindow.isMediaOpen
                                    loops: Animation.Infinite
                                    NumberAnimation { from: modelData.lo; to: modelData.hi; duration: modelData.dur; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: modelData.hi; to: modelData.lo; duration: modelData.dur; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Fixed target size inside clipped shell — zero MultiEffect FBO resize / layout thrash during morph!
        MediaPopup {
            id: mediaPopupContent
            anchors.top: parent.top
            anchors.right: parent.right
            width: Theme.mediaPopupWidth
            height: implicitHeight
            backend: islandWindow.backend
            opacity: islandWindow.isMediaOpen ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(170) } }
        }

        // Scroll on Left Circle skips Prev/Next track
        WheelHandler {
            enabled: Theme.enableScrollGestures && !islandWindow.isMediaOpen
            property int accum: 0
            onWheel: function(event) {
                accum += event.angleDelta.y;
                if (Math.abs(accum) >= 120) {
                    if (backend) {
                        if (accum > 0) backend.mediaPrev();
                        else backend.mediaNext();
                    }
                    accum = 0;
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !islandWindow.isMediaOpen
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onEntered: islandWindow.leftHovered = true
            onExited: islandWindow.leftHovered = false
            onClicked: function(mouse) {
                if (!backend) return;
                if (mouse.button === Qt.RightButton) backend.openSettings("bar");
                else if (mouse.button === Qt.MiddleButton) backend.mediaPlayPause();
                else backend.openPopup("media");
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: islandWindow.isMediaOpen
            acceptedButtons: Qt.RightButton
            onClicked: if (backend) backend.openSettings("bar")
        }
    }

    // =========================================================================
    // RIGHT SATELLITE: Status Circle (+ Volume/Brightness Wheel) -> Control Center
    // =========================================================================
    RectangularShadow {
        anchors.fill: rightShell
        radius: rightShell.radius
        blur: 22
        spread: 1
        offset: Qt.vector2d(0, 6)
        color: Theme.liquidGlass ? "#3d000000" : "#9a000000"
        visible: rightShell.visible && !Theme.notchMode
    }

    Rectangle {
        id: rightShell
        anchors.left: centerShell.right
        anchors.leftMargin: 10
        y: islandWindow.baseTopY
        scale: (!islandWindow.isControlCenterOpen && islandWindow.rightHovered) ? 1.06 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }

        visible: islandWindow.showRightSatellite
        width: islandWindow.isControlCenterOpen ? ccContent.implicitWidth : Theme.barHeight
        height: islandWindow.isControlCenterOpen ? ccContent.implicitHeight : Theme.barHeight
        radius: islandWindow.isControlCenterOpen ? Theme.panelRadius : height / 2

        color: Theme.shell
        border.width: 0
        clip: true

        Behavior on width {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on height {
            SpringAnimation { spring: Theme.springStiffness; damping: Theme.springDamping; epsilon: 0.5 }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.animDuration(220); easing.type: Easing.OutCubic }
        }
        Behavior on y {
            NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic }
        }

        // Fixed barHeight x barHeight so Canvas NEVER repaints when Control Center morphs!
        GlassOverlay {}

        StatusCircle {
            anchors.top: parent.top
            anchors.left: parent.left
            width: Theme.barHeight
            height: Theme.barHeight
            backend: islandWindow.backend
            hovered: islandWindow.rightHovered
            opacity: islandWindow.isControlCenterOpen ? 0 : 1
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(140) } }
        }

        // Fixed target size inside clipped shell — zero Bento Grid / MultiEffect thrash during morph!
        ControlCenter {
            id: ccContent
            anchors.top: parent.top
            anchors.left: parent.left
            width: implicitWidth
            height: implicitHeight
            backend: islandWindow.backend
            opacity: islandWindow.isControlCenterOpen ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animDuration(170) } }
        }

        // Scroll on Right Circle adjusts Volume (Shift+Scroll adjusts Brightness!)
        WheelHandler {
            enabled: Theme.enableScrollGestures && !islandWindow.isControlCenterOpen
            property int accum: 0
            onWheel: function(event) {
                accum += event.angleDelta.y;
                if (Math.abs(accum) >= 120) {
                    var step = accum > 0 ? 0.05 : -0.05;
                    if (backend) {
                        if (event.modifiers & Qt.ShiftModifier) backend.adjustBrightness(step);
                        else backend.adjustVolume(step);
                    }
                    accum = 0;
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !islandWindow.isControlCenterOpen
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onEntered: islandWindow.rightHovered = true
            onExited: islandWindow.rightHovered = false
            onClicked: function(mouse) {
                if (!backend) return;
                if (mouse.button === Qt.RightButton) backend.openSettings("cc");
                else if (mouse.button === Qt.MiddleButton) backend.openPopup("clipboard");
                else backend.openPopup("controlCenter");
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: islandWindow.isControlCenterOpen
            acceptedButtons: Qt.RightButton
            onClicked: if (backend) backend.openSettings("cc")
        }
    }
}
