import QtQuick
import ".." as Shell

// dive.sh theme for the shell (sidebar, settings, notifications, menus).
// It occupies the "north" theme slot, is the default, and is labelled
// "Dive" in Settings > Appearance. Every colour the shell reads is
// listed in shell/themes/Unthemed.qml; anything not set here uses that file.
Unthemed {
  translucent: false

  // Palette
  readonly property color void_: "#0A0A0D"     // deepest background
  readonly property color slate: "#131218"     // panels and tiles
  readonly property color edge: "#262136"      // hairline borders
  readonly property color bone: "#F2F0EA"      // text
  readonly property color acid: Shell.DiveLook.accent        // main color: active things (Settings > System > Fonts & colors)
  readonly property color violet: Shell.DiveLook.secondary   // second color: hover, telemetry
  readonly property color alert: "#FF3B30"     // errors

  text: bone
  accent: acid
  selection: acid
  errorText: alert

  surface: slate
  backSurface: void_
  border: edge
  panelSurface: void_
  panelBorder: edge
  hover: Qt.alpha(violet, 0.18)
  pressed: Qt.alpha(violet, 0.30)
  outline: edge

  controlFill: Qt.rgba(1, 1, 1, 0.04)
  controlHover: Qt.alpha(violet, 0.22)
  rowHover: Qt.alpha(violet, 0.14)
  weekFill: Qt.rgba(1, 1, 1, 0.04)
  sliderTrack: edge
  sliderFill: acid
  sliderBubble: bone
  todayFill: acid

  drawerFill: Qt.rgba(1, 1, 1, 0.05)
  drawerHover: Qt.alpha(violet, 0.22)
  drawerRowHover: Qt.alpha(violet, 0.14)
  checkFill: slate
  checkHover: Qt.alpha(violet, 0.22)
  checkMark: acid
  menuSurface: void_
  menuBorder: edge
  menuRowHover: Qt.alpha(violet, 0.18)
  closeFill: slate
  closeHover: alert
  closeBorder: edge
  closeHoverBorder: alert
  closeHoverGlyph: bone

  overlayOpacity: 0.85
  card: slate
  modalSurface: void_
  modalBorder: edge
  sessionControl: Qt.rgba(1, 1, 1, 0.06)
  closeGlyph: bone
  menuCard: slate
  menuControl: slate
  menuCardHover: Qt.alpha(violet, 0.16)
  menuCardBorder: edge
  menuCardHoverBorder: violet
  trayHover: Qt.alpha(violet, 0.18)

  notificationHover: Qt.alpha(violet, 0.12)
  notificationText: bone
  notificationTitle: acid
  notificationCloseFill: slate
  notificationCloseHover: alert
  dismissGlyph: bone
  dismissHoverGlyph: bone
  inlineFill: slate
  inlineHoverFill: Qt.alpha(violet, 0.16)

  sidebarCardFill: slate
  sidebarCardOutline: edge
  sidebarHoverFill: Qt.alpha(violet, 0.10)
  sidebarBackground: void_
  sidebarBorder: edge
  sidebarDivider: edge
  sidebarWorkspaceActive: Qt.alpha(acid, 0.08)
  sidebarControl: slate
  sidebarForeground: bone
  sidebarInnerOutline: edge
  sidebarSliderTrack: edge
  sidebarButtonSelected: Qt.alpha(acid, 0.16)
  sidebarButtonHover: Qt.alpha(violet, 0.20)
  sidebarButtonRest: Qt.alpha(violet, 0)
  feedbackDotOff: edge
  clockChipBorder: edge
  installHover: Qt.alpha(violet, 0.12)

  workspaceLauncherActive: Qt.alpha(acid, 0.10)
  workspaceActiveIndicatorColor: Qt.alpha(acid, 0.10)
  workspaceCollapsedActive: Qt.alpha(acid, 0.16)
  workspaceActiveRing: acid
  workspaceIconOutline: edge
  workspaceControlHover: Qt.alpha(violet, 0.22)
  workspacePlaceholderColor: "#4A4458"
  workspaceDropFill: Qt.alpha(violet, 0.20)
  workspaceDropStroke: violet
  workspaceNumberText: void_
  workspaceNumberBackground: acid
  workspaceNumberDragBackground: violet
  workspaceDragBackground: slate
}
