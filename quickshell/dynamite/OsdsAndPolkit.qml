// Dynamite V4 — Center-Pill Morphing Modules:
// 1. Live OSD capsule (Brightness / Volume / Mute)
// 2. Action Flash pill (Color Picker live swatch + #HEX / Screenshot / Copied / Timer Done)
// 3. Notification Toast banner
// 4. Searchable Clipboard History (ClipboardCard)
// 5. Polkit Authentication prompt
// 6. Live Theme Switcher carousel (6 themes)

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var backend: null
    property string activeMode: ""     // "osd" | "flash" | "toast" | "clipboard" | "polkit" | "themeSwitcher"

    // =========================================================================
    // 1. Live OSD Capsule (Brightness / Volume)
    // =========================================================================
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 14
        visible: root.activeMode === "osd"

        Text {
            text: {
                if (!backend) return "volume_up";
                if (backend.osdKind === "brightness") return "brightness_6";
                return backend.osdMuted || backend.osdValue <= 0.005 ? "volume_off" : "volume_up";
            }
            font.family: Theme.iconFont
            font.pixelSize: 20
            color: backend && backend.osdMuted ? Theme.textDim : Theme.text
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 7
            radius: 3.5
            color: "#24ffffff"

            Rectangle {
                width: Math.max(6, parent.width * (backend ? backend.osdValue : 0))
                height: parent.height
                radius: parent.radius
                color: backend && backend.osdMuted ? Theme.textFaint : Theme.accent
                Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            }
        }

        Text {
            Layout.preferredWidth: 38
            horizontalAlignment: Text.AlignRight
            text: backend ? (backend.osdMuted ? "Mute" : Math.round(backend.osdValue * 100) + "%") : "0%"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.textDim
        }
    }

    // =========================================================================
    // 2. V4 Action Flash Pill (Color Swatch / Screenshot / Copied / Timer Done)
    // =========================================================================
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 16
        spacing: 12
        visible: root.activeMode === "flash"

        // Color swatch circle OR accent icon circle
        Rectangle {
            width: 30; height: 30; radius: 15
            color: (backend && backend.flashKind === "color" && backend.flashColor !== "")
                ? backend.flashColor
                : Theme.accentDim
            border.color: (backend && backend.flashKind === "color") ? "#44ffffff" : "transparent"
            border.width: 2

            Text {
                anchors.centerIn: parent
                visible: !backend || backend.flashKind !== "color"
                text: backend ? backend.flashIcon : "check_circle"
                font.family: Theme.iconFont
                font.pixelSize: 17
                color: Theme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: backend ? backend.flashTitle : ""
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.text
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: backend ? backend.flashSubtitle : ""
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.textDim
                elide: Text.ElideRight
                visible: text !== ""
            }
        }

        Rectangle {
            visible: backend && backend.flashKind === "color"
            width: 52; height: 22; radius: 11
            color: Theme.card
            Text {
                anchors.centerIn: parent
                text: "Copied"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.accent
            }
        }
    }

    // =========================================================================
    // 3. Notification Toast Banner
    // =========================================================================
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12
        visible: root.activeMode === "toast"

        Rectangle {
            width: 36; height: 36; radius: 18
            color: Theme.accentDim
            Text {
                anchors.centerIn: parent
                text: "notifications"
                font.family: Theme.iconFont
                font.pixelSize: 19
                color: Theme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: backend && backend.toastNotification ? (backend.toastNotification.appName || "Notification") : ""
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.textFaint
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: backend && backend.toastNotification ? (backend.toastNotification.summary || "") : ""
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: backend && backend.toastNotification ? (backend.toastNotification.body || "") : ""
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textDim
                elide: Text.ElideRight
                visible: text !== ""
            }
        }

        Rectangle {
            width: 26; height: 26; radius: 13
            color: closeToastMa.containsMouse ? Theme.cardHover : "transparent"
            Text {
                anchors.centerIn: parent
                text: "close"
                font.family: Theme.iconFont
                font.pixelSize: 16
                color: Theme.textDim
            }
            MouseArea {
                id: closeToastMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (backend) backend.toastVisible = false
            }
        }
    }

    // =========================================================================
    // 4. Searchable Clipboard History (cliphist)
    // =========================================================================
    ClipboardCard {
        anchors.fill: parent
        backend: root.backend
        visible: root.activeMode === "clipboard"
    }

    // =========================================================================
    // 5. Polkit Authentication Dialog
    // =========================================================================
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12
        visible: root.activeMode === "polkit"

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                width: 34; height: 34; radius: 17
                color: Theme.accent
                Text {
                    anchors.centerIn: parent
                    text: "lock"
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                    color: Theme.accentText
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Authentication required"
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: polkitMsgCol.implicitHeight + 20
            radius: 14
            color: Theme.card
            border.color: Theme.cardBorder
            border.width: 1

            ColumnLayout {
                id: polkitMsgCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4
                Text {
                    Layout.fillWidth: true
                    text: backend && backend.polkitFlow ? backend.polkitFlow.message : "Authentication is required to perform this action."
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.text
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.fillWidth: true
                    text: backend && backend.polkitFlow ? backend.polkitFlow.actionId : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    color: Theme.textFaint
                    elide: Text.ElideRight
                    visible: text !== ""
                }
            }
        }

        Text {
            text: backend && backend.polkitFlow && backend.polkitFlow.inputPrompt
                ? backend.polkitFlow.inputPrompt.replace(/:$/, "")
                : "Password"
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.textDim
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            radius: 20
            color: Theme.card
            border.color: polkitInput.activeFocus ? Theme.accent : Theme.cardBorder
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                Text {
                    text: "lock"
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: Theme.textFaint
                }

                TextInput {
                    id: polkitInput
                    Layout.fillWidth: true
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    echoMode: backend && backend.polkitFlow && backend.polkitFlow.responseVisible
                        ? TextInput.Normal : TextInput.Password
                    focus: root.activeMode === "polkit"
                    onAccepted: {
                        if (backend) backend.submitPolkit(text);
                        text = "";
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Enter your password"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.textFaint
                        visible: polkitInput.text === ""
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: backend && backend.polkitFlow && backend.polkitFlow.failed
                ? "Authentication failed. Please try again."
                : (backend && backend.polkitFlow ? backend.polkitFlow.supplementaryMessage : "")
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.danger
            visible: text !== ""
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Item { Layout.fillWidth: true }

            Rectangle {
                width: 80; height: 34; radius: 17
                color: cancelMa.containsMouse ? Theme.cardHover : Theme.card
                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.text
                }
                MouseArea {
                    id: cancelMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        polkitInput.text = "";
                        if (backend) backend.cancelPolkit();
                    }
                }
            }

            Rectangle {
                width: 112; height: 34; radius: 17
                color: authMa.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                Text {
                    anchors.centerIn: parent
                    text: "Authenticate"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Theme.accentText
                }
                MouseArea {
                    id: authMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (backend) backend.submitPolkit(polkitInput.text);
                        polkitInput.text = "";
                    }
                }
            }
        }
    }

    // =========================================================================
    // 6. Theme Switcher Carousel (matching video frame_15_45: search + index/total + 6-dot cards + Enter to apply)
    // =========================================================================
    ColumnLayout {
        id: themeSwitcherCol
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 14
        anchors.bottomMargin: 12
        spacing: 12
        visible: root.activeMode === "themeSwitcher"

        property int selectedIdx: 0
        readonly property var filteredPresets: {
            var q = themeSearch.text.trim().toLowerCase();
            var out = [];
            for (var i = 0; i < Theme.presets.length; i++) {
                var p = Theme.presets[i];
                if (!q || p.name.toLowerCase().indexOf(q) !== -1 || p.label.toLowerCase().indexOf(q) !== -1) {
                    out.push(p);
                }
            }
            return out;
        }

        onVisibleChanged: {
            if (visible) {
                themeSearch.text = "";
                for (var i = 0; i < Theme.presets.length; i++) {
                    if (Theme.presets[i].id === Theme.themeId) { selectedIdx = i; break; }
                }
            }
        }

        function applySelected() {
            var list = filteredPresets;
            if (list.length === 0) return;
            var idx = Math.max(0, Math.min(list.length - 1, selectedIdx));
            Theme.applyTheme(list[idx].id);
            if (backend) {
                backend.saveSettings();
                backend.closePopup();
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "search"
                font.family: Theme.iconFont
                font.pixelSize: 16
                color: Theme.textDim
            }

            TextInput {
                id: themeSearch
                Layout.fillWidth: true
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 13
                focus: root.activeMode === "themeSwitcher"
                onTextChanged: themeSwitcherCol.selectedIdx = 0
                Keys.onLeftPressed: {
                    if (themeSwitcherCol.filteredPresets.length > 0) {
                        themeSwitcherCol.selectedIdx = (themeSwitcherCol.selectedIdx - 1 + themeSwitcherCol.filteredPresets.length) % themeSwitcherCol.filteredPresets.length;
                    }
                }
                Keys.onRightPressed: {
                    if (themeSwitcherCol.filteredPresets.length > 0) {
                        themeSwitcherCol.selectedIdx = (themeSwitcherCol.selectedIdx + 1) % themeSwitcherCol.filteredPresets.length;
                    }
                }
                onAccepted: themeSwitcherCol.applySelected()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search themes..."
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.textFaint
                    visible: themeSearch.text === ""
                }
            }

            Text {
                text: themeSwitcherCol.filteredPresets.length > 0
                    ? ((Math.min(themeSwitcherCol.selectedIdx, themeSwitcherCol.filteredPresets.length - 1) + 1) + "/" + themeSwitcherCol.filteredPresets.length)
                    : "0/0"
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textFaint
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Repeater {
                model: themeSwitcherCol.filteredPresets
                delegate: Rectangle {
                    readonly property bool isSelected: index === themeSwitcherCol.selectedIdx
                    readonly property bool isCurrent: Theme.themeId === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 88
                    radius: 14
                    color: isSelected ? modelData.cardHover : modelData.card
                    border.color: isSelected ? Theme.accent : (cardMa.containsMouse ? Theme.panelBorder : "#12ffffff")
                    border.width: isSelected ? 2 : 1

                    ColumnLayout {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 5
                        anchors.rightMargin: 5
                        spacing: 12

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 3
                            Repeater {
                                model: modelData.swatches
                                delegate: Rectangle {
                                    width: 9; height: 9; radius: 4.5
                                    color: modelData
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: isSelected || isCurrent ? Font.DemiBold : Font.Normal
                            color: isSelected || isCurrent ? Theme.text : Theme.textDim
                        }
                    }

                    MouseArea {
                        id: cardMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: themeSwitcherCol.selectedIdx = index
                        onClicked: {
                            themeSwitcherCol.selectedIdx = index;
                            themeSwitcherCol.applySelected();
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Text {
                text: "Enter to apply"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.textFaint
            }
        }
    }
}
