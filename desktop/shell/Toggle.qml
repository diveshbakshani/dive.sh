import QtQuick

// dive.sh on/off switch: a square track with a square knob that slides
// (Pond's version is a pill with a rolling round knob, which falls apart
// once every corner is squared). Same properties and signal as Pond's
// shell/Toggle.qml, so every place that uses it keeps working.
Rectangle {
  id: root
  property bool checked: false
  property bool busy: false
  readonly property bool hovered: toggleMouse.containsMouse && root.enabled
  property int animationDuration: 160
  signal toggled(bool checked)
  property real position: checked ? 1 : 0

  implicitWidth: 54
  implicitHeight: 28
  radius: 0
  property real trackAlpha: 0.06
  color: root.checked
      ? Qt.alpha(Theme.colors.accent, 0.14 + (root.hovered ? 0.06 : 0))
      : Qt.rgba(1, 1, 1, trackAlpha + (root.hovered ? 0.06 : 0))
  border.width: 1
  border.color: root.checked ? Qt.alpha(Theme.colors.accent, 0.6) : Qt.rgba(1, 1, 1, 0.16)
  opacity: root.busy ? 0.6 : 1

  Behavior on position {
    NumberAnimation { duration: root.animationDuration; easing.type: Easing.OutCubic }
  }
  Behavior on color { ColorAnimation { duration: root.animationDuration } }

  // Knob
  Rectangle {
    readonly property int inset: 4
    x: inset + (root.width - width - 2 * inset) * root.position
    anchors.verticalCenter: parent.verticalCenter
    width: root.height - 2 * inset
    height: width
    radius: 0
    color: root.checked ? Theme.colors.accent : Qt.rgba(1, 1, 1, 0.45)
    Behavior on color { ColorAnimation { duration: root.animationDuration } }

    // Small notch: a line when on, hollow when off
    Rectangle {
      anchors.centerIn: parent
      width: root.checked ? 2 : 6
      height: root.checked ? 10 : 6
      radius: 0
      color: root.checked ? "#0A0A0D" : "transparent"
      border.width: root.checked ? 0 : 1
      border.color: "#0A0A0D"
    }
  }

  MouseArea {
    id: toggleMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: if (!root.busy) root.toggled(!root.checked)
  }
}
