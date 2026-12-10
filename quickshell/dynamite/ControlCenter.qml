// Dynamite V3 — Control Center Container
// Wraps the dynamic Bento Grid and smoothly slides in Drill-Down Sub-Pages
// (Bluetooth, Display + Night Light, Wi-Fi, Sound).

import QtQuick

Item {
    id: root
    property var backend: null

    readonly property bool subPageOpen: backend && backend.ccSubPage !== ""
    property bool _subPageEverOpened: false
    onSubPageOpenChanged: if (subPageOpen) _subPageEverOpened = true
    readonly property int pad: 14

    implicitWidth: tilesGrid.implicitWidth + pad * 2
    implicitHeight: Math.max(360, tilesGrid.implicitHeight + pad * 2)

    // Main Modular Bento Grid
    ControlCenterTiles {
        id: tilesGrid
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: root.pad
        backend: root.backend
        interactive: !root.subPageOpen
        opacity: root.subPageOpen ? 0.25 : 1.0
        scale: root.subPageOpen ? 0.97 : 1.0

        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(180) } }
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(200); easing.type: Easing.OutCubic } }
    }

    // Drill-Down Sub-Page Overlay (Bluetooth / Display / Wi-Fi / Sound) — load-once on first open
    Loader {
        id: subPageLoader
        anchors.fill: parent
        anchors.margins: 10
        active: root._subPageEverOpened
        visible: opacity > 0.01
        opacity: root.subPageOpen ? 1.0 : 0.0
        transform: Translate {
            x: root.subPageOpen ? 0 : 26
            Behavior on x { NumberAnimation { duration: Theme.animDuration(220); easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(180) } }

        sourceComponent: ControlCenterSubPages {
            backend: root.backend
            page: backend ? backend.ccSubPage : ""
        }
    }
}
