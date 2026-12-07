import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Row {
    id: root
    // The window the tray lives in, needed to anchor menus
    property var window: null
    spacing: 8
    readonly property int shown: {
        const h = Conf.bar.trayHidden || [];
        return SystemTray.items.values.filter(i => h.indexOf(i.id) < 0).length;
    }
    visible: shown > 0

    Repeater {
        model: SystemTray.items

        Image {
            required property var modelData
            visible: (Conf.bar.trayHidden || []).indexOf(modelData.id) < 0
            width: Math.round(Theme.barFontSize * 1.4)
            height: width
            source: modelData.icon
            sourceSize.width: 36
            sourceSize.height: 36
            anchors.verticalCenter: parent.verticalCenter

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                        modelData.activate();
                    } else if (mouse.button === Qt.MiddleButton) {
                        modelData.secondaryActivate();
                    } else if (modelData.hasMenu && root.window) {
                        const p = mapToItem(null, 0, Theme.atBottom ? 0 : height);
                        modelData.display(root.window, p.x, p.y);
                    }
                }
            }
        }
    }
}
