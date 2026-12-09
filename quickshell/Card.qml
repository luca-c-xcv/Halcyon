import QtQuick
import QtQuick.Effects

// Popup surface: rounded, accent-tinted, soft shadow and a lit top edge.
// Fades and slides in as `shown` goes 0 -> 1. A windows hosting a shadowed card must leave
// Theme.shadowPad of transparent room around it (anchors.margins: Theme.shadowPad).
Rectangle {
    id: card
    property real shown: 1
    property bool shadow: Theme.shadows

    radius: Theme.radiusLg
    color: Theme.surface
    border.color: Theme.border
    opacity: shown
    transform: Translate { y: (1 - card.shown) * (Theme.atBottom ? Theme.slide : -Theme.slide) }

    Rectangle {
        id: shadowSource
        anchors.fill: parent
        radius: card.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        z: -1
        visible: card.shadow
        anchors.fill: parent
        source: shadowSource
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: Theme.shadow
        shadowBlur: 1.0
        shadowVerticalOffset: 6
    }

    // Highlight border: a light line along the top edge that fades towards the corners
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: card.radius; rightMargin: card.radius }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.highlight }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
