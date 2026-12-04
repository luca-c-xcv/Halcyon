import QtQuick

Rectangle {
    id: root
    property string label: ""
    property bool primary: false
    property bool danger: false
    property bool enabled: true
    signal clicked()

    implicitWidth: txt.implicitWidth + 28
    implicitHeight: 32
    radius: Theme.radiusSm
    opacity: enabled ? 1 : 0.4
    color: primary ? (area.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
         : (area.containsMouse ? Theme.hoverStrong : Theme.hover)
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    border.color: danger ? Theme.critical : "transparent"
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast } }

    Text {
        id: txt
        anchors.centerIn: parent
        text: root.label
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: root.primary ? Theme.textOnAccent : (root.danger ? Theme.critical : Theme.text)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.enabled) root.clicked()
    }
}
