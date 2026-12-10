// Dynamite V3 — iPhone Duo–Inspired Right Status Circle
// Symmetrical battery arc ring growing from 12 o'clock down both left and right
// sides to meet at 6 o'clock at 100%, with Wi-Fi status icon centered inside.

import QtQuick

Item {
    id: root
    property var backend: null
    property bool hovered: false

    readonly property real batteryRatio: {
        if (!backend || !backend.hasBattery || backend.battery < 0) return 1.0;
        return Math.max(0, Math.min(1, backend.battery / 100.0));
    }
    readonly property bool isCharging: backend ? backend.charging : false
    readonly property bool wifiConnected: backend ? (backend.wifiOn && backend.ssid !== "") : false
    readonly property bool wifiEnabled: backend ? backend.wifiOn : false
    readonly property color arcColor: {
        if (isCharging) return Theme.accent;
        if (backend && backend.hasBattery && backend.battery >= 0 && backend.battery <= 15) return Theme.danger;
        return Theme.text;
    }

    onBatteryRatioChanged: if (visible) ringCanvas.requestPaint()
    onArcColorChanged: if (visible) ringCanvas.requestPaint()
    onWidthChanged: if (visible) ringCanvas.requestPaint()
    onHeightChanged: if (visible) ringCanvas.requestPaint()
    onVisibleChanged: if (visible) ringCanvas.requestPaint()

    Connections {
        target: Theme
        function onThemeIdChanged() { if (root.visible) ringCanvas.requestPaint(); }
        function onCustomAccentChanged() { if (root.visible) ringCanvas.requestPaint(); }
        function onLiquidGlassChanged() { if (root.visible) ringCanvas.requestPaint(); }
    }

    // Transparent: parent rightShell already paints Theme.shell + GlassOverlay so glass opacity never double-darkens
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 0
    }

    Canvas {
        id: ringCanvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Threaded

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            ctx.reset();
            if (w <= 4 || h <= 4) return;

            var cx = w / 2;
            var cy = h / 2;
            var stroke = Math.max(2.0, w * 0.072);
            var r = (Math.min(w, h) / 2) - stroke - 1.5;
            if (r <= 1) return;

            // Subtle background track ring
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2, false);
            ctx.strokeStyle = Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.16);
            ctx.lineWidth = stroke;
            ctx.stroke();

            // Symmetrical battery arc growing from 12 o'clock (-PI/2) down both sides
            var pct = root.batteryRatio;
            if (pct > 0.005) {
                var halfSweep = pct * Math.PI;
                var topAngle = -Math.PI / 2;
                ctx.beginPath();
                ctx.arc(cx, cy, r, topAngle - halfSweep, topAngle + halfSweep, false);
                ctx.strokeStyle = root.arcColor;
                ctx.lineWidth = stroke;
                ctx.lineCap = "round";
                ctx.stroke();
            }
        }
    }

    // Center Wi-Fi icon
    Text {
        anchors.centerIn: parent
        text: root.wifiEnabled ? (root.wifiConnected ? "wifi" : "wifi_find") : "wifi_off"
        font.family: Theme.iconFont
        font.pixelSize: Math.max(12, Math.round(root.height * 0.44))
        color: root.wifiEnabled ? Theme.text : Theme.textFaint
        Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }
    }
}
