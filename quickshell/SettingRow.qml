import QtQuick

// A labelled settings row; children are placed on the right.
Item {
    id: root
    property string label: ""
    property string hint: ""
    default property alias control: slot.data

    width: parent ? parent.width : 400
    implicitHeight: Math.max(44, Math.max(left.implicitHeight, slot.childrenRect.height) + 14)

    Column {
        id: left
        anchors { left: parent.left; right: slot.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2

        Text {
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.text
        }
        Text {
            visible: root.hint !== ""
            width: parent.width
            text: root.hint
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
            color: Theme.muted
        }
    }

    Item {
        id: slot
        anchors { right: parent.right; top: parent.top; topMargin: 7 }
        width: childrenRect.width
        height: childrenRect.height
    }
}
