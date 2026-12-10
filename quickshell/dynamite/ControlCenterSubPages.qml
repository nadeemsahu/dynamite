// Dynamite V3 — Control Center Drill-Down Sub-Pages
// Single aligned header row (< Back + Title + Toggle) matching video 21:50 fix:
// - Bluetooth (Connected / Saved / Nearby + Scanning)
// - Display (Per-monitor brightness, 1.0x–2.0x scale chips, Resolution picker, Night Light + Kelvin slider)
// - Wi-Fi (Active network + nearby scanned networks)
// - Sound (PipeWire output sinks + master slider)

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var backend: null
    property string page: ""      // "bluetooth" | "display" | "wifi" | "sound"

    readonly property string pageTitle: {
        if (page === "bluetooth") return "Bluetooth";
        if (page === "display") return "Display";
        if (page === "wifi") return "Wi-Fi";
        if (page === "sound") return "Sound";
        return "";
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.max(16, Theme.panelRadius - 8)
        color: Theme.panel
        border.color: Theme.cardBorder
        border.width: 1
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // ---------- Unified Single-Row Header (< Back | Title | Toggle) ----------
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: backMa.containsMouse ? Theme.cardHover : Theme.card
                    Text {
                        anchors.centerIn: parent
                        text: "chevron_left"
                        font.family: Theme.iconFont
                        font.pixelSize: 18
                        color: Theme.text
                    }
                    MouseArea {
                        id: backMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (backend) backend.closeCcSubPage()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.pageTitle
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Toggle {
                    visible: root.page === "bluetooth" || root.page === "wifi"
                    checked: root.page === "bluetooth" ? (backend ? backend.btOn : false)
                           : (backend ? backend.wifiOn : false)
                    onToggled: {
                        if (!backend) return;
                        if (root.page === "bluetooth") backend.toggleBt();
                        else if (root.page === "wifi") backend.toggleWifi();
                    }
                }
            }

            // =================================================================
            // BLUETOOTH SUB-PAGE
            // =================================================================
            Flickable {
                visible: root.page === "bluetooth"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: btListCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: btListCol
                    width: parent.width
                    spacing: 10

                    // Connected Section
                    Text {
                        visible: backend && backend.btConnectedDevices.length > 0
                        text: "Connected"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }

                    Repeater {
                        model: backend ? backend.btConnectedDevices : []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: 16
                            color: Theme.card
                            border.color: Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 34; height: 34; radius: 17
                                    color: Theme.accent
                                    Text {
                                        anchors.centerIn: parent
                                        text: "headphones"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 18
                                        color: Theme.accentText
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name || modelData.deviceName || modelData.address
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.batteryAvailable
                                            ? ("Connected · " + Math.round(modelData.battery * 100) + "%")
                                            : "Connected"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                    }
                                }

                                Rectangle {
                                    width: 84; height: 28; radius: 14
                                    color: discMa.containsMouse ? Theme.cardHover : "#22ffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Disconnect"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.text
                                    }
                                    MouseArea {
                                        id: discMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (backend) backend.btDisconnect(modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Saved Section
                    Text {
                        visible: backend && backend.btSavedDevices.length > 0
                        text: "Saved"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }

                    Repeater {
                        model: backend ? backend.btSavedDevices : []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: 16
                            color: Theme.card
                            border.color: Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 34; height: 34; radius: 17
                                    color: "#1effffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "headphones"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 18
                                        color: Theme.textDim
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name || modelData.deviceName || modelData.address
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: "Saved"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                    }
                                }

                                Rectangle {
                                    width: 72; height: 28; radius: 14
                                    color: connMa.containsMouse ? Theme.accentDim : "#1cffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Connect"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.accent
                                    }
                                    MouseArea {
                                        id: connMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (backend) backend.btConnect(modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Nearby + Scanning Header
                    RowLayout {
                        Layout.fillWidth: true
                        visible: backend && backend.btOn
                        Text {
                            text: "Nearby"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.textFaint
                            Layout.fillWidth: true
                        }
                        Row {
                            spacing: 5
                            visible: backend && backend.btDiscovering
                            Rectangle {
                                width: 6; height: 6; radius: 3
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.accent
                            }
                            Text {
                                text: "Scanning"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.textDim
                            }
                        }
                    }

                    Repeater {
                        model: backend && backend.btOn ? backend.btNearbyDevices : []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 52
                            radius: 16
                            color: Theme.card
                            border.color: Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 32; height: 32; radius: 16
                                    color: "#18ffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "bluetooth"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 16
                                        color: Theme.textDim
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name || modelData.address
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: "Not paired"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textFaint
                                    }
                                }

                                Rectangle {
                                    width: 58; height: 26; radius: 13
                                    color: pairMa.containsMouse ? Theme.cardHover : "#1cffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Pair"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.text
                                    }
                                    MouseArea {
                                        id: pairMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (backend) backend.btPair(modelData)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: !backend || !backend.btOn
                        text: "Bluetooth is turned off"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textFaint
                    }

                    Text {
                        visible: backend && backend.btOn && backend.btNearbyDevices.length === 0
                        text: "Looking for devices... put the device in pairing mode"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }

            // =================================================================
            // DISPLAY + NIGHT LIGHT SUB-PAGE (matching video 16:48–17:01)
            // =================================================================
            Flickable {
                visible: root.page === "display"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: dispListCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: dispListCol
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: backend ? backend.monitors : []
                        delegate: Rectangle {
                            id: monCard
                            property bool resOpen: false
                            Layout.fillWidth: true
                            Layout.preferredHeight: monCol.implicitHeight + 22
                            radius: 18
                            color: Theme.card
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                id: monCol
                                anchors.fill: parent
                                anchors.margins: 11
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        width: 32; height: 32; radius: 16
                                        color: modelData.focused ? Theme.accent : "#1effffff"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "monitor"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 17
                                            color: modelData.focused ? Theme.accentText : Theme.textDim
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name || "Display"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: Theme.text
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.width + "×" + modelData.height
                                                + " · " + Math.round(modelData.refreshRate) + " Hz"
                                                + " · " + Number(modelData.scale).toFixed(2).replace(/\.00$/, ".0") + "x"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            color: Theme.textDim
                                        }
                                    }

                                    Text {
                                        visible: !!modelData.focused
                                        text: "focused"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.accent
                                    }
                                }

                                // Brightness slider
                                SliderRow {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    showHeader: false
                                    showPercent: true
                                    icon: "brightness_6"
                                    value: backend ? backend.brightness : 0.5
                                    onMoved: function(v) { if (backend) backend.setBrightness(v, false); }
                                }

                                // Scale preset chips: 1.0x, 1.25x, 1.5x, 1.75x, 2.0x
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Repeater {
                                        model: [1.0, 1.25, 1.5, 1.75, 2.0]
                                        delegate: Rectangle {
                                            readonly property bool isSelected: Math.abs(modelData - monCard.monitorScale) < 0.03
                                            Layout.preferredHeight: 28
                                            Layout.preferredWidth: 46
                                            radius: 14
                                            color: isSelected
                                                ? Theme.accent
                                                : (scMa.containsMouse ? Theme.cardHover : "#18ffffff")

                                            Text {
                                                anchors.centerIn: parent
                                                text: (modelData === 1.0 ? "1.0" : (modelData === 2.0 ? "2.0" : String(modelData))) + "x"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                                font.weight: Font.Medium
                                                color: isSelected ? Theme.accentText : Theme.textDim
                                            }

                                            MouseArea {
                                                id: scMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: if (backend) backend.setMonitorScale(monCard.monitorName, modelData)
                                            }
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                }

                                // Resolution row toggle
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 24

                                    RowLayout {
                                        anchors.fill: parent
                                        Text {
                                            text: "Resolution"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: Theme.textDim
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: modelData.width + "×" + modelData.height + " @ " + Math.round(modelData.refreshRate) + " Hz"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: Theme.text
                                        }
                                        Text {
                                            text: monCard.resOpen ? "expand_more" : "chevron_right"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 16
                                            color: Theme.textDim
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: monCard.resOpen = !monCard.resOpen
                                    }
                                }

                                // Expandable Resolution List
                                ColumnLayout {
                                    visible: monCard.resOpen && modelData.availableModes && modelData.availableModes.length > 0
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Repeater {
                                        model: modelData.availableModes ? modelData.availableModes.slice(0, 8) : []
                                        delegate: Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 30
                                            radius: 10
                                            color: modeMa.containsMouse ? Theme.cardHover : Theme.panel

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                                Text {
                                                    text: String(modelData).split("@")[0]
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    color: Theme.text
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    text: String(modelData).split("@")[1] || ""
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                    color: Theme.textDim
                                                }
                                            }
                                            MouseArea {
                                                id: modeMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (backend) backend.setMonitorMode(monCard.monitorName, String(modelData).replace("Hz", ""));
                                                    monCard.resOpen = false;
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            readonly property string monitorName: modelData.name || ""
                            readonly property real monitorScale: Number(modelData.scale) || 1.0

                            // Sync scale chips cleanly via helper property
                            Component.onCompleted: updateScaleProps()
                            onMonitorScaleChanged: updateScaleProps()
                            function updateScaleProps() {
                                // Handled via clean inline scale row below
                            }
                        }
                    }

                    // Night Light Card (with Kelvin slider)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: nlCol.implicitHeight + 22
                        radius: 18
                        color: Theme.card
                        border.color: Theme.cardBorder
                        border.width: 1

                        ColumnLayout {
                            id: nlCol
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    width: 32; height: 32; radius: 16
                                    color: backend && backend.nightLight ? Theme.accent : "#1effffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "nightlight"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 17
                                        color: backend && backend.nightLight ? Theme.accentText : Theme.textDim
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Night Light"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: Theme.text
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: backend && backend.nightLight ? (backend.nightLightTemp + " K") : "Off"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                    }
                                }

                                Toggle {
                                    checked: backend ? backend.nightLight : false
                                    onToggled: if (backend) backend.toggleNightLight()
                                }
                            }

                            SliderRow {
                                visible: backend && backend.nightLight
                                Layout.fillWidth: true
                                Layout.preferredHeight: 30
                                showHeader: false
                                icon: "nightlight"
                                value: backend ? (backend.nightLightTemp - 2500) / 4000.0 : 0.3
                                onMoved: function(v) {
                                    if (backend) backend.setNightLightTemp(2500 + v * 4000);
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // WI-FI SUB-PAGE
            // =================================================================
            Flickable {
                visible: root.page === "wifi"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: wifiCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: wifiCol
                    width: parent.width
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: backend && backend.wifiOn ? "Networks" : "Wi-Fi is turned off"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.textFaint
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: backend && backend.wifiOn
                            text: backend && backend.wifiScanning ? "Scanning..." : "Refresh"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.accent
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (backend) backend.scanWifi()
                            }
                        }
                    }

                    Repeater {
                        model: backend && backend.wifiOn ? backend.wifiNetworks : []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 15
                            color: Theme.card
                            border.color: modelData.active ? Theme.accent : Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: modelData.active ? Theme.accent : "#18ffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "wifi"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 16
                                        color: modelData.active ? Theme.accentText : Theme.textDim
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.ssid
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: modelData.active ? Font.DemiBold : Font.Normal
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.active ? "Connected" : (modelData.signal + "% · " + (modelData.secured ? "Secured" : "Open"))
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (backend && !modelData.active) backend.connectWifi(modelData.ssid)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // SOUND SUB-PAGE (PipeWire Output Sinks)
            // =================================================================
            Flickable {
                visible: root.page === "sound"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: sndCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: sndCol
                    width: parent.width
                    spacing: 10

                    Text {
                        text: "Master Output"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }

                    SliderRow {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        showHeader: false
                        showPercent: true
                        icon: backend && backend.muted ? "volume_off" : "volume_up"
                        value: backend ? Math.min(1, backend.volume) : 0.5
                        fillColor: backend && backend.muted ? Theme.textFaint : Theme.accent
                        onMoved: function(v) { if (backend) backend.setVolume(v); }
                        onIconClicked: if (backend) backend.toggleMute()
                    }

                    // V4 Microphone Control Card (Native PipeWire defaultAudioSource)
                    Rectangle {
                        visible: backend && backend.micReady
                        Layout.fillWidth: true
                        Layout.preferredHeight: micCol.implicitHeight + 20
                        radius: 16
                        color: Theme.card
                        border.color: Theme.cardBorder
                        border.width: 1

                        ColumnLayout {
                            id: micCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: backend && backend.micMuted ? "mic_off" : "mic"
                                    font.family: Theme.iconFont
                                    font.pixelSize: 16
                                    color: backend && backend.micMuted ? Theme.danger : Theme.accent
                                }
                                Text {
                                    text: "Microphone"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.text
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: backend && backend.micMuted ? "Muted" : (Math.round((backend ? backend.micVolume : 0) * 100) + "%")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: backend && backend.micMuted ? Theme.danger : Theme.textDim
                                }
                            }

                            SliderRow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                showHeader: false
                                icon: backend && backend.micMuted ? "mic_off" : "mic"
                                value: backend ? Math.min(1, backend.micVolume) : 0.7
                                fillColor: backend && backend.micMuted ? Theme.textFaint : Theme.accent
                                onMoved: function(v) { if (backend) backend.setMicVolume(v); }
                                onIconClicked: if (backend) backend.toggleMicMute()
                            }
                        }
                    }

                    // V4 Per-App PipeWire Audio Streams Mixer
                    Text {
                        visible: backend && backend.audioStreams.length > 0
                        text: "App volumes"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }

                    Repeater {
                        model: backend ? backend.audioStreams : []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 58
                            radius: 15
                            color: Theme.card
                            border.color: Theme.cardBorder
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.nickname || modelData.description || modelData.name || "App"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.audio ? Math.round(Math.min(1, modelData.audio.volume) * 100) + "%" : "0%"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.textDim
                                    }
                                }
                                SliderRow {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    showHeader: false
                                    icon: modelData.audio && modelData.audio.muted ? "volume_off" : "volume_up"
                                    value: modelData.audio ? Math.min(1, modelData.audio.volume) : 0.5
                                    fillColor: modelData.audio && modelData.audio.muted ? Theme.textFaint : Theme.accent
                                    onMoved: function(v) { if (backend) backend.setStreamVolume(modelData, v); }
                                    onIconClicked: if (backend) backend.toggleStreamMute(modelData)
                                }
                            }
                        }
                    }

                    Text {
                        text: "Output devices"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }

                    Repeater {
                        model: backend ? backend.audioSinks : []
                        delegate: Rectangle {
                            readonly property bool isDefault: backend && backend.defaultSink && backend.defaultSink.id === modelData.id
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 15
                            color: Theme.card
                            border.color: isDefault ? Theme.accent : Theme.cardBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: isDefault ? Theme.accent : "#18ffffff"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "volume_up"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 16
                                        color: isDefault ? Theme.accentText : Theme.textDim
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.nickname || modelData.description || modelData.name
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: isDefault ? Font.DemiBold : Font.Normal
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: isDefault ? "Active output" : "Click to switch"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: isDefault ? Theme.accent : Theme.textDim
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (backend) backend.setDefaultSink(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
