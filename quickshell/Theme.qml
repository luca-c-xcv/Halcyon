pragma Singleton
import QtQuick
import Quickshell

// Single source of truth for colours, sizes, spacing and motion. Other files must use these tokens.
Singleton {
    // --- light / dark (Settings > Appearance): "dark", "light" or "auto" (light from 07:00 to 19:00)
    readonly property string mode: Conf.ui.theme ? Conf.ui.theme : "dark"
    readonly property bool light: mode === "light" || (mode === "auto" && clock.date.getHours() >= 7 && clock.date.getHours() < 19)

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // --- colours
    readonly property color accent: Conf.accent
    readonly property color text: light ? "#1f1f23" : "#e0e0e0"
    readonly property color muted: light ? "#5f6368" : "#9e9e9e"
    readonly property color critical: light ? "#d93025" : "#f54a1f"
    readonly property color warning: light ? "#c77700" : "#ffb74d"
    readonly property color textOnAccent: "#101010"
    readonly property color textOnAccentMuted: "#303030"
    readonly property color border: light ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color hover: light ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color hoverStrong: light ? Qt.rgba(0, 0, 0, 0.13) : Qt.rgba(1, 1, 1, 0.14)
    // Thin lit edge along the top of cards and pills
    readonly property color highlight: light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color shadow: Qt.rgba(0, 0, 0, light ? 0.22 : 0.35)
    readonly property int shadowPad: 18
    readonly property bool shadows: Conf.ui.shadows !== false
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.22)
    readonly property color accentFaint: Qt.rgba(accent.r, accent.g, accent.b, 0.12)

    // Surfaces carry a faint tint of the accent so wallpaper-driven accents show everywhere.
    readonly property real tint: 0.06
    function tinted(base, alpha) {
        return Qt.rgba(base * (1 - tint) + accent.r * tint, base * (1 - tint) + accent.g * tint,
            base * (1 - tint) + accent.b * tint, alpha);
    }
    readonly property color surface: tinted(light ? 250 / 255 : 12 / 255, 0.95)      // popups, panels
    readonly property color cardBg: tinted(light ? 236 / 255 : 26 / 255, 0.95)       // cards inside panels, settings window
    readonly property color barBg: surface
    readonly property color pillBg: tinted(light ? 250 / 255 : 12 / 255, Conf.bar.opacity)

    // --- shape and spacing
    readonly property int radiusSm: 8
    readonly property int radius: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 20
    readonly property int xs: 4
    readonly property int sm: 8
    readonly property int md: 12
    readonly property int lg: 16
    readonly property int xl: 24

    // --- bar style (Settings > Bar)
    readonly property string shape: Conf.bar.shape ? Conf.bar.shape : "islands"   // islands | single | docked
    readonly property bool atBottom: Conf.bar.position === "bottom"
    readonly property bool docked: shape === "docked"
    readonly property bool flat: shape !== "islands"                              // one strip behind everything
    readonly property int barMargin: docked ? 0 : Conf.bar.margin
    readonly property int pillRadius: docked ? 0 : Conf.bar.radius
    readonly property int barPad: docked ? 12 : flat ? 6 : 0                       // inner padding of the strip
    readonly property int barFontSize: Conf.bar.iconSize ? Conf.bar.iconSize : fontSize
    readonly property int barHeight: Math.max(40, Math.round(barFontSize * 2 + 14))
    readonly property int edge: docked ? 12 : barMargin + 4                       // distance popups keep from the screen side
    readonly property int popupTop: barMargin + barHeight + 8                    // distance from the bar's screen edge
    readonly property int popupInset: popupTop - shadowPad

    // --- motion (all zero when "Animations" is switched off)
    readonly property bool animations: Conf.ui.animations !== false
    readonly property int fast: animations ? 120 : 0
    readonly property int normal: animations ? 200 : 0
    readonly property int slide: animations ? 10 : 0

    // Compact bar: icons only, details appear while hovering an item
    readonly property bool compact: Conf.bar.compact === true

    // --- typography (Settings > Appearance)
    readonly property string defaultFont: "SauceCodePro Nerd Font Propo"
    readonly property string font: Conf.ui.font ? Conf.ui.font : defaultFont
    readonly property int fontSize: Conf.ui.fontSize ? Conf.ui.fontSize : 13
}
