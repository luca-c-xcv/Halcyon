import QtQuick

// Base for a Settings page: scrollable column; children are stacked vertically.
Flickable {
    id: root
    default property alias content: col.data
    property string title: ""

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: col.implicitHeight + 32

    Column {
        id: col
        x: 0; y: 0
        width: root.width - 16
        spacing: 2
    }
}
