// Dynamite V3 — Pill Switch matching the showcase video's Control Center & Settings toggles

import QtQuick

Item {
    id: root
    property bool checked: false
    signal toggled(bool on)

    implicitWidth: 46
    implicitHeight: 26

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.toggleOff
        border.color: root.checked ? "transparent" : Theme.cardBorder
        border.width: 1

        Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

        Rectangle {
            id: knob
            width: 20
            height: 20
            radius: 10
            color: root.checked ? Theme.accentText : Theme.textDim
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3

            Behavior on x {
                NumberAnimation {
                    duration: Theme.animDuration(220)
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.2
                }
            }
            Behavior on color { ColorAnimation { duration: Theme.animDuration(160) } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
