import QtQuick

// Inline-expanding dropdown. `model` is an array of strings.
Item {
    id: root
    property var model: []
    property int currentIndex: -1
    property bool expanded: false
    signal activated(int index)

    implicitWidth: 220
    implicitHeight: head.height + (expanded ? list.height + 4 : 0)

    Rectangle {
        id: head
        width: parent.width
        height: 32
        radius: Theme.radiusSm
        color: Theme.hover

        Text {
            anchors { left: parent.left; leftMargin: 10; right: arrow.left; verticalCenter: parent.verticalCenter }
            text: root.currentIndex >= 0 && root.currentIndex < root.model.length ? root.model[root.currentIndex] : "—"
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.text
        }
        Text {
            id: arrow
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: root.expanded ? "\uf077" : "\uf078"
            font.family: Theme.font
            font.pixelSize: 10
            color: Theme.muted
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Rectangle {
        id: list
        visible: root.expanded
        y: head.height + 4
        width: parent.width
        height: Math.min(220, view.contentHeight)
        radius: Theme.radiusSm
        color: Theme.cardBg
        border.color: Theme.border
        clip: true

        ListView {
            id: view
            anchors.fill: parent
            model: root.model
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property int index
                required property var modelData
                width: ListView.view.width
                height: 30
                color: ma.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Text {
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: modelData
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: index === root.currentIndex ? Theme.accent : Theme.text
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.expanded = false;
                        root.activated(index);
                    }
                }
            }
        }
    }
}
