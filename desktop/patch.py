#!/usr/bin/env python3
"""Turn Pond's interface source into dive.sh.

Usage: patch.py <pond-interface-source-dir> [--only shell|lockscreen|config ...]

Runs from each PKGBUILD's prepare(). Every edit checks that the text it
expects is there. If Pond changed a file in a newer release, the edit is
reported as FAILED and the script exits non-zero, so the package build stops
instead of producing a half-themed desktop. Fix the pattern here, then rebuild.
"""
import re
import shutil
import sys
from pathlib import Path

OVERLAY = Path(__file__).resolve().parent
RADIUS_NAMES = (
    "radius", "cornerRadius", "topLeftRadius", "topRightRadius",
    "bottomLeftRadius", "bottomRightRadius", "rowRadius", "sidebarCardRadius",
    "frontCardRadius", "categoryRadius",
)
RADIUS_RE = re.compile(r"\b(" + "|".join(RADIUS_NAMES) + r")\s*:")
STATEMENT_PREFIX = re.compile(r"(^|[;{]|\bproperty\s+\w+)\s*$")
CONTINUES_AFTER = set("?:+-*/&|,(=<>!")
CONTINUES_BEFORE = ("?", ":", "+", "-", "*", "/", "&", "|", ".")

results = []


def ok(step):
    results.append(("OK", step))


def failed(step):
    results.append(("FAILED", step))


# ---------------------------------------------------------------- helpers

def replace(path, old, new, step, count=1):
    """Replace `old` with `new` exactly `count` times, or record a failure."""
    if not path.exists():
        failed(f"{step}: {path} is missing")
        return
    text = path.read_text()
    found = text.count(old)
    if found != count:
        failed(f"{step}: expected {count} match(es) in {path.name}, found {found}")
        return
    path.write_text(text.replace(old, new))
    ok(step)


def install(src, dest, step):
    if not dest.parent.exists():
        failed(f"{step}: {dest.parent} is missing")
        return
    shutil.copyfile(src, dest)
    ok(step)


def expression_end(text, start):
    """Index where a QML property expression starting at `start` ends."""
    depth, i, quote = 0, start, None
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\":
                i += 2
                continue
            if c == quote:
                quote = None
        elif c in "\"'`":
            quote = c
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                return i
            depth -= 1
        elif depth == 0 and c == ";":
            return i
        elif depth == 0 and c == "\n":
            before = text[start:i].rstrip()
            after = text[i + 1:].lstrip()
            if before and before[-1] not in CONTINUES_AFTER and not after.startswith(CONTINUES_BEFORE):
                return i
        i += 1
    return i


def square_corners(path):
    """Set every corner-radius property in a QML file to 0. Returns edits made."""
    text = path.read_text()
    out, pos, count = [], 0, 0
    while True:
        m = RADIUS_RE.search(text, pos)
        if not m:
            break
        line_start = text.rfind("\n", 0, m.start()) + 1
        if not STATEMENT_PREFIX.search(text[line_start:m.start()]):
            out.append(text[pos:m.end()])
            pos = m.end()
            continue
        end = expression_end(text, m.end())
        out.append(text[pos:m.end()])
        if text[m.end():end].strip() == "0":
            out.append(text[m.end():end])
        else:
            out.append(" 0")
            count += 1
        pos = end
    out.append(text[pos:])
    if count:
        path.write_text("".join(out))
    return count


def square_tree(root, step):
    total = files = 0
    for qml in sorted(root.rglob("*.qml")):
        n = square_corners(qml)
        if n:
            total += n
            files += 1
    if total == 0:
        failed(f"{step}: found no rounded corners (did Pond change how corners are set?)")
    else:
        ok(f"{step}: {total} corners in {files} files")


# ---------------------------------------------------------------- parts

