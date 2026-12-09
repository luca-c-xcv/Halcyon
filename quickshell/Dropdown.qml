import QtQuick

// Inline-expanding dropdown. `model` is an array of strings.
Item {
    id: root
    property var model: []
    property int currentIndex: -1
    property bool expanded: false
    signal activated(int index)

    property int highlighted: -1

    // Keyboard: Tab to focus, Enter/Space opens, Up/Down moves, Enter picks, Escape closes.
    activeFocusOnTab: true
    onExpandedChanged: highlighted = expanded ? currentIndex : -1
    Keys.onPressed: e => {
        const n = root.model.length;
        if (e.key === Qt.Key_Escape && root.expanded) root.expanded = false;
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Up) {
            if (!root.expanded) root.expanded = true;
            else if (n > 0) root.highlighted = Math.max(0, Math.min(n - 1, root.highlighted + (e.key === Qt.Key_Down ? 1 : -1)));
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            if (root.expanded && root.highlighted >= 0) { root.expanded = false; root.activated(root.highlighted); }
            else root.expanded = !root.expanded;
        } else return;
        e.accepted = true;
    }

    implicitWidth: 220
    implicitHeight: head.height + (expanded ? list.height + 4 : 0)

    Rectangle {
        id: head
        width: parent.width
        height: 32
        radius: Theme.radiusSm
        color: Theme.hover
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.accent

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
            onClicked: { root.forceActiveFocus(); root.expanded = !root.expanded; }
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
                color: (ma.containsMouse || index === root.highlighted) ? Theme.hover : "transparent"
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
