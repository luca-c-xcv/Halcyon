import QtQuick

// Drag-to-reorder list of ids with a show/hide eye. "sep" entries are dividers (removable).
Item {
    id: list
    property var order: []
    property var hidden: []
    property var overflow: []
    property var names: ({})
    readonly property int rowH: 38

    signal moved(int from, int to)
    signal toggled(string id)
    signal overflowToggled(string id)
    signal removed(int index)

    height: order.length * rowH + 8

    Repeater {
        model: list.order

        Item {
            id: slot
            required property string modelData
            required property int index
            readonly property bool isSep: modelData === "sep"
            readonly property bool off: list.hidden.indexOf(modelData) >= 0
            readonly property bool inMore: list.overflow.indexOf(modelData) >= 0
            readonly property bool movable: !isSep && modelData !== "more"
            width: list.width
            height: list.rowH
            y: index * list.rowH

            Rectangle {
                id: rowRect
                width: parent.width
                height: list.rowH - 4
                radius: Theme.radiusSm
                color: grip.drag.active ? Theme.hoverStrong : Theme.hover
                z: grip.drag.active ? 10 : 0
                opacity: slot.off ? 0.5 : 1
                Behavior on color { ColorAnimation { duration: Theme.fast } }

                Text {
                    id: handle
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "\uf0c9"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }
                MouseArea {
                    id: grip
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: nameText.right }
                    cursorShape: Qt.SizeVerCursor
                    preventStealing: true
                    drag.target: rowRect
                    drag.axis: Drag.YAxis
                    drag.minimumY: -slot.y
                    drag.maximumY: list.height - 8 - slot.y - rowRect.height
                    onReleased: {
                        const to = Math.max(0, Math.min(list.order.length - 1,
                            Math.round((slot.y + rowRect.y) / list.rowH)));
                        rowRect.y = 0;
                        list.moved(slot.index, to);
                    }
                }
                Text {
                    id: nameText
                    anchors { left: handle.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 220
                    text: slot.isSep ? "\u2500\u2500  Divider" : (list.names[slot.modelData] || slot.modelData)
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.text
                }
                Text {
                    visible: slot.movable
                    anchors { right: parent.right; rightMargin: 46; verticalCenter: parent.verticalCenter }
                    text: "\uf078"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: slot.inMore ? Theme.accent : Theme.muted
                    opacity: slot.inMore ? 1 : 0.5
                    MouseArea {
                        anchors { fill: parent; margins: -8 }
                        onClicked: list.overflowToggled(slot.modelData)
                    }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: slot.isSep ? "\uf00d" : slot.off ? "\uf070" : "\uf06e"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: slot.isSep ? Theme.critical : slot.off ? Theme.muted : Theme.accent
                    MouseArea {
                        anchors { fill: parent; margins: -8 }
                        onClicked: slot.isSep ? list.removed(slot.index) : list.toggled(slot.modelData)
                    }
                }
            }
        }
    }
}
