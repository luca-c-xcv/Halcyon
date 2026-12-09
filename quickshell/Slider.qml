import QtQuick

// Horizontal slider. `moved(value)` fires while dragging; `committed(value)` on release.
Item {
    id: root
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0
    property bool showValue: false
    property string suffix: ""
    property int decimals: 0
    signal moved(real value)
    signal committed(real value)

    implicitWidth: 220
    implicitHeight: 24

    // While dragging, show the dragged value so an external `value` binding is never broken.
    property bool dragging: false
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : value
    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0

    // Keyboard: Tab to focus, Left/Right (or Down/Up) step, Home/End jump to the ends.
    activeFocusOnTab: true
    function nudge(dir) {
        const step = stepSize > 0 ? stepSize : (to - from) / 20;
        const v = Math.max(from, Math.min(to, value + dir * step));
        if (v === value) return;
        moved(v);
        committed(v);
    }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_Down) nudge(-1);
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Up) nudge(1);
        else if (e.key === Qt.Key_Home) { moved(from); committed(from); }
        else if (e.key === Qt.Key_End) { moved(to); committed(to); }
        else return;
        e.accepted = true;
    }

    function valueAt(x) {
        let r = Math.max(0, Math.min(1, x / track.width));
        let v = from + r * (to - from);
        if (stepSize > 0) v = Math.round(v / stepSize) * stepSize;
        return Math.max(from, Math.min(to, v));
    }

    Rectangle {
        id: track
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: parent.width - (root.showValue ? 56 : 0)
        height: 6
        radius: 3
        color: Theme.hover

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: 3
            color: Theme.accent
        }

        Rectangle {
            x: parent.width * root.ratio - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16; radius: Theme.radiusSm
            color: Theme.text
            border.width: root.activeFocus ? 2 : 0
            border.color: Theme.accent
        }

        MouseArea {
            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => {
                root.forceActiveFocus();
                root.dragging = true;
                root.dragValue = root.valueAt(mouse.x);
                root.moved(root.dragValue);
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                root.dragValue = root.valueAt(mouse.x);
                root.moved(root.dragValue);
            }
            onReleased: {
                root.dragging = false;
                root.committed(root.dragValue);
            }
        }
    }

    Text {
        visible: root.showValue
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: root.shown.toFixed(root.decimals) + root.suffix
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }
}
