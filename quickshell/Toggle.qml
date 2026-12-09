import QtQuick

Rectangle {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 40
    implicitHeight: 22
    radius: height / 2
    color: checked ? Theme.accent : Theme.hover
    opacity: enabled ? 1 : 0.4
    border.width: activeFocus ? 2 : 0
    border.color: Theme.accent

    // Keyboard activation: Tab to focus, Enter/Space to toggle (mirrors Btn.qml).
    activeFocusOnTab: enabled
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            root.toggled(!root.checked);
            e.accepted = true;
        }
    }

    Rectangle {
        width: 18; height: 18; radius: 9
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        color: root.checked ? Theme.textOnAccent : Theme.text
        Behavior on x { NumberAnimation { duration: Theme.fast } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.forceActiveFocus(); root.toggled(!root.checked); }
    }
}
