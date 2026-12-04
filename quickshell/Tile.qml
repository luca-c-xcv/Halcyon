import QtQuick

Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string detail: ""
    property bool active: false
    signal clicked()

    implicitWidth: 170
    implicitHeight: 56
    radius: Theme.radius
    scale: area.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast } }
    color: active ? Theme.accent : (area.containsMouse ? Theme.hoverStrong : Theme.hover)
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Row {
        anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 12

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 4
            color: root.active ? Theme.textOnAccent : Theme.text
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40
            Text {
                width: parent.width
                text: root.label
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: root.active ? Theme.textOnAccent : Theme.text
            }
            Text {
                visible: root.detail !== ""
                width: parent.width
                text: root.detail
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
                color: root.active ? Theme.textOnAccentMuted : Theme.muted
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
