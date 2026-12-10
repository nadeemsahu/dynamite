// Dynamite V3 — Modular Bento Grid Tile Renderer
// Used both live in ControlCenter and interactively in SettingsWindow's grid editor.

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var backend: null
    property int cellWidth: 56
    property int cellHeight: 68
    property int cellGap: 10
    property bool interactive: true

    readonly property int cols: backend ? backend.ccColumns : 7
    readonly property int rows: backend ? backend.ccTotalRows : 6
    readonly property var tiles: backend ? backend.ccTiles : []

    implicitWidth: cols * cellWidth + Math.max(0, cols - 1) * cellGap
    implicitHeight: rows * cellHeight + Math.max(0, rows - 1) * cellGap

    Repeater {
        model: root.tiles
        delegate: Item {
            id: tileSlot
            readonly property var td: modelData
            x: td.col * (root.cellWidth + root.cellGap)
            y: td.row * (root.cellHeight + root.cellGap)
            width: td.colSpan * root.cellWidth + Math.max(0, td.colSpan - 1) * root.cellGap
            height: td.rowSpan * root.cellHeight + Math.max(0, td.rowSpan - 1) * root.cellGap

            Behavior on x { NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic } }

            // ---------- 1. Wi-Fi / Bluetooth / Peace / GameMode / NightLight / Lock / PowerProfile / Caffeine / Timer / Clipboard Pills ----------
            Rectangle {
                id: pillCard
                anchors.fill: parent
                readonly property bool isPillType: td.id === "wifi" || td.id === "bluetooth" || td.id === "peace"
                    || td.id === "gameMode" || td.id === "nightLight" || td.id === "lock"
                    || td.id === "powerProfile" || td.id === "caffeine" || td.id === "timer" || td.id === "clipboard"
                visible: isPillType

                readonly property bool isCompact: td.colSpan === 1 && td.rowSpan === 1
                readonly property bool isActive: {
                    if (!backend) return false;
                    if (td.id === "wifi") return backend.wifiOn;
                    if (td.id === "bluetooth") return backend.btOn;
                    if (td.id === "peace") return backend.peaceMode;
                    if (td.id === "gameMode") return backend.gameMode;
                    if (td.id === "nightLight") return backend.nightLight;
                    if (td.id === "powerProfile") return backend.powerProfile === "performance";
                    if (td.id === "caffeine") return backend.caffeineOn;
                    if (td.id === "timer") return backend.timerActive;
                    return false;
                }
                readonly property string tileIcon: {
                    if (td.id === "wifi") return backend && backend.wifiOn ? "wifi" : "wifi_off";
                    if (td.id === "bluetooth") return "bluetooth";
                    if (td.id === "peace") return "do_not_disturb_on";
                    if (td.id === "gameMode") return "sports_esports";
                    if (td.id === "nightLight") return "nightlight";
                    if (td.id === "powerProfile") return backend ? backend.powerProfileIcon : "bolt";
                    if (td.id === "caffeine") return "coffee";
                    if (td.id === "timer") return "timer";
                    if (td.id === "clipboard") return "content_paste";
                    return "lock";
                }
                readonly property string tileTitle: {
                    if (td.id === "wifi") return "Wi-Fi";
                    if (td.id === "bluetooth") return "Bluetooth";
                    if (td.id === "peace") return "Peace";
                    if (td.id === "gameMode") return "Game Mode";
                    if (td.id === "nightLight") return "Night Light";
                    if (td.id === "powerProfile") return "Power";
                    if (td.id === "caffeine") return "Caffeine";
                    if (td.id === "timer") return "Focus";
                    if (td.id === "clipboard") return "Clipboard";
                    return "Lock";
                }
                readonly property string tileSubtitle: {
                    if (!backend) return "Off";
                    if (td.id === "wifi") return backend.wifiOn ? (backend.ssid ? backend.ssid : "On") : "Off";
                    if (td.id === "bluetooth") return backend.btSubtitle;
                    if (td.id === "peace") return backend.peaceMode ? "On" : "Off";
                    if (td.id === "gameMode") return backend.gameMode ? "On" : "Off";
                    if (td.id === "nightLight") return backend.nightLight ? (backend.nightLightTemp + " K") : "Off";
                    if (td.id === "powerProfile") return backend.powerProfileLabel;
                    if (td.id === "caffeine") return backend.caffeineOn ? "Awake" : "Off";
                    if (td.id === "timer") return backend.timerActive ? backend.timerDisplay : "25:00";
                    if (td.id === "clipboard") return backend.clipboardItems.length + " items";
                    return "Session";
                }

                radius: isCompact ? Math.min(width, height) / 2 : Math.min(height / 2, 34)
                color: isCompact && isActive ? Theme.accent : (bodyMa.containsMouse ? Theme.cardHover : Theme.card)
                border.color: Theme.cardBorder
                border.width: 1

                Behavior on color { ColorAnimation { duration: Theme.animDuration(160) } }

                function triggerPrimaryToggle() {
                    if (!backend) return;
                    if (td.id === "wifi") backend.toggleWifi();
                    else if (td.id === "bluetooth") backend.toggleBt();
                    else if (td.id === "peace") backend.togglePeace();
                    else if (td.id === "gameMode") backend.toggleGameMode();
                    else if (td.id === "nightLight") backend.toggleNightLight();
                    else if (td.id === "powerProfile") backend.cyclePowerProfile();
                    else if (td.id === "caffeine") backend.toggleCaffeine();
                    else if (td.id === "timer") backend.toggleTimerPause();
                    else if (td.id === "clipboard") backend.openPopup("clipboard");
                    else if (td.id === "lock") backend.lockNow();
                }

                function triggerBodyClick() {
                    if (!backend) return;
                    if (td.id === "wifi") backend.openCcSubPage("wifi");
                    else if (td.id === "bluetooth") backend.openCcSubPage("bluetooth");
                    else triggerPrimaryToggle();
                }

                // 1x1 Circle View
                Item {
                    anchors.fill: parent
                    visible: pillCard.isCompact

                    Text {
                        anchors.centerIn: parent
                        text: pillCard.tileIcon
                        font.family: Theme.iconFont
                        font.pixelSize: 21
                        color: pillCard.isActive ? Theme.accentText : Theme.text
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pillCard.triggerPrimaryToggle()
                    }
                }

                // Multi-column Pill View
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 14
                    spacing: 12
                    visible: !pillCard.isCompact

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 21
                        color: pillCard.isActive ? Theme.accent : "#18ffffff"
                        Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

                        Text {
                            anchors.centerIn: parent
                            text: pillCard.tileIcon
                            font.family: Theme.iconFont
                            font.pixelSize: 20
                            color: pillCard.isActive ? Theme.accentText : Theme.textDim
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.interactive
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pillCard.triggerPrimaryToggle()
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: pillCard.tileTitle
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.text
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: pillCard.tileSubtitle
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.textDim
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: bodyMa
                    anchors.fill: parent
                    anchors.leftMargin: pillCard.isCompact ? 0 : 58
                    enabled: root.interactive && !pillCard.isCompact
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pillCard.triggerBodyClick()
                }
            }

            // ---------- 2. Now Playing (Accent-Tinted Media Tile) ----------
            MediaCard {
                anchors.fill: parent
                visible: td.id === "media"
                backend: root.backend
                colSpan: td.colSpan
                rowSpan: td.rowSpan
                interactive: root.interactive
            }

            // ---------- 3. Display Brightness Slider Tile ----------
            Rectangle {
                anchors.fill: parent
                visible: td.id === "display"
                readonly property bool isVert: td.rowSpan > td.colSpan
                radius: isVert ? Math.min(width / 2, 26) : Theme.cardRadius
                color: Theme.card
                border.color: Theme.cardBorder
                border.width: 1

                SliderRow {
                    anchors.fill: parent
                    anchors.leftMargin: parent.isVert ? 6 : 12
                    anchors.rightMargin: parent.isVert ? 6 : 12
                    anchors.topMargin: parent.isVert ? 6 : 8
                    anchors.bottomMargin: parent.isVert ? 6 : 8
                    vertical: parent.isVert
                    showHeader: !parent.isVert && td.colSpan >= 4
                    showChevron: !parent.isVert && td.colSpan >= 4
                    interactive: root.interactive
                    icon: "brightness_6"
                    label: "Display"
                    value: backend ? backend.brightness : 0.5
                    onMoved: function(v) { if (backend) backend.setBrightness(v, false); }
                    onExpandClicked: if (backend) backend.openCcSubPage("display")
                }
            }

            // ---------- 4. Sound Volume Slider Tile ----------
            Rectangle {
                anchors.fill: parent
                visible: td.id === "sound"
                readonly property bool isVert: td.rowSpan > td.colSpan
                radius: isVert ? Math.min(width / 2, 26) : Theme.cardRadius
                color: Theme.card
                border.color: Theme.cardBorder
                border.width: 1

                SliderRow {
                    anchors.fill: parent
                    anchors.leftMargin: parent.isVert ? 6 : 12
                    anchors.rightMargin: parent.isVert ? 6 : 12
                    anchors.topMargin: parent.isVert ? 6 : 8
                    anchors.bottomMargin: parent.isVert ? 6 : 8
                    vertical: parent.isVert
                    showHeader: !parent.isVert && td.colSpan >= 4
                    showChevron: !parent.isVert && td.colSpan >= 4
                    interactive: root.interactive
                    icon: backend && (backend.muted || backend.volume <= 0.005) ? "volume_off" : "volume_up"
                    label: "Sound"
                    value: backend ? Math.min(1, backend.volume) : 0.5
                    fillColor: backend && backend.muted ? Theme.textFaint : Theme.accent
                    onMoved: function(v) { if (backend) backend.setVolume(v); }
                    onIconClicked: if (backend) backend.toggleMute()
                    onExpandClicked: if (backend) backend.openCcSubPage("sound")
                }
            }

            // ---------- 5. Live Notifications Tile ----------
            Rectangle {
                anchors.fill: parent
                visible: td.id === "notifications"
                radius: Theme.cardRadius
                color: Theme.card
                border.color: Theme.cardBorder
                border.width: 1
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Notifications"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.textDim
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: backend && backend.notificationHistory.length > 0
                            text: "Clear all"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: clearAllMa.containsMouse ? Theme.text : Theme.textDim

                            MouseArea {
                                id: clearAllMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: root.interactive
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (backend) backend.clearAllNotifications()
                            }
                        }
                    }

                    // Empty state
                    Text {
                        visible: !backend || backend.notificationHistory.length === 0
                        text: backend && backend.peaceMode ? "Peace mode on — notifications silenced" : "No notifications"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textFaint
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: Text.AlignTop
                    }

                    // Live notification list
                    ListView {
                        visible: backend && backend.notificationHistory.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        interactive: root.interactive
                        model: backend ? backend.notificationHistory : []

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: notifCol.implicitHeight + 16
                            radius: 14
                            color: Theme.panel
                            border.color: Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 15
                                    color: Theme.cardHover
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        source: modelData.image ? modelData.image : ""
                                        fillMode: Image.PreserveAspectCrop
                                        visible: modelData.image && modelData.image !== ""
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "notifications"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 15
                                        color: Theme.accent
                                        visible: !modelData.image || modelData.image === ""
                                    }
                                }

                                ColumnLayout {
                                    id: notifCol
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.appName || "App"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textFaint
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.summary || ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.body || ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: Theme.textDim
                                        elide: Text.ElideRight
                                        visible: text !== ""
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    Layout.alignment: Qt.AlignTop
                                    radius: 11
                                    color: disMa.containsMouse ? Theme.cardHover : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "close"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 14
                                        color: Theme.textFaint
                                    }

                                    MouseArea {
                                        id: disMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: root.interactive
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (backend) backend.dismissNotification(modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---------- 6. V4 Capture Tools Tile (Screenshot / Record / Color Picker) ----------
            Rectangle {
                anchors.fill: parent
                visible: td.id === "capture"
                readonly property bool isCompact: td.colSpan === 1
                radius: isCompact ? Math.min(width, height) / 2 : Theme.cardRadius
                color: Theme.card
                border.color: Theme.cardBorder
                border.width: 1

                // 1x1 quick region screenshot
                Item {
                    anchors.fill: parent
                    visible: parent.isCompact
                    Text {
                        anchors.centerIn: parent
                        text: "photo_camera"
                        font.family: Theme.iconFont
                        font.pixelSize: 20
                        color: Theme.text
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.interactive
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (backend) backend.screenshotRegion()
                    }
                }

                // Multi-column 3-tool quick action bar
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6
                    visible: !parent.isCompact

                    Repeater {
                        model: [
                            { id: "shot", icon: "photo_camera", label: "Shot" },
                            { id: "rec",  icon: "radio_button_checked", label: "Rec" },
                            { id: "pick", icon: "colorize", label: "Pick" }
                        ]
                        delegate: Rectangle {
                            readonly property bool isRecActive: modelData.id === "rec" && backend && backend.isRecording
                            readonly property string displayLabel: isRecActive ? backend.recordDisplay : modelData.label
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 14
                            color: isRecActive ? Theme.danger : (capMa.containsMouse ? Theme.cardHover : Theme.panel)
                            border.color: Theme.cardBorder
                            border.width: 1

                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                Text {
                                    text: modelData.icon
                                    font.family: Theme.iconFont
                                    font.pixelSize: 16
                                    color: isRecActive ? "#ffffff" : Theme.accent
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    visible: td.colSpan >= 4
                                    text: displayLabel
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: isRecActive ? "#ffffff" : Theme.text
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: capMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: root.interactive
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!backend) return;
                                    if (modelData.id === "shot") backend.screenshotRegion();
                                    else if (modelData.id === "rec") backend.toggleRecording();
                                    else backend.pickColor();
                                }
                            }
                        }
                    }
                }
            }

            // ---------- 7. V4 System Telemetry Tile (CPU / RAM / Temp) ----------
            Rectangle {
                anchors.fill: parent
                visible: td.id === "sysStats"
                radius: Theme.cardRadius
                color: Theme.card
                border.color: Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: 12

                    Repeater {
                        model: td.colSpan >= 4 ? ["cpu", "ram", "temp"] : ["cpu", "ram"]
                        delegate: ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 4

                            readonly property string metricIcon: modelData === "cpu" ? "memory" : (modelData === "ram" ? "storage" : "thermostat")
                            readonly property string metricLabel: modelData === "cpu" ? "CPU" : (modelData === "ram" ? "RAM" : "Temp")
                            readonly property int metricPct: {
                                if (!backend) return 0;
                                if (modelData === "cpu") return backend.cpuPercent;
                                if (modelData === "ram") return backend.ramPercent;
                                return Math.min(100, backend.cpuTempC);
                            }
                            readonly property string metricText: {
                                if (!backend) return "0%";
                                if (modelData === "cpu") return backend.cpuPercent + "%";
                                if (modelData === "ram") return backend.ramTotalGb > 0 ? backend.ramUsedGb.toFixed(1) + "G" : (backend.ramPercent + "%");
                                return backend.cpuTempC + "°C";
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Text {
                                    text: metricIcon
                                    font.family: Theme.iconFont
                                    font.pixelSize: 14
                                    color: Theme.accent
                                }
                                Text {
                                    text: metricLabel
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.textDim
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: metricText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.text
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 6
                                radius: 3
                                color: Theme.track
                                Rectangle {
                                    width: Math.max(4, parent.width * Math.max(0, Math.min(1, metricPct / 100.0)))
                                    height: parent.height
                                    radius: 3
                                    color: metricPct >= 85 ? Theme.danger : Theme.accent
                                    Behavior on width { NumberAnimation { duration: 250 } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
