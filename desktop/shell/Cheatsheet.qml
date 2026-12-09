pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// dive.sh keybind cheat sheet (Super+/). Lists every keybind from your niri
// config, grouped by its section headings, plus a few dive.sh tips.
// Type to filter; Esc, a click outside, or Super+/ again closes it.
Scope {
  id: root

  property bool open: false
  property var rows: []
  property string filter: ""

  readonly property color accent: DiveLook.accent
  readonly property color secondary: DiveLook.secondary
  readonly property color ink: "#0a0a0d"
  readonly property color slate: "#131218"
  readonly property color bone: "#f2f0ea"
  readonly property color dim: "#8a8496"

  readonly property var tips: [
    {keys: ["Super", "Space"], text: "Open any app. Type \"install\" to add new ones."},
    {keys: ["Super", ","], text: "Settings. System → Fonts & colors changes the look."},
    {keys: ["Super", "O"], text: "Overview of every workspace and window."},
    {keys: [], text: "Windows sit in columns that scroll sideways; the sidebar minimap shows them all."},
    {keys: [], text: "install-app and uninstall-app in a terminal search Arch, CachyOS and the AUR."},
    {keys: [], text: "paru updates everything. The sidebar shows when updates are waiting."}
  ]

  readonly property var sections: {
    const needle = filter.trim().toLowerCase();
    const groups = [];
    const byName = {};
    for (const row of rows) {
      const haystack = (row.label + " " + row.combos.map(c => c.join(" ")).join(" ")).toLowerCase();
      if (needle && !haystack.includes(needle)) continue;
      if (!byName[row.section]) {
        byName[row.section] = {name: row.section, rows: []};
        groups.push(byName[row.section]);
      }
      byName[row.section].rows.push(row);
    }
    return groups;
  }

  function show() {
    loader.running = true;
    filter = "";
    open = true;
  }
  function hide() { open = false; }

  IpcHandler {
    target: "keybinds"
    function toggle(): void { if (root.open) root.hide(); else root.show(); }
    function show(): void { root.show(); }
    function hide(): void { root.hide(); }
  }

  Process {
    id: loader
    command: ["python3", Quickshell.shellDir + "/settings/system/cheatsheet.py"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.rows = JSON.parse(text); }
        catch (e) { root.rows = [{section: "Error", label: "Couldn't read your keybinds: " + e, combos: []}]; }
      }
    }
  }

  component Keycap: Rectangle {
    id: cap
    required property string label
    implicitWidth: Math.max(24, capText.implicitWidth + 14)
    implicitHeight: 24
    radius: 0
    color: Qt.alpha(root.accent, 0.07)
    border.width: 1
    border.color: Qt.alpha(root.accent, 0.55)
    Text {
      id: capText
      anchors.centerIn: parent
      text: cap.label
      color: root.accent
      font.family: "JetBrains Mono"
      font.pixelSize: 12
    }
  }

  component Combo: Row {
    id: combo
    required property var keys
    spacing: 4
    Repeater {
      model: combo.keys
      delegate: Keycap { required property string modelData; label: modelData }
    }
  }

  PanelWindow {
    id: window
    visible: root.open
    screen: Quickshell.screens.find(s => s.name === NiriMsg.focusedOutputName) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dive-keybinds"
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(root.ink, 0.88)
      MouseArea { anchors.fill: parent; onClicked: root.hide() }
    }

    Rectangle {
      id: panel
      anchors.centerIn: parent
      width: Math.min(parent.width - 120, 1320)
      height: parent.height - 120
      radius: 0
      color: root.ink
      border.width: 1
      border.color: Qt.alpha(root.secondary, 0.6)
      MouseArea { anchors.fill: parent }   // clicks inside don't close

      // Header: title and filter box
      Item {
        id: header
        x: 28; y: 22
        width: parent.width - 56; height: 44
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 14
          Text {
            id: titleText
            text: "KEYBINDS"
            color: root.accent
            font.family: Theme.titleFontFamily
            font.pixelSize: 28
            font.letterSpacing: 3
          }
          Text {
            anchors.baseline: titleText.baseline
            text: "// dive.sh"
            color: root.secondary
            font.family: "JetBrains Mono"
            font.pixelSize: 13
          }
        }
        Rectangle {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: 300; height: 34
          radius: 0
          color: root.slate
          border.width: 1
          border.color: search.activeFocus ? root.accent : Qt.alpha(root.secondary, 0.5)
          TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 12; anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            color: root.bone
            selectionColor: root.accent
            selectedTextColor: root.ink
            font.family: Theme.fontFamily
            font.pixelSize: 14
            focus: root.open
            text: root.filter
            onTextEdited: root.filter = text
            Keys.onEscapePressed: { if (text) root.filter = ""; else root.hide(); }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              visible: !search.text
              text: "Type to filter…"
              color: root.dim
              font: search.font
            }
          }
        }
      }

      Flickable {
        id: scroller
        x: 28; y: header.y + header.height + 18
        width: parent.width - 56
        height: parent.height - y - 24
        clip: true
        contentWidth: width
        contentHeight: flow.height
        boundsBehavior: Flickable.StopAtBounds

        Flow {
          id: flow
          width: scroller.width
          spacing: 16
          readonly property int columns: Math.max(1, Math.floor((width + spacing) / (380 + spacing)))
          readonly property real cardWidth: (width - spacing * (columns - 1)) / columns

          // Guide card
          Rectangle {
            visible: !root.filter
            width: flow.cardWidth
            height: tipsColumn.height + 28
            radius: 0
            color: Qt.tint(root.ink, Qt.alpha(root.secondary, 0.14))
            border.width: 1
            border.color: Qt.alpha(root.secondary, 0.75)
            Column {
              id: tipsColumn
              x: 16; y: 14
              width: parent.width - 32
              spacing: 10
              Text {
                text: "GETTING AROUND"
                color: root.secondary
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                font.letterSpacing: 2
              }
              Repeater {
                model: root.tips
                delegate: Column {
                  id: tip
                  required property var modelData
                  width: tipsColumn.width
                  spacing: 6
                  Combo { visible: tip.modelData.keys.length > 0; keys: tip.modelData.keys }
                  Text {
                    width: parent.width
                    text: tip.modelData.text
                    color: root.bone
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                  }
                }
              }
            }
          }

          // One card per section of your keybinds
          Repeater {
            model: root.sections
            delegate: Rectangle {
              id: card
              required property var modelData
              width: flow.cardWidth
              height: cardColumn.height + 28
              radius: 0
              color: root.slate
              border.width: 1
              border.color: "#262136"
              Column {
                id: cardColumn
                x: 16; y: 14
                width: parent.width - 32
                spacing: 8
                Text {
                  text: String(card.modelData.name).toUpperCase()
                  color: root.secondary
                  font.family: "JetBrains Mono"
                  font.pixelSize: 12
                  font.letterSpacing: 2
                }
                Repeater {
                  model: card.modelData.rows
                  delegate: Item {
                    id: line
                    required property var modelData
                    width: cardColumn.width
                    height: Math.max(labelText.height, combos.height)
                    Text {
                      id: labelText
                      anchors.verticalCenter: parent.verticalCenter
                      width: parent.width - combos.width - 12
                      text: line.modelData.label
                      color: root.bone
                      elide: Text.ElideRight
                      font.family: Theme.fontFamily
                      font.pixelSize: 13
                    }
                    Row {
                      id: combos
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: 8
                      Repeater {
                        model: line.modelData.combos
                        delegate: Row {
                          id: alt
                          required property var modelData
                          required property int index
                          spacing: 8
                          Text {
                            visible: alt.index > 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: "or"
                            color: root.dim
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                          }
                          Combo { keys: alt.modelData }
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      Text {
        visible: root.filter && root.sections.length === 0
        anchors.centerIn: parent
        text: "No keybinds match \"" + root.filter + "\""
        color: root.dim
        font.family: Theme.fontFamily
        font.pixelSize: 15
      }
    }
  }
}
