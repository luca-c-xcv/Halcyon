import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Opened from the bar clock: current date, month calendar and the weather forecast.
PanelWindow {
    id: popup
    property bool open: false

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()

    readonly property var today: Ui.now
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July",
        "August", "September", "October", "November", "December"]
    // Monday-first grid: leading blanks, then the days of the month.
    readonly property var cells: {
        const first = (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7;
        const days = new Date(viewYear, viewMonth + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < first; i++) out.push(0);
        for (let d = 1; d <= days; d++) out.push(d);
        return out;
    }

    function shift(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }

    function resetView() {
        const n = new Date();
        viewYear = n.getFullYear();
        viewMonth = n.getMonth();
    }

    onOpenChanged: if (open) { resetView(); Ui.now = new Date(); }

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 340 + 2 * Theme.shadowPad
    implicitHeight: (content.implicitHeight + 32) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-calendar"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: popup.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: popup.open = false

        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12

            Column {
                width: parent.width
                Text {
                    text: Qt.formatDateTime(popup.today, "HH:mm")
                    font.family: Theme.font
                    font.pixelSize: 34
                    font.bold: true
                    color: Theme.text
                }
                Text {
                    text: Qt.formatDateTime(popup.today, "dddd, d MMMM yyyy")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    color: Theme.accent
                }
            }

            Row {
                width: parent.width

                Text {
                    width: parent.width - 60
                    text: popup.monthNames[popup.viewMonth] + " " + popup.viewYear
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    font.bold: true
                    color: Theme.text
                    MouseArea { anchors.fill: parent; onClicked: popup.resetView() }
                }
                Text {
                    width: 30
                    text: "\uf053"
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.font
                    color: Theme.muted
                    MouseArea { anchors.fill: parent; onClicked: popup.shift(-1) }
                }
                Text {
                    width: 30
                    text: "\uf054"
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.font
                    color: Theme.muted
                    MouseArea { anchors.fill: parent; onClicked: popup.shift(1) }
                }
            }

            Grid {
                columns: 7
                width: parent.width

                Repeater {
                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                    Text {
                        required property string modelData
                        width: content.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        color: Theme.muted
                    }
                }

                Repeater {
                    model: popup.cells

                    Item {
                        required property int modelData
                        readonly property bool isToday: modelData > 0
                            && modelData === popup.today.getDate()
                            && popup.viewMonth === popup.today.getMonth()
                            && popup.viewYear === popup.today.getFullYear()
                        width: content.width / 7
                        height: 32

                        Rectangle {
                            anchors.centerIn: parent
                            width: 28; height: 28; radius: 14
                            visible: parent.isToday
                            color: Theme.accent
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData > 0 ? parent.modelData : ""
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: parent.isToday ? Theme.textOnAccent : Theme.text
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border; visible: weather.visible }

            Column {
                id: weather
                width: parent.width
                spacing: 8
                visible: Weather.ok

                Row {
                    spacing: 12
                    Text {
                        text: Weather.icon
                        font.family: Theme.font
                        font.pixelSize: 34
                        color: Theme.accent
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: Weather.temp + Weather.unit + "  " + Weather.desc
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 1
                            font.bold: true
                            color: Theme.text
                        }
                        Text {
                            text: (Weather.place !== "" ? Weather.place + " · " : "")
                                + "feels " + Weather.feels + "° · " + Weather.humidity + "% · " + Weather.wind + " km/h"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            color: Theme.muted
                        }
                    }
                }

                Row {
                    width: parent.width
                    Repeater {
                        model: Weather.days

                        Column {
                            required property var modelData
                            width: weather.width / 3
                            spacing: 2
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: Qt.formatDate(new Date(parent.modelData.date), "ddd d")
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                color: Theme.muted
                            }
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: Weather.iconFor(parent.modelData.code)
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 6
                                color: Theme.text
                            }
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: parent.modelData.max + "° / " + parent.modelData.min + "°"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                color: Theme.text
                            }
                        }
                    }
                }
            }
        }
    }
}
