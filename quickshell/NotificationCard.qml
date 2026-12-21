import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: card
    required property var n
    property var hub: null
    property bool showApp: true
    property bool slideIn: false          // toasts slide in from the right edge
    property bool forceDismiss: false     // set by the notification centre for "clear all" / "clear app"
    property bool dismissing: false
    property bool entered: !slideIn
    readonly property bool leaving: dismissing || forceDismiss

    // Slides out, then dismisses.
    function close() {
        dismissing = true;
        closeTimer.restart();
    }

    Component.onCompleted: entered = true
    Timer { id: closeTimer; interval: Theme.normal; onTriggered: card.n.dismiss() }

    opacity: entered && !leaving ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    transform: Translate {
        x: card.leaving ? 80 : card.entered ? 0 : 60
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    }

    readonly property string iconSrc: n.image !== "" ? n.image
        : (n.appIcon !== "" ? Quickshell.iconPath(n.appIcon, true) : "")

    // Quickshell does not reliably expose the "value" hint, so progress is read from a "NN%" in the text
    readonly property int progress: {
        const m = /(\d{1,3})\s?%/.exec(n.summary + " " + n.body);
        return m && Number(m[1]) <= 100 ? Number(m[1]) : -1;
    }
    readonly property string badgeSrc: n.image !== "" && n.appIcon !== "" ? Quickshell.iconPath(n.appIcon, true) : ""
    readonly property bool leading: iconSrc !== "" || n.appName !== ""

    implicitHeight: col.implicitHeight + 24
    radius: Theme.radius
    color: Theme.cardBg
    border.color: n.urgency === NotificationUrgency.Critical ? Theme.critical : Theme.border
    border.width: 1

    Row {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        Item {
            visible: card.leading
            width: visible ? 36 : 0
            height: 36

            Image {
                visible: card.iconSrc !== ""
                anchors.fill: parent
                source: card.iconSrc
                fillMode: Image.PreserveAspectFit
            }
            // No icon: show the app's initial instead
            Rectangle {
                visible: card.iconSrc === ""
                anchors.fill: parent
                radius: width / 2
                color: Theme.accentSoft
                Text {
                    anchors.centerIn: parent
                    text: card.n.appName.charAt(0).toUpperCase()
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                    color: Theme.accent
                }
            }
            // Large image with a small app-icon badge on its corner
            Rectangle {
                visible: card.badgeSrc !== ""
                width: 18; height: 18; radius: 9
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: -5; bottomMargin: -5 }
                color: Theme.cardBg
                border.color: Theme.border
                Image {
                    anchors { fill: parent; margins: 2 }
                    source: card.badgeSrc
                    fillMode: Image.PreserveAspectFit
                }
            }
        }

        Column {
            id: col
            width: parent.width - (card.leading ? 46 : 0)
            spacing: 4

            Row {
                width: parent.width
                Text {
                    width: parent.width - 20
                    text: (card.showApp ? card.n.appName : "")
                        + (card.hub ? (card.showApp ? "  ·  " : "") + Ui.relative(card.hub.timeOf(card.n)) : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    color: Theme.muted
                }
                Text {
                    text: "\uf00d"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                    MouseArea {
                        anchors.fill: parent
                        onClicked: card.close()
                    }
                }
            }

            Text {
                width: parent.width
                text: card.n.summary
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.text
            }

            Text {
                visible: text !== ""
                width: parent.width
                text: card.n.body
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 6
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.text
            }

            Rectangle {
                visible: card.progress >= 0
                width: parent.width
                height: 4
                radius: 2
                color: Theme.hover
                Rectangle {
                    width: parent.width * Math.max(0, card.progress) / 100
                    height: parent.height
                    radius: 2
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.normal } }
                }
            }

            Row {
                visible: card.n.hasInlineReply
                width: parent.width
                spacing: 6
                Field {
                    id: reply
                    width: parent.width - 60
                    placeholder: card.n.inlineReplyPlaceholder !== "" ? card.n.inlineReplyPlaceholder : "Reply…"
                    onAccepted: t => { if (t.trim() !== "") { card.n.sendInlineReply(t); reply.text = ""; } }
                }
                Btn {
                    label: "Send"
                    onClicked: { if (reply.text.trim() !== "") { card.n.sendInlineReply(reply.text); reply.text = ""; } }
                }
            }

            Row {
                spacing: 8
                Repeater {
                    model: card.n.actions

                    Rectangle {
                        required property var modelData
                        width: label.implicitWidth + 20
                        height: 26
                        radius: Theme.radiusSm
                        color: Theme.hover
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            color: Theme.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: parent.modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
