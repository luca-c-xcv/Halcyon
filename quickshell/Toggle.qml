import QtQuick

Rectangle {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 40
    implicitHeight: 22
    radius: height / 2
    color: checked ? Theme.accent : Theme.hover

    Rectangle {
        width: 18; height: 18; radius: 9
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        color: root.checked ? Theme.textOnAccent : Theme.text
        Behavior on x { NumberAnimation { duration: 100 } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
