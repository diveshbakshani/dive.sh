pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io

// dive.sh look settings: fonts and the two theme colours.
// Stored in ~/.config/dive/look.json and changed from
// Settings > System > Fonts & colors. Everything that reads these updates
// live, so a change shows up immediately.
Singleton {
  id: root

  readonly property var defaults: ({
    displayFont: "Chakra Petch",
    textFont: "Oxanium",
    accent: "#e6ff00",
    secondary: "#9d4edd"
  })

  property string displayFont: defaults.displayFont
  property string textFont: defaults.textFont
  property color accent: defaults.accent
  property color secondary: defaults.secondary

  // Derived colours other parts of the shell use
  readonly property color notificationSurface: Qt.tint("#0a0a0d", Qt.alpha(secondary, 0.16))
  readonly property color notificationBorder: Qt.alpha(secondary, 0.75)

  readonly property var fonts: [
    {label: "Oxanium", value: "Oxanium"},
    {label: "Onest", value: "Onest"},
    {label: "Chakra Petch", value: "Chakra Petch"},
    {label: "Rajdhani", value: "Rajdhani"},
    {label: "Saira SemiCondensed", value: "Saira SemiCondensed"},
    {label: "Space Mono", value: "Space Mono"},
    {label: "Martian Mono", value: "Martian Mono"},
    {label: "IBM Plex Mono", value: "IBM Plex Mono"},
    {label: "JetBrains Mono", value: "JetBrains Mono"}
  ]
  readonly property var accents: [
    {label: "Acid", value: "#e6ff00"},
    {label: "Pale lime", value: "#d4e57a"},
    {label: "Signal orange", value: "#ff5a1f"},
    {label: "Cyan", value: "#00e5ff"},
    {label: "Magenta", value: "#ff2e88"},
    {label: "Bone", value: "#f2f0ea"}
  ]
  readonly property var secondaries: [
    {label: "Violet", value: "#9d4edd"},
    {label: "Deep violet", value: "#7b2cbf"},
    {label: "Lavender", value: "#c9a3f0"},
    {label: "Magenta", value: "#ff2e88"},
    {label: "Teal", value: "#00b8a9"},
    {label: "Slate", value: "#4a4458"}
  ]

  function optionsFor(key) {
    return key === "accent" ? accents : key === "secondary" ? secondaries : fonts;
  }
  function valueOf(key) {
    const v = root[key];
    return key === "accent" || key === "secondary" ? String(v).toLowerCase() : String(v);
  }
  function labelFor(key) {
    const value = valueOf(key);
    const match = optionsFor(key).find(option => String(option.value).toLowerCase() === value.toLowerCase());
    return match ? match.label : value;
  }
  function set(key, value) {
    root[key] = value;
    save();
  }
  function reset() {
    for (const key of Object.keys(defaults)) root[key] = defaults[key];
    save();
  }
  function save() {
    const out = {};
    for (const key of Object.keys(defaults)) out[key] = valueOf(key);
    file.setText(JSON.stringify(out, null, 2) + "\n");
  }

  FileView {
    id: file
    path: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/dive/look.json"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        const saved = JSON.parse(text());
        for (const key of Object.keys(root.defaults))
          if (typeof saved[key] === "string" && saved[key].length) root[key] = saved[key];
      } catch (e) { console.warn("dive.sh look settings:", e); }
    }
  }
}
