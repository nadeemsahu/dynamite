// Dynamite V4 — Standalone Media Player Popup (with Multi-Player Switcher)
// Morphs from left album-art circle; blurred art + dark scrim + seek + player cycler.

import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root
    property var backend: null

    readonly property bool hasArt: backend && backend.trackArtUrl !== ""
    readonly property real progress: {
        if (!backend || backend.trackLength <= 0) return 0;
        return Math.max(0, Math.min(1, backend.trackPosition / backend.trackLength));
    }

    implicitWidth: Theme.mediaPopupWidth
    implicitHeight: 178

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 10
        radius: Math.max(14, Theme.panelRadius - 10)
        color: Theme.card
        border.color: Theme.cardBorder
        border.width: 1

        Image {
            id: bgArtSource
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
            source: bgArtSource
            visible: root.visible && root.hasArt && bgArtSource.status === Image.Ready
            blurEnabled: true
            blur: 0.85
            blurMax: 32
            autoPaddingEnabled: false
            saturation: 0.12
            brightness: -0.14
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b, 0.62) }
                GradientStop { position: 0.5; color: Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b, 0.48) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.panel.r, Theme.panel.g, Theme.panel.b, 0.68) }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 16

            ClippingRectangle {
                Layout.preferredWidth: 118
                Layout.preferredHeight: 118
                Layout.alignment: Qt.AlignVCenter
                radius: 14
                color: Theme.track
                border.color: "#22ffffff"
                border.width: 1

                Image {
                    anchors.fill: parent
                    source: root.hasArt ? backend.trackArtUrl : ""
                    sourceSize: Qt.size(256, 256)
                    fillMode: Image.PreserveAspectCrop
                    visible: root.hasArt
                    asynchronous: true
                    cache: true
                }

                Text {
                    anchors.centerIn: parent
                    text: "music_note"
                    font.family: Theme.iconFont
                    font.pixelSize: 40
                    color: Theme.textFaint
                    visible: !root.hasArt || bgArtSource.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: backend && backend.trackTitle ? backend.trackTitle : "Nothing playing"
                        font.family: Theme.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        color: Theme.text
                        elide: Text.ElideRight
                    }

                    // V4 Multi-player switcher chip (shown when 2+ MPRIS players exist)
                    Rectangle {
                        visible: backend && backend.playerList.length > 1
                        width: swRow.implicitWidth + 12
                        height: 22
                        radius: 11
                        color: swMa.containsMouse ? "#38ffffff" : "#20ffffff"

                        Row {
                            id: swRow
                            anchors.centerIn: parent
                            spacing: 3
                            Text {
                                text: backend ? ((backend.playerList.indexOf(backend.activePlayer) + 1) + "/" + backend.playerList.length) : ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "swap_horiz"
                                font.family: Theme.iconFont
                                font.pixelSize: 12
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: swMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.cyclePlayer()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: backend && backend.trackArtist
                        ? backend.trackArtist
                        : (backend && backend.trackTitle ? "" : "Open a media player")
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.textDim
                    elide: Text.ElideRight
                    visible: text !== ""
                }

                Text {
                    Layout.fillWidth: true
                    text: backend ? backend.trackAlbum : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.textFaint
                    elide: Text.ElideRight
                    visible: text !== ""
                }

                Text {
                    Layout.fillWidth: true
                    text: backend ? backend.playerIdentity : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.textFaint
                    elide: Text.ElideRight
                    visible: text !== ""
                }

                Item { Layout.fillHeight: true }

                Item {
                    id: seekBar
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    property bool dragging: false
                    property real dragRatio: 0
                    readonly property real shown: dragging ? dragRatio : root.progress

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: 2
                        color: "#38ffffff"

                        Rectangle {
                            width: Math.max(4, parent.width * seekBar.shown)
                            height: parent.height
                            radius: 2
                            color: Theme.accent
                            Behavior on width { enabled: !seekBar.dragging; NumberAnimation { duration: 180 } }
                        }
                    }

                    Rectangle {
                        width: seekBar.dragging || seekMa.containsMouse ? 10 : 8
                        height: width
                        radius: width / 2
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * seekBar.shown - width / 2))
                    }

                    MouseArea {
                        id: seekMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: backend && backend.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                        enabled: backend && backend.canSeek && backend.trackLength > 0
                        onPressed: function(mouse) {
                            seekBar.dragging = true;
                            seekBar.dragRatio = Math.max(0, Math.min(1, mouse.x / width));
                        }
                        onPositionChanged: function(mouse) {
                            if (pressed) seekBar.dragRatio = Math.max(0, Math.min(1, mouse.x / width));
                        }
                        onReleased: {
                            if (backend && backend.trackLength > 0) backend.mediaSeek(seekBar.dragRatio * backend.trackLength);
                            seekBar.dragging = false;
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: backend ? backend.formatTime(seekBar.dragging ? seekBar.dragRatio * backend.trackLength : backend.trackPosition) : "0:00"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.textDim
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: backend ? backend.formatTime(backend.trackLength) : "0:00"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.textDim
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    spacing: 18

                    Rectangle {
                        width: 30; height: 30; radius: 15
                        color: prevBtnMa.containsMouse ? "#22ffffff" : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "skip_previous"
                            font.family: Theme.iconFont
                            font.pixelSize: 22
                            color: Theme.text
                        }
                        MouseArea {
                            id: prevBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.mediaPrev()
                        }
                    }

                    Rectangle {
                        width: 38; height: 38; radius: 19
                        color: playBtnMa.containsMouse ? "#38ffffff" : "#24ffffff"
                        Text {
                            anchors.centerIn: parent
                            text: backend && backend.playing ? "pause" : "play_arrow"
                            font.family: Theme.iconFont
                            font.pixelSize: 22
                            color: Theme.text
                        }
                        MouseArea {
                            id: playBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.mediaPlayPause()
                        }
                    }

                    Rectangle {
                        width: 30; height: 30; radius: 15
                        color: nextBtnMa.containsMouse ? "#22ffffff" : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "skip_next"
                            font.family: Theme.iconFont
                            font.pixelSize: 22
                            color: Theme.text
                        }
                        MouseArea {
                            id: nextBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.mediaNext()
                        }
                    }
                }
            }
        }
    }
}