def patch_shell(src):
    shell = src / "shell"

    # Theme: Dive in the "north" slot, selected by default
    install(OVERLAY / "shell" / "Dive.qml", shell / "themes" / "North.qml", "dive.sh theme")
    replace(shell / "Theme.qml", 'property string name: "daylight"', 'property string name: "north"',
            "Dive is the default theme")
    replace(shell / "Theme.qml", '.includes(theme) ? theme : "daylight"', '.includes(theme) ? theme : "north"',
            "Dive is the fallback theme")
    panel = shell / "settings" / "appearance" / "Panel.qml"
    text = panel.read_text() if panel.exists() else ""
    m = re.search(r'\{ key: "north".*?\}', text, re.S)
    if m and '"North"' in m.group(0):
        entry = (m.group(0).replace('"North"', '"Dive"')
                 .replace("#B4C7E8", "#E6FF00").replace("#2F465C", "#0A0A0D"))
        panel.write_text(text[:m.start()] + entry + text[m.end():])
        ok("Theme picker shows 'Dive'")
    else:
        failed("Theme picker label: north entry not found in Panel.qml")

    # Square on/off switch (Pond's rolling round knob breaks when squared)
    install(OVERLAY / "shell" / "Toggle.qml", shell / "Toggle.qml", "Square on/off switch")

    # Fonts and colours come from Settings > System > Fonts & colors
    install(OVERLAY / "shell" / "DiveLook.qml", shell / "DiveLook.qml", "Look settings (fonts and colours)")
    replace(shell / "Theme.qml", 'readonly property string fontFamily: "Onest"',
            'readonly property string fontFamily: DiveLook.textFont', "Text font follows look settings")
    replace(shell / "Theme.qml", 'readonly property string titleFontFamily: "Pond Gramercy"',
            'readonly property string titleFontFamily: DiveLook.displayFont', "Headings font follows look settings")

    # Settings > System > Fonts & colors page
    install(OVERLAY / "shell" / "settings" / "LookPage.qml", shell / "settings" / "system" / "Look.qml",
            "Fonts & colors settings page")
    replace(shell / "settings" / "State.qml", '"password", "lock", "keyboard"', '"password", "lock", "look", "keyboard"',
            "Fonts & colors page registered")
    window = shell / "settings" / "Window.qml"
    replace(window, "lock: lockPage, keyboard: keyboardPage", "lock: lockPage, look: lookPage, keyboard: keyboardPage",
            "Fonts & colors page routed")
    replace(window, "  Component {\n    id: keyboardPage",
            "  Component {\n    id: lookPage\n    System.Look {\n"
            "      availableHeight: Math.max(200, root.height - 70)\n"
            "      scale: Math.min(1, (root.width - 60) / implicitWidth)\n    }\n  }\n"
            "  Component {\n    id: keyboardPage",
            "Fonts & colors page created")
    replace(shell / "settings" / "system" / "Panel.qml",
            '    Settings.Field {\n      objectName: "systemKeyboard"',
            '    Settings.Field {\n      objectName: "systemLook"\n      width: parent.width; navigation: true\n'
            '      title: "Fonts & colors"; value: Shell.DiveLook.textFont\n'
            '      onClicked: Settings.State.openPage("look")\n    }\n'
            '    Settings.Field {\n      objectName: "systemKeyboard"',
            "Fonts & colors row in System settings")

    # Keybind cheat sheet (Super+/)
    install(OVERLAY / "shell" / "Cheatsheet.qml", shell / "Cheatsheet.qml", "Keybind cheat sheet")
    install(OVERLAY / "shell" / "settings" / "cheatsheet.py", shell / "settings" / "system" / "cheatsheet.py",
            "Cheat sheet reads your niri keybinds")
    replace(shell / "shell.qml", "  IdleFade {}\n", "  IdleFade {}\n  Cheatsheet {}\n", "Cheat sheet added to the shell")

    # Violet notifications: their own surface and border (other panels unchanged)
    card = shell / "notifications" / "Card.qml"
    replace(card, ': root.panelRow && Shell.Theme.translucent ? "transparent" : Shell.PanelStyle.panelSurface',
            ': root.panelRow && Shell.Theme.translucent ? "transparent" : Shell.DiveLook.notificationSurface',
            "Notifications: violet surface")
    replace(card, "    color: root.inlinePreview\n", "    border.width: root.inlinePreview ? 0 : 1\n"
            "    border.color: Shell.DiveLook.notificationBorder\n    color: root.inlinePreview\n",
            "Notifications: violet border")

    # Manual and Butterfly branding
    replace(shell / "settings" / "State.qml", '"information", "manual",', '"information", /* manual removed */',
            "Manual removed from Settings")
    replace(shell / "settings" / "information" / "Panel.qml", 'objectName:"informationManual"',
            'objectName:"informationManual"; visible:false', "Manual button hidden")
    replace(shell / "settings" / "information" / "Panel.qml", 'Footer { objectName:"informationFooter"',
            'Footer { visible:false; objectName:"informationFooter"', "Butterfly logo, site and email hidden")
    replace(shell / "shell.qml", 'Settings.State.open("", "manual");', '/* manual removed */',
            "Manual no longer opens (first login or shortcut)", count=2)

    # Updates: Pond's `pm` tool -> Arch's checkupdates + pacman
    updates = shell / "updates" / "State.qml"
    replace(updates, 'command: ["pm", "-a"]',
            'command: ["sh", "-c", "checkupdates >/dev/null 2>&1 && echo true || echo false"]',
            "Update check uses checkupdates")
    replace(updates, "'pm -u; case $? in 0) echo complete ;; 2) echo restart ;; *) echo failed ;; esac > \"$1\"; '",
            "'kitty --hold --title \"System update\" sh -c \"sudo pacman -Syu; echo \\\\$? > \\\\\"$1.rc\\\\\"\"; "
            "case $(cat \"$1.rc\" 2>/dev/null) in 0) echo complete ;; *) echo failed ;; esac > \"$1\"; rm -f \"$1.rc\"; '",
            "Update button runs pacman -Syu in a terminal")

    square_tree(shell, "Square corners (shell)")


