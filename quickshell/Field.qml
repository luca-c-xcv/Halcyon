import QtQuick

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    signal accepted(string text)

    implicitWidth: 220
    implicitHeight: 32
    radius: Theme.radiusSm
    color: Theme.hover
    border.color: input.activeFocus ? Theme.accent : "transparent"

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.text
        selectionColor: Theme.accent
        selectByMouse: true
        onAccepted: root.accepted(text)
    }

    Text {
        anchors { fill: parent; leftMargin: 10 }
        verticalAlignment: Text.AlignVCenter
        visible: input.text === "" && !input.activeFocus
        text: root.placeholder
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }
}
