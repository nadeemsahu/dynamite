// Dynamite V3 — Accent-Tinted Blurred Now Playing Tile for Control Center
// Adapts automatically to 1x1, 2x1/4x1/7x1, and 2x2/3x2/4x2/7x2 grid spans.
// Applies Theme.accent tint over blurred album art so any track matches the active theme.

import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

ClippingRectangle {
    id: root
    property var backend: null
    property int colSpan: 4
    property int rowSpan: 2
    property bool interactive: true

    readonly property bool hasArt: backend && backend.trackArtUrl !== ""
    readonly property real progress: {
        if (!backend || backend.trackLength <= 0) return 0;
        return Math.max(0, Math.min(1, backend.trackPosition / backend.trackLength));
    }

    radius: colSpan === 1 && rowSpan === 1 ? width / 2 : Theme.cardRadius
    color: Theme.card
    border.color: Theme.cardBorder
    border.width: 1

    // Blurred album art background (downscaled sourceSize for fast 144Hz GPU blur)
    Image {
        id: ccArtSrc
        anchors.fill: parent
        source: root.hasArt ? backend.trackArtUrl : ""
        sourceSize: Qt.size(160, 160)
        fillMode: Image.PreserveAspectCrop
        visible: false
        asynchronous: true
        cache: true
    }

    MultiEffect {
        anchors.fill: parent
        source: ccArtSrc
        visible: root.visible && root.hasArt && ccArtSrc.status === Image.Ready
        blurEnabled: true
        blur: 0.74
        blurMax: 28
        autoPaddingEnabled: false
        saturation: -0.15
        brightness: -0.12
    }

    // Signature Dynamite V3 theme-accent tint overlay so album art harmonizes with any theme
    Rectangle {
        anchors.fill: parent
        color: Theme.accent
        opacity: root.hasArt ? Theme.albumTintStrength * 0.45 : 0.08
        Behavior on color { ColorAnimation { duration: Theme.animDuration(240) } }
    }

    // Subtle dark gradient for crisp text contrast
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b, 0.58) }
            GradientStop { position: 1.0; color: Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b, 0.74) }
        }
    }

    // ---------- 1x1 Compact Circle Mode ----------
    Item {
        anchors.fill: parent
        visible: root.colSpan === 1 && root.rowSpan === 1

        Text {
            anchors.centerIn: parent
            text: backend && backend.playing ? "pause" : "music_note"
            font.family: Theme.iconFont
            font.pixelSize: 22
            color: backend && backend.playing ? Theme.accent : Theme.text
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: if (backend) backend.mediaPlayPause()
        }
    }

    // ---------- Single-Row Compact Bar Mode (rowSpan === 1, colSpan >= 2) ----------
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10
        visible: root.rowSpan === 1 && root.colSpan >= 2

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: backend && backend.trackTitle ? backend.trackTitle : "Not Playing"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: backend && backend.trackArtist ? backend.trackArtist : "No media"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.textDim
                elide: Text.ElideRight
            }
        }

        Rectangle {
            width: 32; height: 32; radius: 16
            color: Theme.accent
            Text {
                anchors.centerIn: parent
                text: backend && backend.playing ? "pause" : "play_arrow"
                font.family: Theme.iconFont
                font.pixelSize: 18
                color: Theme.accentText
            }
            MouseArea {
                anchors.fill: parent
                enabled: root.interactive
                cursorShape: Qt.PointingHandCursor
                onClicked: if (backend) backend.mediaPlayPause()
            }
        }
    }

    // ---------- Full Bento Card Mode (rowSpan >= 2, colSpan >= 2) ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: 12
        anchors.bottomMargin: 10
        spacing: 4
        visible: root.rowSpan >= 2 && root.colSpan >= 2

        Text {
            Layout.fillWidth: true
            text: backend && backend.trackTitle ? backend.trackTitle : "Nothing Playing"
            font.family: Theme.fontFamily
            font.pixelSize: root.colSpan <= 2 ? 12 : 14
            font.weight: Font.DemiBold
            color: Theme.text
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: backend && backend.trackArtist
                ? backend.trackArtist
                : (backend && backend.trackTitle ? backend.playerIdentity : "Play music to control")
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.textDim
            elide: Text.ElideRight
            visible: text !== ""
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: root.colSpan <= 2 ? 6 : 16

            Rectangle {
                width: 28; height: 28; radius: 14
                color: prevMa.containsMouse ? "#26ffffff" : "transparent"
                visible: root.colSpan >= 3
                Text {
                    anchors.centerIn: parent
                    text: "skip_previous"
                    font.family: Theme.iconFont
                    font.pixelSize: 19
                    color: Theme.text
                }
                MouseArea {
                    id: prevMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (backend) backend.mediaPrev()
                }
            }

            Rectangle {
                width: 38; height: 38; radius: 19
                color: playMa.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                Text {
                    anchors.centerIn: parent
                    text: backend && backend.playing ? "pause" : "play_arrow"
                    font.family: Theme.iconFont
                    font.pixelSize: 21
                    color: Theme.accentText
                }
                MouseArea {
                    id: playMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (backend) backend.mediaPlayPause()
                }
            }

            Rectangle {
                width: 28; height: 28; radius: 14
                color: nextMa.containsMouse ? "#26ffffff" : "transparent"
                visible: root.colSpan >= 3
                Text {
                    anchors.centerIn: parent
                    text: "skip_next"
                    font.family: Theme.iconFont
                    font.pixelSize: 19
                    color: Theme.text
                }
                MouseArea {
                    id: nextMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (backend) backend.mediaNext()
                }
            }
        }

        // Thin bottom progress bar
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 10
            Layout.topMargin: 4
            visible: root.colSpan >= 3

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 3
                radius: 1.5
                color: "#2cffffff"

                Rectangle {
                    width: Math.max(3, parent.width * root.progress)
                    height: parent.height
                    radius: 1.5
                    color: Theme.accent
                }
            }

            Rectangle {
                width: 7; height: 7; radius: 3.5
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.interactive && backend && backend.canSeek && backend.trackLength > 0
                cursorShape: Qt.PointingHandCursor
                onClicked: function(mouse) {
                    if (backend && backend.trackLength > 0) {
                        backend.mediaSeek(Math.max(0, Math.min(1, mouse.x / width)) * backend.trackLength);
                    }
                }
            }
        }
    }
}