def patch_lockscreen(src):
    lock = src / "lockscreen"
    install(OVERLAY / "lockscreen" / "Theme.qml", lock / "frontend" / "Theme.qml",
            "Lock and login screen colours + font")
    # While locked, turn the screens off after a minute without input, even if
    # an app (a video, a Discord stream) is asking to keep the screen awake.
    shell_qml = lock / "session" / "Shell.qml"
    replace(shell_qml, "import Quickshell.Io\n", "import Quickshell.Io\nimport Quickshell.Wayland\n",
            "Lock screen can watch for idle")
    replace(shell_qml,
            '    IpcHandler {\n        target: "lockscreen"',
            '    IdleMonitor {\n'
            '        enabled: locker.active\n'
            '        respectInhibitors: false\n'
            '        timeout: 60\n'
            '        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])\n'
            '    }\n'
            '    IpcHandler {\n        target: "lockscreen"',
            "Screen turns off 1 min after locking, even during videos")
    square_tree(lock, "Square corners (lock/login)")


def patch_config(src):
    cfg = src / "config"
    install(OVERLAY / "config" / "fastfetch.jsonc", cfg / "fastfetch" / "config.jsonc",
            "fastfetch: Arch logo, dive.sh colours")
    install(OVERLAY / "config" / "kitty-theme.conf", cfg / "kitty" / "themes" / "default.conf",
            "Terminal colours")
    replace(cfg / "kitty" / "etc" / "kitty.conf", "background_opacity 0.70", "background_opacity 0.94",
            "Terminal mostly solid")
    replace(cfg / "niri" / "cfg" / "rules.kdl", "geometry-corner-radius 12", "geometry-corner-radius 0",
            "Square window corners")
    shell_binds = cfg / "niri" / "shell" / "config.kdl"
    text = shell_binds.read_text() if shell_binds.exists() else ""
    m = re.search(r'^( *)Mod\+Comma .*$', text, re.M)
    if m:
        bind = (f'{m.group(1)}{"Mod+Slash":<36}repeat=false hotkey-overlay-title="Show Keybinds" '
                '{ spawn "qs" "-c" "pond-shell" "ipc" "call" "keybinds" "toggle"; }')
        shell_binds.write_text(text[:m.end()] + "\n" + bind + text[m.end():])
        ok("Super+/ opens the keybind cheat sheet")
    else:
        failed("Keybind for the cheat sheet: Mod+Comma line not found in niri shell config")
    layout = cfg / "niri" / "shell" / "layout.kdl"
    text = layout.read_text() if layout.exists() else ""
    m = re.search(r"focus-ring \{.*?\}", text, re.S)
    if m:
        ring = ('focus-ring {\n        width 2\n        active-color "#E6FF00"\n'
                '        inactive-color "#7B2CBF"\n    }')
        layout.write_text(text[:m.start()] + ring + text[m.end():])
        ok("Window outline: acid when focused, violet otherwise")
    else:
        failed("Window outline: focus-ring block not found in niri layout")


def patch_screenshot(src):
    square_tree(src / "screenshot", "Square corners (screenshot tool)")


PARTS = {"shell": patch_shell, "lockscreen": patch_lockscreen, "config": patch_config,
         "screenshot": patch_screenshot}


def main():
    src = Path(sys.argv[1])
    only = sys.argv[sys.argv.index("--only") + 1:] if "--only" in sys.argv else list(PARTS)
    for name in only:
        PARTS[name](src)

    width = max(len(s) for s, _ in results)
    for status, step in results:
        print(f"  [{status:<{width}}] {step}")
    if any(s == "FAILED" for s, _ in results):
        print("\nSome dive.sh changes no longer match Pond's source. Nothing was built.")
        sys.exit(1)


if __name__ == "__main__":
    main()
