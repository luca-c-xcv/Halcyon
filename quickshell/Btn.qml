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
    border.width: activeFocus ? 2 : (danger ? 1 : 0)
    border.color: activeFocus ? Theme.accent : (danger ? Theme.critical : "transparent")
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast } }

    // Keyboard activation: Tab to focus, Enter/Space to trigger the same action as a click.
    activeFocusOnTab: enabled
    Keys.onPressed: e => {
        if (!root.enabled) return;
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            root.clicked();
            e.accepted = true;
        }
    }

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
        onClicked: { root.forceActiveFocus(); if (root.enabled) root.clicked(); }
    }
}
