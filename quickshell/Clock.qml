import QtQuick
import Quickshell

Text {
    signal clicked()
    signal rightClicked()
    readonly property string tip: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")

    SystemClock {
        id: clock
        precision: Conf.bar.clockSeconds === true ? SystemClock.Seconds : SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Conf.clockFormat())
    font.family: Theme.font
    font.pixelSize: Theme.barFontSize
    font.bold: true
    color: Theme.text

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) parent.rightClicked();
            else parent.clicked();
        }
    }
}
