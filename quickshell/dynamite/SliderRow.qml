// Dynamite V3 — Thick Pill Slider with Embedded Left Icon
// Supports horizontal bar mode (with optional header + '>' chevron) and
// vertical iOS-style pill mode for resized Control Center tiles (1x2, 1x3).

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string icon: "brightness_6"
    property string label: ""
    property real value: 0.5            // 0..1
    property bool showHeader: true
    property bool showChevron: false
    property bool showPercent: false
    property bool vertical: false
    property bool interactive: true
    property color fillColor: Theme.accent
    property string customReadout: ""

    property bool dragging: false
    property real dragValue: 0
    readonly property real shown: Math.max(0, Math.min(1, dragging ? dragValue : value))

    signal moved(real v)
    signal iconClicked()
    signal expandClicked()

    implicitHeight: vertical ? 136 : (showHeader ? 62 : 34)
    implicitWidth: vertical ? 54 : 220

    // ---------- Horizontal Mode ----------
    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        visible: !root.vertical

        RowLayout {
            Layout.fillWidth: true
            visible: root.showHeader && root.label !== ""
            spacing: 6

            Text {
                text: root.label
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Theme.text
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.showPercent || root.customReadout !== ""
                text: root.customReadout !== "" ? root.customReadout : (Math.round(root.shown * 100) + "%")
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textDim
            }

            Rectangle {
                visible: root.showChevron
                width: 22
                height: 22
                radius: 11
                color: chevMa.containsMouse ? Theme.cardHover : "#14ffffff"
                Text {
                    anchors.centerIn: parent
                    text: "chevron_right"
                    font.family: Theme.iconFont
                    font.pixelSize: 15
                    color: Theme.textDim
                }
                MouseArea {
                    id: chevMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expandClicked()
                }
            }
        }

        // Thick pill track
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Item {
                id: hTrackWrap
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(28, Math.max(18, root.height - (root.showHeader && root.label !== "" ? 26 : 4)))
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    id: hTrack
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.track
                    clip: true

                    Rectangle {
                        id: hFill
                        height: parent.height
                        width: Math.max(height, parent.width * root.shown)
                        radius: height / 2
                        color: root.fillColor

                        Behavior on width {
                            enabled: !root.dragging
                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                        }
                    }

                    // Embedded icon inside left end of filled bar
                    Item {
                        width: hTrack.height
                        height: hTrack.height
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        z: 2

                        Text {
                            anchors.centerIn: parent
                            text: root.icon
                            font.family: Theme.iconFont
                            font.pixelSize: 16
                            color: Theme.accentText
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.interactive
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.iconClicked()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    function updateFromX(mx) {
                        var ratio = Math.max(0, Math.min(1, (mx + 24) / Math.max(1, hTrackWrap.width)));
                        root.dragValue = ratio;
                        root.moved(ratio);
                    }
                    onPressed: function(mouse) {
                        root.dragging = true;
                        updateFromX(mouse.x);
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed) updateFromX(mouse.x);
                    }
                    onReleased: root.dragging = false
                    onCanceled: root.dragging = false
                }
            }

            Text {
                visible: !root.showHeader && (root.showPercent || root.customReadout !== "")
                Layout.preferredWidth: 36
                horizontalAlignment: Text.AlignRight
                text: root.customReadout !== "" ? root.customReadout : (Math.round(root.shown * 100) + "%")
                font.family: Theme.fontFamily
                font.pixelSize: 11
                color: Theme.textDim
            }
        }
    }

    // ---------- Vertical Pill Mode (for 1x2 / 1x3 resized tiles) ----------
    Item {
        id: vTrackWrap
        anchors.fill: parent
        visible: root.vertical

        Rectangle {
            id: vTrack
            anchors.fill: parent
            radius: Math.min(width / 2, 22)
            color: Theme.track
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.max(width, parent.height * root.shown)
                radius: Math.min(width / 2, 22)
                color: root.fillColor

                Behavior on height {
                    enabled: !root.dragging
                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                text: root.icon
                font.family: Theme.iconFont
                font.pixelSize: 18
                color: Theme.accentText
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            function updateFromY(my) {
                var ratio = Math.max(0, Math.min(1, 1.0 - (my / Math.max(1, vTrackWrap.height))));
                root.dragValue = ratio;
                root.moved(ratio);
            }
            onPressed: function(mouse) {
                root.dragging = true;
                updateFromY(mouse.y);
            }
            onPositionChanged: function(mouse) {
                if (pressed) updateFromY(mouse.y);
            }
            onReleased: root.dragging = false
            onCanceled: root.dragging = false
        }
    }
}
