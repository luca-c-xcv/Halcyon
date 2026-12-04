import QtQuick
import Quickshell
import Quickshell.Bluetooth

Page {
    id: page
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []

    Heading { text: "Bluetooth" }

    Text {
        visible: page.adapter === null
        width: parent.width
        text: "No Bluetooth adapter found (is bluez running?)"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }

    SettingRow {
        visible: page.adapter !== null
        label: "Bluetooth"
        Toggle {
            checked: page.adapter ? page.adapter.enabled : false
            onToggled: v => page.adapter.enabled = v
        }
    }

    SettingRow {
        visible: page.adapter !== null && page.adapter.enabled
        label: "Discover devices"
        hint: "Scanning is stopped when you leave this page"
        Toggle {
            checked: page.adapter ? page.adapter.discovering : false
            onToggled: v => page.adapter.discovering = v
        }
    }

    onVisibleChanged: if (!visible && adapter && adapter.discovering) adapter.discovering = false

    Repeater {
        model: page.adapter && page.adapter.enabled ? page.devices : []

        SettingRow {
            required property var modelData
            label: modelData.name || modelData.address
            hint: (modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Available")
                + (modelData.batteryAvailable ? "  ·  " + Math.round(modelData.battery * 100) + "%" : "")

            Row {
                spacing: 8
                Btn {
                    visible: !modelData.paired
                    label: "Pair"
                    primary: true
                    onClicked: modelData.pair()
                }
                Btn {
                    visible: modelData.paired
                    label: modelData.connected ? "Disconnect" : "Connect"
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
                Btn {
                    visible: modelData.paired
                    label: "Forget"
                    danger: true
                    onClicked: modelData.forget()
                }
            }
        }
    }

    Row {
        topPadding: 12
        Btn { label: "Advanced…"; onClicked: Quickshell.execDetached(["blueman-manager"]) }
    }
}
