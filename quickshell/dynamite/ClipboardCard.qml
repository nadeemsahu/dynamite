// Dynamite V4 — Searchable Clipboard History Popup (cliphist + wl-copy)
// Morphs from the center clock pill; click any entry to copy back to Wayland clipboard.

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var backend: null

    readonly property var filteredItems: {
        var list = backend ? backend.clipboardItems : [];
        var q = clipSearch.text.trim().toLowerCase();
        if (!q) return list;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].preview.toLowerCase().indexOf(q) !== -1) out.push(list[i]);
        }
        return out;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        // Search + Clear header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: 18
                color: Theme.card
                border.color: clipSearch.activeFocus ? Theme.accent : Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8

                    Text {
                        text: "content_paste"
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                        color: Theme.accent
                    }

                    TextInput {
                        id: clipSearch
                        Layout.fillWidth: true
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        focus: root.visible
                        onAccepted: {
                            if (root.filteredItems.length > 0 && backend) {
                                backend.copyClipboardItem(root.filteredItems[0].id);
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search clipboard history..."
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.textFaint
                            visible: clipSearch.text === ""
                        }
                    }

                    Text {
                        text: String(root.filteredItems.length)
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.textFaint
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 58
                Layout.preferredHeight: 34
                radius: 17
                color: wipeMa.containsMouse ? Theme.cardHover : Theme.card
                border.color: Theme.cardBorder
                visible: backend && backend.clipboardItems.length > 0

                Text {
                    anchors.centerIn: parent
                    text: "Clear"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.textDim
                }

                MouseArea {
                    id: wipeMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (backend) backend.clearClipboard()
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredItems.length === 0

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "content_paste_off"
                    font.family: Theme.iconFont
                    font.pixelSize: 28
                    color: Theme.textFaint
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: clipSearch.text.trim() !== "" ? "No matching entries" : "Clipboard history is empty"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: Theme.textDim
                }
            }
        }

        // Scrollable clipboard items
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredItems.length > 0
            clip: true
            spacing: 6
            model: root.filteredItems

            delegate: Rectangle {
                width: ListView.view.width
                height: 44
                radius: 14
                color: rowMa.containsMouse ? Theme.cardHover : Theme.card
                border.color: rowMa.containsMouse ? Theme.panelBorder : Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: modelData.preview
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.text
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Rectangle {
                        width: 24; height: 24; radius: 12
                        color: delMa.containsMouse ? "#33ea6962" : "transparent"
                        visible: rowMa.containsMouse || delMa.containsMouse
                        z: 2

                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                            color: delMa.containsMouse ? Theme.danger : Theme.textFaint
                        }

                        MouseArea {
                            id: delMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.deleteClipboardItem(modelData.id)
                        }
                    }
                }

                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    anchors.rightMargin: 32
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (backend) backend.copyClipboardItem(modelData.id)
                }
            }
        }
    }
}
