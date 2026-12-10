// Dynamite V4 — Center Pill Date Strip (+ Hyprland Workspaces) & Full Month Calendar (+ Focus Timer)

import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var backend: null
    property string mode: "strip"      // "strip" | "calendar"
    property date currentDate: new Date()

    property int viewYear: currentDate.getFullYear()
    property int viewMonth: currentDate.getMonth()

    function resetToToday() {
        viewYear = currentDate.getFullYear();
        viewMonth = currentDate.getMonth();
    }

    function prevMonth() {
        if (viewMonth === 0) { viewMonth = 11; viewYear -= 1; }
        else viewMonth -= 1;
    }

    function nextMonth() {
        if (viewMonth === 11) { viewMonth = 0; viewYear += 1; }
        else viewMonth += 1;
    }

    readonly property var shortDayNames: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    readonly property var singleDayNames: ["S", "M", "T", "W", "T", "F", "S"]
    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    readonly property var stripDays: {
        var out = [];
        var base = new Date(currentDate.getFullYear(), currentDate.getMonth(), currentDate.getDate());
        for (var offset = -3; offset <= 3; offset++) {
            var d = new Date(base.getFullYear(), base.getMonth(), base.getDate() + offset);
            var dow = d.getDay();
            var dist = Math.abs(offset);
            var fade = dist === 0 ? 1.0 : (dist === 1 ? 0.78 : (dist === 2 ? 0.42 : 0.14));
            out.push({
                label: offset === 0 ? shortDayNames[dow] : singleDayNames[dow],
                dayNum: d.getDate(),
                isToday: offset === 0,
                isWeekend: dow === 0 || dow === 6,
                fade: fade
            });
        }
        return out;
    }

    readonly property var calendarCells: {
        var first = new Date(viewYear, viewMonth, 1);
        var startDow = first.getDay();
        var daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        var daysInPrev = new Date(viewYear, viewMonth, 0).getDate();
        var todayY = currentDate.getFullYear();
        var todayM = currentDate.getMonth();
        var todayD = currentDate.getDate();

        var cells = [];
        for (var i = 0; i < 42; i++) {
            var dayNum = 0; var inMonth = false; var isToday = false;
            if (i < startDow) dayNum = daysInPrev - startDow + 1 + i;
            else if (i < startDow + daysInMonth) {
                dayNum = i - startDow + 1;
                inMonth = true;
                isToday = (viewYear === todayY && viewMonth === todayM && dayNum === todayD);
            } else dayNum = i - (startDow + daysInMonth) + 1;
            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday });
        }
        return cells;
    }

    // ---------- Hover Date Strip (7-day fading strip matching video frame_00_11) ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        anchors.bottomMargin: 12
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 10
        visible: root.mode === "strip"

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(root.currentDate, Theme.use24Hour ? "hh:mm" : "h:mm ap")
            font.family: Theme.fontFamily
            font.pixelSize: 22
            font.weight: Font.DemiBold
            color: Theme.text
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 2

            Repeater {
                model: root.stripDays
                delegate: Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    opacity: modelData.fade

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: modelData.isToday ? 10 : 9
                            font.weight: modelData.isToday ? Font.Bold : Font.Medium
                            color: modelData.isToday
                                ? Theme.text
                                : (modelData.isWeekend ? Theme.danger : Theme.textDim)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(modelData.dayNum)
                            font.family: Theme.fontFamily
                            font.pixelSize: modelData.isToday ? 15 : 13
                            font.weight: modelData.isToday ? Font.Bold : Font.Medium
                            color: modelData.isToday
                                ? Theme.accent
                                : (modelData.isWeekend ? Theme.danger : Theme.text)
                        }
                    }
                }
            }
        }

        // Compact clickable Hyprland workspace pills
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            visible: Theme.showHoverWorkspaces && backend && backend.workspaces.length > 0

            Repeater {
                model: backend ? backend.workspaces : []
                delegate: Rectangle {
                    readonly property bool isAct: backend && backend.activeWorkspaceId === modelData.id
                    width: isAct ? 26 : 16
                    height: 14
                    radius: 7
                    color: isAct ? Theme.accent : "#1cffffff"
                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: String(modelData.id)
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: isAct ? Font.Bold : Font.Normal
                        color: isAct ? Theme.accentText : Theme.textDim
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (backend) backend.switchWorkspace(modelData.id)
                    }
                }
            }
        }
    }

    // ---------- Full Month Calendar + Focus Timer Bar ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10
        visible: root.mode === "calendar"

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                width: 30; height: 30; radius: 15
                color: prevMa.containsMouse ? Theme.cardHover : Theme.card
                Text {
                    anchors.centerIn: parent
                    text: "arrow_back"
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: Theme.text
                }
                MouseArea {
                    id: prevMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.prevMonth()
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.monthNames[root.viewMonth] + " " + root.viewYear
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: Theme.text
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.resetToToday()
                }
            }

            Rectangle {
                width: 30; height: 30; radius: 15
                color: nextMa.containsMouse ? Theme.cardHover : Theme.card
                Text {
                    anchors.centerIn: parent
                    text: "arrow_forward"
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: Theme.text
                }
                MouseArea {
                    id: nextMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.nextMonth()
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 4
            columnSpacing: 4

            Repeater {
                model: root.singleDayNames
                delegate: Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.textDim
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            rowSpacing: 3
            columnSpacing: 4

            Repeater {
                model: root.calendarCells
                delegate: Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28; height: 28; radius: 14
                        color: modelData.isToday ? Theme.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: String(modelData.day)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: modelData.isToday ? Font.Bold : Font.Normal
                            color: modelData.isToday
                                ? Theme.accentText
                                : (modelData.inMonth ? Theme.text : Qt.rgba(Theme.textFaint.r, Theme.textFaint.g, Theme.textFaint.b, 0.5))
                        }
                    }
                }
            }
        }

        // V4 Quick Focus Timer Strip
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 14
            color: Theme.card
            border.color: Theme.cardBorder
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    text: "timer"
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: backend && backend.timerActive ? Theme.accent : Theme.textDim
                }

                Text {
                    text: backend && backend.timerActive ? ("Focus · " + backend.timerDisplay) : "Focus Timer"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: backend && backend.timerActive ? Theme.accent : Theme.textDim
                    Layout.fillWidth: true
                }

                // Quick preset buttons when timer is idle
                Repeater {
                    model: backend && !backend.timerActive ? [5, 15, 25] : []
                    delegate: Rectangle {
                        width: 34; height: 22; radius: 11
                        color: tPreMa.containsMouse ? Theme.accent : "#18ffffff"
                        Text {
                            anchors.centerIn: parent
                            text: modelData + "m"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            color: tPreMa.containsMouse ? Theme.accentText : Theme.text
                        }
                        MouseArea {
                            id: tPreMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (backend) backend.startTimer(modelData)
                        }
                    }
                }

                // Pause/Resume + Reset when active
                Rectangle {
                    visible: backend && backend.timerActive
                    width: 52; height: 22; radius: 11
                    color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: backend && backend.timerRunning ? "Pause" : "Resume"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.accentText
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (backend) backend.toggleTimerPause()
                    }
                }

                Rectangle {
                    visible: backend && backend.timerActive
                    width: 24; height: 22; radius: 11
                    color: "#1cffffff"
                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                        color: Theme.textDim
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (backend) backend.resetTimer()
                    }
                }
            }
        }
    }
}
