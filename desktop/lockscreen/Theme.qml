import QtQuick
import QtCore
import Quickshell.Io

// dive.sh colours for the lock screen and the login (SDDM) screen.
// Same property names as Pond's lockscreen/frontend/Theme.qml. The main
// colour, second colour and headings font follow Settings > System >
// Fonts & colors (~/.config/dive/look.json); the login screen runs as a
// different user, so it always uses the defaults below.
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

    property FileView look: FileView {
        path: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/dive/look.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                if (saved.accent) root.accent = saved.accent;
                if (saved.secondary) root.secondary = saved.secondary;
                if (saved.displayFont) root.headingFont = saved.displayFont;
            } catch (e) { console.warn("dive.sh look settings:", e); }
        }
    }
}
