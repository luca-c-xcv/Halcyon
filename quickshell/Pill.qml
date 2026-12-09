import QtQuick

Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing

    implicitHeight: Theme.barHeight
    implicitWidth: row.implicitWidth + (Theme.flat ? 8 : 24)
    radius: Theme.pillRadius
    color: Theme.flat ? "transparent" : Theme.pillBg
    border.color: Theme.border
    border.width: Theme.flat ? 0 : 1

    // Highlight border: light line along the top edge
    Rectangle {
        visible: !Theme.flat
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: parent.radius; rightMargin: parent.radius }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.highlight }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14
    }
}
