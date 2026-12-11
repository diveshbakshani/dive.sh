import QtQuick

// dive.sh colours for the lock screen and the login (SDDM) screen.
// Same property names as Pond's lockscreen/frontend/Theme.qml.
//
// Keep this file plain QtQuick: the login screen runs inside SDDM's own Qt,
// not Quickshell, so importing Quickshell modules here (e.g. Quickshell.Io)
// breaks the login theme and SDDM falls back to its default screen.
QtObject {
    id: root
    property color accent: "#E6FF00"
    property color secondary: "#9D4EDD"
    property string headingFont: "Chakra Petch"

    readonly property color background: "#0A0A0D"
    readonly property color grid: "#262136"
    readonly property color lavender: accent
    readonly property color glyph: Qt.tint("#0A0A0D", Qt.alpha(secondary, 0.3))
    readonly property color orange: accent
    readonly property color orangeDot: Qt.tint("#0A0A0D", Qt.alpha(accent, 0.25))
    readonly property color error: "#FF3B30"
    readonly property color success: accent
    readonly property color text: "#F2F0EA"
    readonly property color iconDisc: "#F2F0EA"
    readonly property color powerLabel: Qt.lighter(secondary, 1.5)

    readonly property string displayFont: headingFont
    readonly property string uiFont: "Onest"
}
