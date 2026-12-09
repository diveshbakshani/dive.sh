pragma ComponentBehavior: Bound
import QtQuick
import "." as System
import ".." as Settings
import "../.." as Shell

// Settings > System > Fonts & colors (dive.sh). Same layout as Lock & sleep:
// a row per setting, each opening a dropdown. Changes apply live.
Settings.Modal {
  id: root
  objectName: "lookPanel"
  title: "Fonts & colors"; closeLabel: "Back to System"; bodyTop: 92
  contentHeight: fields.height + 30
  property string dropdownField: ""
  property real dropdownCenter: 0
  readonly property var rows: [
    {key: "displayFont", title: "Headings font"},
    {key: "textFont", title: "Text font"},
    {key: "accent", title: "Main color"},
    {key: "secondary", title: "Second color"}
  ]
  onBackRequested: { if (dropdownField) closeDropdown(); else Settings.State.back(); }
  Keys.onEscapePressed: { if (dropdownField) closeDropdown(); else Settings.State.back(); }
  function closeDropdown() { dropdownField = ""; forceActiveFocus(); }
  function openDropdown(key, field) {
    dropdownCenter = field.mapToItem(root, 0, field.height / 2).y;
    dropdownField = key;
    Qt.callLater(() => { const menu = dropdownLoader.item as Settings.Dropdown; if (menu) menu.forceActiveFocus(); });
  }
  Column {
    id: fields
    x: 30; width: root.width - 60; spacing: 6
    Repeater {
      model: root.rows
      delegate: Settings.Field {
        id: field
        required property var modelData
        required property int index
        objectName: "lookField" + modelData.key
        width: fields.width; step: index + 1
        title: modelData.title
        value: Shell.DiveLook.labelFor(modelData.key)
        highlighted: root.dropdownField === modelData.key
        opacity: root.dropdownField && !highlighted ? 0.3 : 1
        enabled: !root.dropdownField
        onClicked: root.openDropdown(modelData.key, field)
      }
    }
    Settings.Field {
      objectName: "lookReset"
      width: fields.width
      title: "Reset to dive.sh defaults"
      opacity: root.dropdownField ? 0.3 : 1
      enabled: !root.dropdownField
      onClicked: Shell.DiveLook.reset()
    }
  }
  overlay: [
    MouseArea {
      anchors.fill: parent; visible: !!root.dropdownField
      onClicked: root.closeDropdown()
      onWheel: event => { event.accepted = true; }
    },
    Loader {
      id: dropdownLoader
      active: !!root.dropdownField
      x: root.width - width - 38
      y: root.dropdownCenter - height / 2
      sourceComponent: Component {
        Settings.Dropdown {
          objectName: "lookDropdown"
          width: 220
          options: Shell.DiveLook.optionsFor(root.dropdownField)
          currentValue: Shell.DiveLook.valueOf(root.dropdownField)
          onDismissed: root.closeDropdown()
          onSelected: value => { const key = root.dropdownField; root.closeDropdown(); Shell.DiveLook.set(key, value); }
        }
      }
    }
  ]
}
