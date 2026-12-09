import QtQuick

Text {
    width: parent ? parent.width : implicitWidth
    topPadding: 14
    bottomPadding: 4
    font.family: Theme.font
    font.pixelSize: Theme.fontSize + 3
    font.bold: true
    color: Theme.text
}
