import QtQuick
import Quickshell

// Only listed when Appearance > Developer mode is on: dependency self-check and the Quickshell log.
Page {
    id: page
    property var checks: []
    property var logLines: []
    property string diagnostics: ""
    property bool errorsOnly: false

    readonly property var shownLog: errorsOnly
        ? logLines.filter(l => /ERROR|WARN|FATAL|error|failed/.test(l)) : logLines

    function refresh() {
        checker.run([Quickshell.shellPath("scripts/selfcheck.sh")]);
        logger.run([Quickshell.shellPath("scripts/qslog.sh"), "300"]);
        diagnosticCmd.run([Quickshell.shellPath("scripts/diagnostics.sh")]);
    }

    Cmd {
        id: checker
        onFinished: text => page.checks = text.split("\n").filter(l => l.trim() !== "").map(l => {
            const p = l.split("\t");
            return { ok: p[0] === "ok", tool: p[1], what: p[2] };
        })
    }
    Cmd { id: logger; onFinished: text => page.logLines = text.split("\n") }
    Cmd { id: diagnosticCmd; onFinished: text => page.diagnostics = text }

    onVisibleChanged: if (visible) refresh()

    Heading { text: "Developer" }

    SettingRow {
        label: "Refresh"
        Btn { label: "Re-run checks and reload log"; onClicked: page.refresh() }
    }

    Heading { text: "Dependency self-check" }
    Text {
        visible: page.checks.length > 0
        width: parent.width
        text: page.checks.filter(c => !c.ok).length + " of " + page.checks.length + " tools missing"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 1
        color: Theme.muted
    }
    Repeater {
        model: page.checks
        Row {
            required property var modelData
            spacing: 10
            height: 24
            Text {
                width: 18
                text: modelData.ok ? "\uf00c" : "\uf00d"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: modelData.ok ? Theme.accent : Theme.critical
            }
            Text {
                width: 150
                text: modelData.tool
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.text
            }
            Text {
                text: modelData.ok ? "" : "Without it: " + modelData.what
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                color: Theme.muted
            }
        }
    }

    Heading { text: "Quickshell log" }
    Text {
        width: parent.width
        text: "Lock authentication errors appear here. Review logs before sharing them."
        wrapMode: Text.WordWrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 1
        color: Theme.muted
    }
    SettingRow {
        label: "Errors and warnings only"
        Toggle { checked: page.errorsOnly; onToggled: v => page.errorsOnly = v }
    }
    Rectangle {
        width: parent.width
        height: 380
        radius: Theme.radiusSm
        color: Theme.hover
        clip: true

        Flickable {
            id: logView
            anchors { fill: parent; margins: 8 }
            contentWidth: logText.implicitWidth
            contentHeight: logText.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
            TextEdit {
                id: logText
                readOnly: true
                selectByMouse: true
                text: page.shownLog.length > 0 ? page.shownLog.join("\n") : "(log empty or `qs log` unavailable)"
                font.family: "monospace"
                font.pixelSize: Theme.fontSize - 2
                color: Theme.text
            }

            Heading { text: "Supervisor and portal diagnostics" }
            TextEdit {
                width: parent.width
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                text: page.diagnostics || "No diagnostics loaded."
                font.family: "monospace"
                font.pixelSize: Theme.fontSize - 2
                color: Theme.text
            }
        }
    }
}
