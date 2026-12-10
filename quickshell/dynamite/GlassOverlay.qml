// Dynamite — Refractive Liquid Glass Surface Overlay (Single-Pass, Zero-FBO, 144 Hz)
// Layers top dome specular sheen, subtle accent dispersion, bottom caustic bounce,
// and a sculpted 1 px luminous rim bevel over Hyprland's live Kawase backdrop blur.

import QtQuick

Item {
    id: root
    property real radius: parent ? parent.radius : 0
    property real topLeftRadius: parent && parent.topLeftRadius !== undefined ? parent.topLeftRadius : radius
    property real topRightRadius: parent && parent.topRightRadius !== undefined ? parent.topRightRadius : radius
    property bool strong: false

    anchors.fill: parent
    visible: Theme.liquidGlass
    z: 90

    // 1. Top dome specular sheen + bottom caustic bounce light
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        gradient: Gradient {
            GradientStop { position: 0.00; color: root.strong ? "#38ffffff" : "#2effffff" }
            GradientStop { position: 0.18; color: root.strong ? "#14ffffff" : "#0effffff" }
            GradientStop { position: 0.48; color: "#00ffffff" }
            GradientStop { position: 0.84; color: "#00ffffff" }
            GradientStop { position: 1.00; color: root.strong ? "#18ffffff" : "#12ffffff" }
        }
    }

    // 2. Subtle chromatic / theme-accent refractive dispersion tint
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10) }
            GradientStop { position: 0.5; color: "#00000000" }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.06) }
        }
    }

    // 3. Sculpted inner dark depth ring (makes outer specular rim pop like curved glass)
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        topLeftRadius: Math.max(0, root.topLeftRadius - 1)
        topRightRadius: Math.max(0, root.topRightRadius - 1)
        color: "transparent"
        border.color: "#22000000"
        border.width: 1
    }

    // 4. Outer luminous 1 px specular glass rim
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        color: "transparent"
        border.color: root.strong ? "#66ffffff" : "#4dffffff"
        border.width: 1
    }
}
