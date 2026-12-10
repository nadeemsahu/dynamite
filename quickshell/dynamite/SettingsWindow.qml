// Dynamite V3 — Settings Application & Interactive Control Center Grid Editor
// Right-click any Dynamic Island satellite (or call IPC toggleSettings) to open.

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

PanelWindow {
    id: settingsWin
    property var backend: null

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: backend ? backend.showSettings : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dynamite-settings"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string page: "bar"
    property var pageHistory: ["bar"]
    property int historyIdx: 0
    property string selectedTileId: "media"

    onVisibleChanged: {
        if (visible && backend && backend.settingsInitialPage) {
            goToPage(backend.settingsInitialPage);
        }
    }

    function goToPage(p) {
        if (p === page) return;
        var h = pageHistory.slice(0, historyIdx + 1);
        h.push(p);
        pageHistory = h;
        historyIdx = h.length - 1;
        page = p;
    }

    function goBack() {
        if (historyIdx > 0) {
            historyIdx -= 1;
            page = pageHistory[historyIdx];
        }
    }

    function goForward() {
        if (historyIdx < pageHistory.length - 1) {
            historyIdx += 1;
            page = pageHistory[historyIdx];
        }
    }

    readonly property var navItems: [
        { key: "bar",           label: "Bar & Island",   icon: "web_asset",     desc: "Shape and size of the island, notch mode, and live satellites." },
        { key: "clock",         label: "Clock & Date",   icon: "schedule",      desc: "Time formatting and center pill hover calendar strip." },
        { key: "appearance",    label: "Appearance",     icon: "palette",       desc: "System-wide theme presets and album art tinting." },
        { key: "motion",        label: "Motion",         icon: "animation",     desc: "Spring physics stiffness, damping, and transition speed." },
        { key: "notifications", label: "Notifications",  icon: "notifications", desc: "Top-island notification toasts, timeout, and Peace mode." },
        { key: "cc",            label: "Control Center", icon: "tune",          desc: "Arrange, resize, add, and remove modular Control Center tiles." },
        { key: "system",        label: "System",         icon: "settings",      desc: "Live Quickshell service status and configuration reset." }
    ]

    readonly property var currentNav: {
        for (var i = 0; i < navItems.length; i++) {
            if (navItems[i].key === page) return navItems[i];
        }
        return navItems[0];
    }

    // Inline reusable slider row matching the video's slim Settings slider style
    component SettingSlider: ColumnLayout {
        id: sRoot
        property string label: ""
        property real value: 0
        property real minVal: 0
        property real maxVal: 100
        property real step: 1
        property string unit: " px"
        property int decimals: 0
        signal valueEdited(real v)

        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: sRoot.label
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: Theme.text
                Layout.fillWidth: true
            }
            Text {
                text: sRoot.value.toFixed(sRoot.decimals) + sRoot.unit
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textDim
            }
        }

        Item {
            id: sTrackWrap
            Layout.fillWidth: true
            Layout.preferredHeight: 22

            readonly property real ratio: Math.max(0, Math.min(1, (sRoot.value - sRoot.minVal) / Math.max(0.0001, sRoot.maxVal - sRoot.minVal)))

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 5
                radius: 2.5
                color: "#20ffffff"

                Rectangle {
                    width: parent.width * sTrackWrap.ratio
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                }
            }

            Rectangle {
                width: 14
                height: 14
                radius: 7
                color: Theme.text
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * sTrackWrap.ratio - width / 2))
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function applyX(mx) {
                    var r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    var raw = sRoot.minVal + r * (sRoot.maxVal - sRoot.minVal);
                    var stepped = Math.round(raw / sRoot.step) * sRoot.step;
                    sRoot.valueEdited(Math.max(sRoot.minVal, Math.min(sRoot.maxVal, stepped)));
                }
                onPressed: function(mouse) { applyX(mouse.x); }
                onPositionChanged: function(mouse) { if (pressed) applyX(mouse.x); }
            }
        }
    }

    // Inline toggle row
    component SettingToggle: RowLayout {
        id: tRoot
        property string label: ""
        property string subtitle: ""
        property bool checked: false
        signal toggled(bool on)

        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: tRoot.label
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: tRoot.subtitle !== ""
                text: tRoot.subtitle
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textFaint
                elide: Text.ElideRight
            }
        }

        Toggle {
            checked: tRoot.checked
            onToggled: function(on) { tRoot.toggled(on); }
        }
    }

    // Escape closes settings
    Shortcut {
        sequence: "Escape"
        enabled: settingsWin.visible
        onActivated: if (backend) backend.showSettings = false
    }

    // Click outside card to close (no dark backdrop dim, matching video frame_05_30)
    MouseArea {
        anchors.fill: parent
        onClicked: if (backend) backend.showSettings = false
    }

    RectangularShadow {
        anchors.fill: cardFrame
        radius: cardFrame.radius
        blur: 32
        spread: 2
        offset: Qt.vector2d(0, 10)
        color: Theme.liquidGlass ? "#42000000" : "#b0000000"
    }

    // Centered Settings Card
    Rectangle {
        id: cardFrame
        anchors.centerIn: parent
        width: Math.min(920, parent.width - 80)
        height: Math.min(640, parent.height - 90)
        radius: 22
        color: Theme.shell
        border.width: 0
        clip: true

        GlassOverlay { strong: true }

        // Absorb clicks inside the card
        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // =================================================================
            // LEFT SIDEBAR
            // =================================================================
            Rectangle {
                Layout.preferredWidth: 215
                Layout.fillHeight: true
                color: Theme.panel

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    // Search box
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        Layout.bottomMargin: 6
                        radius: 12
                        color: Theme.card
                        border.color: searchInput.activeFocus ? Theme.accent : Theme.cardBorder
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                text: "search"
                                font.family: Theme.iconFont
                                font.pixelSize: 16
                                color: Theme.textFaint
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search Settings"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: Theme.textFaint
                                    visible: searchInput.text === ""
                                }
                            }
                        }
                    }

                    Repeater {
                        model: settingsWin.navItems
                        delegate: Rectangle {
                            readonly property bool active: settingsWin.page === modelData.key
                            readonly property bool matches: searchInput.text.trim() === ""
                                || modelData.label.toLowerCase().indexOf(searchInput.text.toLowerCase().trim()) !== -1
                                || modelData.desc.toLowerCase().indexOf(searchInput.text.toLowerCase().trim()) !== -1

                            visible: matches
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            radius: 12
                            color: active ? Theme.cardHover : (navMa.containsMouse ? Theme.card : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 13
                                    color: active ? Theme.accent : Theme.accentDim

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        font.family: Theme.iconFont
                                        font.pixelSize: 15
                                        color: active ? Theme.accentText : Theme.accent
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: active ? Font.DemiBold : Font.Normal
                                    color: active ? Theme.text : Theme.textDim
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: navMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: settingsWin.goToPage(modelData.key)
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.cardBorder
            }

            // =================================================================
            // RIGHT CONTENT AREA
            // =================================================================
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Top nav arrows + close button
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 18
                    Layout.rightMargin: 18
                    Layout.topMargin: 14
                    Layout.bottomMargin: 8
                    spacing: 6

                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: backNavMa.containsMouse ? Theme.cardHover : Theme.card
                        opacity: settingsWin.historyIdx > 0 ? 1.0 : 0.4
                        Text {
                            anchors.centerIn: parent
                            text: "arrow_back"
                            font.family: Theme.iconFont
                            font.pixelSize: 15
                            color: Theme.text
                        }
                        MouseArea {
                            id: backNavMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: settingsWin.goBack()
                        }
                    }

                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: fwdNavMa.containsMouse ? Theme.cardHover : Theme.card
                        opacity: settingsWin.historyIdx < settingsWin.pageHistory.length - 1 ? 1.0 : 0.4
                        Text {
                            anchors.centerIn: parent
                            text: "arrow_forward"
                            font.family: Theme.iconFont
                            font.pixelSize: 15
                            color: Theme.text
                        }
                        MouseArea {
                            id: fwdNavMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: settingsWin.goForward()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: closeWinMa.containsMouse ? Theme.cardHover : Theme.card
                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: Theme.iconFont
                            font.pixelSize: 16
                            color: Theme.textDim
                        }
                        MouseArea {
                            id: closeWinMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.showSettings = false
                        }
                    }
                }

                // Scrollable Page Stack
                Flickable {
                    id: pageFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 20
                    Layout.rightMargin: 20
                    Layout.bottomMargin: 18
                    contentWidth: width
                    contentHeight: pageBody.implicitHeight + 20
                    clip: true

                    ColumnLayout {
                        id: pageBody
                        width: pageFlick.width
                        spacing: 14

                        // Hero Banner (hidden on Control Center editor for max grid space, or compact)
                        Rectangle {
                            visible: settingsWin.page !== "cc"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 112
                            radius: 18
                            color: Theme.panel
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 40; height: 40; radius: 20
                                    color: Theme.accentDim
                                    Text {
                                        anchors.centerIn: parent
                                        text: settingsWin.currentNav.icon
                                        font.family: Theme.iconFont
                                        font.pixelSize: 20
                                        color: Theme.accent
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: settingsWin.currentNav.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 16
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: settingsWin.currentNav.desc
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.textDim
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 1: BAR & ISLAND
                        // =====================================================
                        ColumnLayout {
                            visible: settingsWin.page === "bar"
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: barGroup1.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: barGroup1
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14

                                    SettingToggle {
                                        label: "Notch mode"
                                        subtitle: "Attach top of center pill flush to the screen edge"
                                        checked: Theme.notchMode
                                        onToggled: function(on) { Theme.notchMode = on; backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Reserve top space"
                                        subtitle: "Keep tiled windows below the island instead of overlapping tabs"
                                        checked: Theme.reserveTopSpace
                                        onToggled: function(on) { Theme.reserveTopSpace = on; backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Bar height"
                                        value: Theme.barHeight; minVal: 26; maxVal: 48; step: 1
                                        onValueEdited: function(v) { Theme.barHeight = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Collapsed width"
                                        value: Theme.collapsedWidth; minVal: 72; maxVal: 160; step: 1
                                        onValueEdited: function(v) { Theme.collapsedWidth = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Expanded height (date strip)"
                                        value: Theme.expandedHeight; minVal: 96; maxVal: 170; step: 1
                                        onValueEdited: function(v) { Theme.expandedHeight = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Gap from screen edge"
                                        value: Theme.gapFromEdge; minVal: 0; maxVal: 32; step: 1
                                        onValueEdited: function(v) { Theme.gapFromEdge = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Inner padding"
                                        value: Theme.innerPadding; minVal: 1; maxVal: 8; step: 1
                                        onValueEdited: function(v) { Theme.innerPadding = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Corner radius (expanded)"
                                        value: Theme.panelRadius; minVal: 14; maxVal: 44; step: 1
                                        onValueEdited: function(v) { Theme.panelRadius = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Status circle (battery and Wi-Fi)"
                                        checked: Theme.showStatusCircle
                                        onToggled: function(on) { Theme.showStatusCircle = on; backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Album art circle while a player is open"
                                        checked: Theme.showAlbumCircle
                                        onToggled: function(on) { Theme.showAlbumCircle = on; backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Stage lift on hover"
                                        value: Theme.hoverLift; minVal: 0; maxVal: 18; step: 1
                                        onValueEdited: function(v) { Theme.hoverLift = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Satellite scroll gestures"
                                        subtitle: "Scroll status circle for volume (Shift for brightness), album for track skip, clock for workspaces"
                                        checked: Theme.enableScrollGestures
                                        onToggled: function(on) { Theme.enableScrollGestures = on; backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Playing waveform micro-bars"
                                        subtitle: "Animate 3 mini equalizer bars over the album art circle while audio plays"
                                        checked: Theme.showPlayingBars
                                        onToggled: function(on) { Theme.showPlayingBars = on; backend.saveSettings(); }
                                    }

                                    SettingToggle {
                                        label: "Workspace pills in hover strip"
                                        subtitle: "Show clickable Hyprland workspaces beneath the hovered date strip"
                                        checked: Theme.showHoverWorkspaces
                                        onToggled: function(on) { Theme.showHoverWorkspaces = on; backend.saveSettings(); }
                                    }
                                }
                            }

                            Text {
                                text: "Panel widths"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.textFaint
                                Layout.leftMargin: 4
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: barGroup2.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: barGroup2
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14

                                    SettingSlider {
                                        label: "Calendar"
                                        value: Theme.calendarWidth; minVal: 300; maxVal: 440; step: 4
                                        onValueEdited: function(v) { Theme.calendarWidth = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Media player"
                                        value: Theme.mediaPopupWidth; minVal: 360; maxVal: 540; step: 4
                                        onValueEdited: function(v) { Theme.mediaPopupWidth = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Theme switcher"
                                        value: Theme.themeSwitcherWidth; minVal: 480; maxVal: 680; step: 4
                                        onValueEdited: function(v) { Theme.themeSwitcherWidth = Math.round(v); backend.saveSettings(); }
                                    }

                                    SettingSlider {
                                        label: "Notification toast"
                                        value: Theme.notificationWidth; minVal: 320; maxVal: 500; step: 4
                                        onValueEdited: function(v) { Theme.notificationWidth = Math.round(v); backend.saveSettings(); }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 2: CLOCK & DATE
                        // =====================================================
                        Rectangle {
                            visible: settingsWin.page === "clock"
                            Layout.fillWidth: true
                            Layout.preferredHeight: clockCol.implicitHeight + 28
                            radius: 18
                            color: Theme.panel
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                id: clockCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 14

                                SettingToggle {
                                    label: "24-hour clock format"
                                    subtitle: "Display time as 23:28 instead of 11:28 PM"
                                    checked: Theme.use24Hour
                                    onToggled: function(on) { Theme.use24Hour = on; backend.saveSettings(); }
                                }

                                SettingToggle {
                                    label: "Expand date strip on hover"
                                    subtitle: "Hovering the center clock pill morphs into a 5-day date strip"
                                    checked: Theme.showDateStripOnHover
                                    onToggled: function(on) { Theme.showDateStripOnHover = on; backend.saveSettings(); }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 3: APPEARANCE (Live Theme Presets & Tint)
                        // =====================================================
                        ColumnLayout {
                            visible: settingsWin.page === "appearance"
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: appThemeCol.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: appThemeCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Theme presets"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: Theme.text
                                            Layout.fillWidth: true
                                        }
                                        Rectangle {
                                            width: 146; height: 28; radius: 14
                                            color: openSwMa.containsMouse ? Theme.cardHover : Theme.card
                                            border.color: Theme.cardBorder
                                            Text {
                                                anchors.centerIn: parent
                                                text: "Open pill switcher"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                                color: Theme.accent
                                            }
                                            MouseArea {
                                                id: openSwMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    backend.showSettings = false;
                                                    backend.openPopup("themeSwitcher");
                                                }
                                            }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: 10
                                        columnSpacing: 10

                                        Repeater {
                                            model: Theme.presets
                                            delegate: Rectangle {
                                                readonly property bool isCur: Theme.themeId === modelData.id
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 74
                                                radius: 16
                                                color: isCur ? Theme.cardHover : Theme.card
                                                border.color: isCur ? Theme.accent : Theme.cardBorder
                                                border.width: isCur ? 2 : 1

                                                ColumnLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 8

                                                    Row {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        spacing: 5
                                                        Repeater {
                                                            model: modelData.swatches
                                                            delegate: Rectangle {
                                                                width: 12; height: 12; radius: 6
                                                                color: modelData
                                                                border.color: "#22ffffff"
                                                                border.width: 1
                                                            }
                                                        }
                                                    }

                                                    Text {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        text: modelData.label
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 12
                                                        font.weight: isCur ? Font.DemiBold : Font.Normal
                                                        color: isCur ? Theme.text : Theme.textDim
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        Theme.applyTheme(modelData.id);
                                                        backend.saveSettings();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Liquid Glass Material Controls
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: glassCol.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: glassCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    SettingToggle {
                                        label: "Liquid Glass"
                                        subtitle: "Real Hyprland backdrop blur, specular rim & refractive glass sheen"
                                        checked: Theme.liquidGlass
                                        onToggled: function(on) {
                                            Theme.liquidGlass = on;
                                            backend.saveSettings();
                                        }
                                    }

                                    SettingSlider {
                                        visible: Theme.liquidGlass
                                        label: "Glass opacity"
                                        value: Math.round(Theme.glassOpacity * 100)
                                        minVal: 32; maxVal: 85; step: 1; unit: "%"
                                        onValueEdited: function(v) {
                                            Theme.glassOpacity = Math.round(v) / 100.0;
                                            backend.saveSettings();
                                        }
                                    }
                                }
                            }

                            // V4 Custom Accent Color Swatches
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: accentCol.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: accentCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Custom accent override"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: Theme.text
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: Theme.customAccent !== "" ? Theme.customAccent.toUpperCase() : "Preset default"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: Theme.accent
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Repeater {
                                            model: Theme.accentSwatches
                                            delegate: Rectangle {
                                                readonly property bool isSel: Theme.customAccent === modelData.hex
                                                width: modelData.hex === "" ? 64 : 28
                                                height: 28
                                                radius: 14
                                                color: modelData.hex === "" ? Theme.card : modelData.hex
                                                border.color: isSel ? Theme.text : "#28ffffff"
                                                border.width: isSel ? 2 : 1

                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: modelData.hex === ""
                                                    text: "Preset"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    color: isSel ? Theme.accent : Theme.textDim
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: modelData.hex !== "" && isSel
                                                    text: "check"
                                                    font.family: Theme.iconFont
                                                    font.pixelSize: 15
                                                    color: Theme.accentText
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        Theme.customAccent = modelData.hex;
                                                        backend.saveSettings();
                                                    }
                                                }
                                            }
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: tintCol.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: tintCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    SettingSlider {
                                        label: "Control Center album art accent tint"
                                        value: Math.round(Theme.albumTintStrength * 100)
                                        minVal: 0; maxVal: 100; step: 2; unit: "%"
                                        onValueEdited: function(v) {
                                            Theme.albumTintStrength = v / 100.0;
                                            backend.saveSettings();
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 4: MOTION
                        // =====================================================
                        Rectangle {
                            visible: settingsWin.page === "motion"
                            Layout.fillWidth: true
                            Layout.preferredHeight: motCol.implicitHeight + 28
                            radius: 18
                            color: Theme.panel
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                id: motCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 14

                                SettingSlider {
                                    label: "Spring stiffness"
                                    value: Theme.springStiffness; minVal: 1.5; maxVal: 6.0; step: 0.1; unit: ""; decimals: 1
                                    onValueEdited: function(v) { Theme.springStiffness = v; backend.saveSettings(); }
                                }

                                SettingSlider {
                                    label: "Spring damping"
                                    value: Theme.springDamping; minVal: 0.15; maxVal: 0.70; step: 0.02; unit: ""; decimals: 2
                                    onValueEdited: function(v) { Theme.springDamping = v; backend.saveSettings(); }
                                }

                                SettingSlider {
                                    label: "Animation speed multiplier"
                                    value: Theme.animSpeed; minVal: 0.5; maxVal: 2.0; step: 0.1; unit: "x"; decimals: 1
                                    onValueEdited: function(v) { Theme.animSpeed = v; backend.saveSettings(); }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 5: NOTIFICATIONS
                        // =====================================================
                        Rectangle {
                            visible: settingsWin.page === "notifications"
                            Layout.fillWidth: true
                            Layout.preferredHeight: notifSetCol.implicitHeight + 28
                            radius: 18
                            color: Theme.panel
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                id: notifSetCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 14

                                SettingToggle {
                                    label: "Top-island notification toasts"
                                    subtitle: "Morph the center clock pill briefly when a new notification arrives"
                                    checked: Theme.enableNotifToasts
                                    onToggled: function(on) { Theme.enableNotifToasts = on; backend.saveSettings(); }
                                }

                                SettingToggle {
                                    label: "Peace mode (Do Not Disturb)"
                                    subtitle: "Silence incoming toast banners"
                                    checked: backend ? backend.peaceMode : false
                                    onToggled: if (backend) backend.togglePeace()
                                }

                                SettingSlider {
                                    label: "Toast visibility duration"
                                    value: Theme.notifTimeoutMs / 1000.0; minVal: 1.5; maxVal: 10.0; step: 0.5; unit: " s"; decimals: 1
                                    onValueEdited: function(v) { Theme.notifTimeoutMs = Math.round(v * 1000); backend.saveSettings(); }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: backend ? (backend.notificationHistory.length + " notifications in history") : ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.textDim
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        width: 112; height: 30; radius: 15
                                        color: clrNotifMa.containsMouse ? Theme.cardHover : Theme.card
                                        border.color: Theme.cardBorder
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Clear history"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: Theme.text
                                        }
                                        MouseArea {
                                            id: clrNotifMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: if (backend) backend.clearAllNotifications()
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 6: INTERACTIVE CONTROL CENTER GRID EDITOR (Video 16:35–20:30)
                        // =====================================================
                        ColumnLayout {
                            id: ccEditorPage
                            visible: settingsWin.page === "cc"
                            Layout.fillWidth: true
                            spacing: 12

                            readonly property int edCols: backend ? backend.ccColumns : 7
                            readonly property int edGap: 6
                            readonly property int edCellW: Math.min(50, Math.floor((pageFlick.width - 40 - (edCols - 1) * edGap) / edCols))
                            readonly property int edCellH: 52
                            readonly property int edGridRows: Math.max(6, (backend ? backend.ccTotalRows : 6) + 1)

                            readonly property var selectedTileObj: {
                                if (!backend) return null;
                                for (var i = 0; i < backend.ccTiles.length; i++) {
                                    if (backend.ccTiles[i].id === settingsWin.selectedTileId) return backend.ccTiles[i];
                                }
                                return backend.ccTiles.length > 0 ? backend.ccTiles[0] : null;
                            }

                            // Top Layout Toolbar: 5 6 7 8 9 | Tidy | Undo | Reset
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: "Layout"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: Theme.textDim
                                }

                                Rectangle {
                                    height: 28
                                    width: colRow.implicitWidth + 8
                                    radius: 14
                                    color: Theme.panel
                                    border.color: Theme.cardBorder

                                    Row {
                                        id: colRow
                                        anchors.centerIn: parent
                                        spacing: 2

                                        Repeater {
                                            model: [5, 6, 7, 8, 9]
                                            delegate: Rectangle {
                                                readonly property bool isCur: backend && backend.ccColumns === modelData
                                                width: 24; height: 22; radius: 11
                                                color: isCur ? Theme.accent : "transparent"
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: String(modelData)
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    font.weight: isCur ? Font.Bold : Font.Normal
                                                    color: isCur ? Theme.accentText : Theme.textDim
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: if (backend) backend.setCcColumns(modelData)
                                                }
                                            }
                                        }
                                    }
                                }

                                // Tidy / Undo / Reset buttons
                                Repeater {
                                    model: [
                                        { id: "tidy",  label: "Tidy" },
                                        { id: "undo",  label: "Undo" },
                                        { id: "reset", label: "Reset" }
                                    ]
                                    delegate: Rectangle {
                                        readonly property bool enabledBtn: modelData.id !== "undo" || (backend && backend.canUndo)
                                        width: 54; height: 28; radius: 14
                                        color: tbMa.containsMouse && enabledBtn ? Theme.cardHover : Theme.panel
                                        border.color: Theme.cardBorder
                                        opacity: enabledBtn ? 1.0 : 0.4

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: Theme.text
                                        }

                                        MouseArea {
                                            id: tbMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: enabledBtn
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (!backend) return;
                                                if (modelData.id === "tidy") backend.tidyTiles();
                                                else if (modelData.id === "undo") backend.undoLayout();
                                                else backend.resetLayout();
                                            }
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: "Drag to move · corner to resize"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.textFaint
                                }
                            }

                            // Interactive Grid Stage Canvas
                            Item {
                                id: editorStage
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: ccEditorPage.edCols * ccEditorPage.edCellW + (ccEditorPage.edCols - 1) * ccEditorPage.edGap
                                Layout.preferredHeight: ccEditorPage.edGridRows * ccEditorPage.edCellH + (ccEditorPage.edGridRows - 1) * ccEditorPage.edGap

                                // Subtle circular grid slot dots underneath
                                Repeater {
                                    model: ccEditorPage.edCols * ccEditorPage.edGridRows
                                    delegate: Rectangle {
                                        readonly property int c: index % ccEditorPage.edCols
                                        readonly property int r: Math.floor(index / ccEditorPage.edCols)
                                        x: c * (ccEditorPage.edCellW + ccEditorPage.edGap)
                                        y: r * (ccEditorPage.edCellH + ccEditorPage.edGap) + (ccEditorPage.edCellH - ccEditorPage.edCellW) / 2
                                        width: ccEditorPage.edCellW
                                        height: ccEditorPage.edCellW
                                        radius: width / 2
                                        color: "#0bffffff"
                                    }
                                }

                                // Live non-interactive tile visuals
                                ControlCenterTiles {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    backend: settingsWin.backend
                                    cellWidth: ccEditorPage.edCellW
                                    cellHeight: ccEditorPage.edCellH
                                    cellGap: ccEditorPage.edGap
                                    interactive: false
                                }

                                // Interactive Drag / Select / Resize / Remove Overlays
                                Repeater {
                                    model: backend ? backend.ccTiles : []
                                    delegate: Rectangle {
                                        id: edHandle
                                        readonly property var td: modelData
                                        readonly property bool isSel: settingsWin.selectedTileId === td.id

                                        x: td.col * (ccEditorPage.edCellW + ccEditorPage.edGap)
                                        y: td.row * (ccEditorPage.edCellH + ccEditorPage.edGap)
                                        width: td.colSpan * ccEditorPage.edCellW + Math.max(0, td.colSpan - 1) * ccEditorPage.edGap
                                        height: td.rowSpan * ccEditorPage.edCellH + Math.max(0, td.rowSpan - 1) * ccEditorPage.edGap
                                        radius: (td.colSpan === 1 && td.rowSpan === 1) ? Math.min(width, height) / 2 : 18
                                        color: "transparent"
                                        border.color: isSel ? Theme.accent : (tileDragMa.containsMouse ? Theme.panelBorder : "transparent")
                                        border.width: isSel ? 2 : 1

                                        // Drag to move across slots
                                        MouseArea {
                                            id: tileDragMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                            property real pressLocalX: 0
                                            property real pressLocalY: 0

                                            onPressed: function(mouse) {
                                                settingsWin.selectedTileId = td.id;
                                                pressLocalX = mouse.x;
                                                pressLocalY = mouse.y;
                                            }
                                            onPositionChanged: function(mouse) {
                                                if (!pressed || !backend) return;
                                                var pt = edHandle.mapToItem(editorStage, mouse.x - pressLocalX, mouse.y - pressLocalY);
                                                var stepX = ccEditorPage.edCellW + ccEditorPage.edGap;
                                                var stepY = ccEditorPage.edCellH + ccEditorPage.edGap;
                                                var targetCol = Math.round(pt.x / stepX);
                                                var targetRow = Math.round(pt.y / stepY);
                                                if (targetCol !== td.col || targetRow !== td.row) {
                                                    backend.moveTile(td.id, targetCol, targetRow);
                                                }
                                            }
                                        }

                                        // Top-left red remove '-' badge
                                        Rectangle {
                                            visible: edHandle.isSel
                                            x: -6; y: -6
                                            width: 20; height: 20; radius: 10
                                            color: Theme.danger
                                            z: 5

                                            Text {
                                                anchors.centerIn: parent
                                                text: "remove"
                                                font.family: Theme.iconFont
                                                font.pixelSize: 13
                                                color: "#ffffff"
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: if (backend) backend.removeTile(td.id)
                                            }
                                        }

                                        // Bottom-right corner resize handle
                                        Rectangle {
                                            visible: edHandle.isSel
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: -3
                                            width: 18; height: 18; radius: 9
                                            color: Theme.accent
                                            z: 5

                                            Text {
                                                anchors.centerIn: parent
                                                text: "open_in_full"
                                                font.family: Theme.iconFont
                                                font.pixelSize: 11
                                                color: Theme.accentText
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.SizeFDiagCursor
                                                onPositionChanged: function(mouse) {
                                                    if (!pressed || !backend) return;
                                                    var pt = parent.mapToItem(editorStage, mouse.x, mouse.y);
                                                    var stepX = ccEditorPage.edCellW + ccEditorPage.edGap;
                                                    var stepY = ccEditorPage.edCellH + ccEditorPage.edGap;
                                                    var newCs = Math.max(1, Math.min(backend.ccColumns, Math.round((pt.x - edHandle.x) / stepX)));
                                                    var newRs = Math.max(1, Math.min(4, Math.round((pt.y - edHandle.y) / stepY)));
                                                    if (newCs !== td.colSpan || newRs !== td.rowSpan) {
                                                        backend.resizeTile(td.id, newCs, newRs);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Selected Tile Size Presets Bar
                            RowLayout {
                                visible: ccEditorPage.selectedTileObj !== null
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    readonly property var sel: ccEditorPage.selectedTileObj
                                    readonly property var meta: sel && backend ? backend.tileCatalog[sel.id] : null
                                    text: (meta ? meta.label : "") + (sel ? (" · " + sel.colSpan + "×" + sel.rowSpan) : "")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Repeater {
                                        model: {
                                            var sel = ccEditorPage.selectedTileObj;
                                            if (!sel || !backend || !backend.tileCatalog[sel.id]) return [];
                                            var list = backend.tileCatalog[sel.id].sizes;
                                            var out = [];
                                            for (var i = 0; i < list.length; i++) {
                                                if (list[i][0] <= backend.ccColumns) out.push(list[i]);
                                            }
                                            return out;
                                        }
                                        delegate: Rectangle {
                                            readonly property var sel: ccEditorPage.selectedTileObj
                                            readonly property bool isCur: sel && sel.colSpan === modelData[0] && sel.rowSpan === modelData[1]
                                            width: 44; height: 24; radius: 12
                                            color: isCur ? Theme.accent : (szMa.containsMouse ? Theme.cardHover : Theme.panel)
                                            border.color: Theme.cardBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData[0] + "×" + modelData[1]
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.weight: isCur ? Font.Bold : Font.Normal
                                                color: isCur ? Theme.accentText : Theme.textDim
                                            }

                                            MouseArea {
                                                id: szMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (backend && ccEditorPage.selectedTileObj) {
                                                        backend.resizeTile(ccEditorPage.selectedTileObj.id, modelData[0], modelData[1]);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Add a control tray
                            ColumnLayout {
                                visible: backend && backend.availableAddTiles.length > 0
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "Add a control"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.textFaint
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: backend ? backend.availableAddTiles : []
                                        delegate: Rectangle {
                                            width: addRow.implicitWidth + 20
                                            height: 32
                                            radius: 16
                                            color: addChipMa.containsMouse ? Theme.cardHover : Theme.panel
                                            border.color: Theme.cardBorder

                                            Row {
                                                id: addRow
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text {
                                                    text: modelData.icon
                                                    font.family: Theme.iconFont
                                                    font.pixelSize: 15
                                                    color: Theme.text
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                                Text {
                                                    text: modelData.label
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 12
                                                    color: Theme.text
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                                Text {
                                                    text: modelData.defaultSize[0] + "×" + modelData.defaultSize[1]
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                    color: Theme.textFaint
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }

                                            MouseArea {
                                                id: addChipMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (backend) {
                                                        backend.addTile(modelData.id);
                                                        settingsWin.selectedTileId = modelData.id;
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // PAGE 7: SYSTEM DIAGNOSTICS & RESET
                        // =====================================================
                        ColumnLayout {
                            visible: settingsWin.page === "system"
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: sysCol.implicitHeight + 28
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                ColumnLayout {
                                    id: sysCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Text {
                                        text: "Live Services"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: Theme.text
                                    }

                                    Repeater {
                                        model: [
                                            { name: "PipeWire Audio", val: backend && backend.pwReady ? ("Connected · " + Math.round(backend.volume * 100) + "%") : "CLI fallback (wpctl)" },
                                            { name: "MPRIS Media",    val: backend && backend.hasPlayer ? (backend.playerIdentity + (backend.playing ? " (Playing)" : " (Paused)")) : "No active player" },
                                            { name: "UPower Battery", val: backend && backend.hasBattery ? (backend.battery + "%" + (backend.charging ? " · Charging" : "")) : "Desktop / AC" },
                                            { name: "Bluetooth",      val: backend && backend.btAvailable ? (backend.btOn ? ("On · " + backend.btAllDevices.length + " devices") : "Off") : "No adapter" },
                                            { name: "Hyprland Displays", val: backend ? (backend.monitors.length + " monitor(s) · WS " + backend.activeWorkspaceId) : "0" },
                                            { name: "Power Profile",  val: backend ? backend.powerProfileLabel : "Balanced" },
                                            { name: "Caffeine",       val: backend && backend.caffeineOn ? "Active (Idle Inhibited)" : "Off" },
                                            { name: "Clipboard (cliphist)", val: backend ? (backend.clipboardItems.length + " entries") : "0" },
                                            { name: "System Load",    val: backend ? ("CPU " + backend.cpuPercent + "% · RAM " + backend.ramPercent + "% · " + backend.cpuTempC + "°C") : "" },
                                            { name: "Night Light",    val: backend && backend.nightLight ? (backend.nightLightTemp + " K active") : "Off (hyprsunset ready)" }
                                        ]
                                        delegate: RowLayout {
                                            Layout.fillWidth: true
                                            Text {
                                                text: modelData.name
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                color: Theme.textDim
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: modelData.val
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                color: Theme.text
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 54
                                radius: 18
                                color: Theme.panel
                                border.color: Theme.cardBorder
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14

                                    Text {
                                        text: "Reset all settings & Control Center layout"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        color: Theme.text
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        width: 96; height: 30; radius: 15
                                        color: rstAllMa.containsMouse ? Theme.danger : "#33ea6962"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Reset All"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: rstAllMa.containsMouse ? "#ffffff" : Theme.danger
                                        }
                                        MouseArea {
                                            id: rstAllMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Theme.resetDefaults();
                                                if (backend) backend.resetLayout();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
