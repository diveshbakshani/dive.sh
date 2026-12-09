#!/usr/bin/env python3
"""dive.sh keybind cheat sheet data.

Prints every bound key as JSON, grouped by the "// ─── Section ───" headings
in your niri config, so the cheat sheet (Super+/) always matches your actual
keybinds. Uses Pond's own keybind parser (keybinds.py, same folder) and
includes the window and workspace keys that Settings > Keybinds hides.
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import keybinds  # noqa: E402

NICE = {
    'Mod': 'Super', 'Return': 'Enter', 'Escape': 'Esc', 'Space': 'Space', 'Tab': 'Tab',
    'Comma': ',', 'Period': '.', 'Slash': '/', 'Minus': '−', 'Equal': '=', 'Plus': '+',
    'Semicolon': ';', 'Apostrophe': "'", 'BracketLeft': '[', 'BracketRight': ']', 'Grave': '`',
    'Left': '←', 'Right': '→', 'Up': '↑', 'Down': '↓',
    'Page_Up': 'PgUp', 'Page_Down': 'PgDn', 'Prior': 'PgUp', 'Next': 'PgDn', 'Home': 'Home', 'End': 'End',
    'BackSpace': 'Backspace', 'Delete': 'Del', 'Print': 'PrtSc',
    'XF86AudioRaiseVolume': 'Vol +', 'XF86AudioLowerVolume': 'Vol −', 'XF86AudioMute': 'Mute',
    'XF86AudioMicMute': 'Mic mute', 'XF86AudioPlay': 'Play', 'XF86AudioPause': 'Pause',
    'XF86AudioNext': 'Next track', 'XF86AudioPrev': 'Prev track', 'XF86AudioStop': 'Stop',
    'XF86MonBrightnessUp': 'Bright +', 'XF86MonBrightnessDown': 'Bright −',
}
# Bound once per number key: shown as a single "1–9" row instead of nine
NUMBERED = {'focus-workspace': 'Go to workspace', 'move-column-to-workspace': 'Move window to workspace'}


NICE_LOWER = {k.lower(): v for k, v in NICE.items()}

# Untitled shell keys run "qs ... ipc call <target> <function>": name them
IPC_LABELS = {
    ('volume', 'increase'): 'Volume up', ('volume', 'decrease'): 'Volume down',
    ('volume', 'muteOutput'): 'Mute sound', ('volume', 'muteInput'): 'Mute microphone',
    ('media', 'next'): 'Next track', ('media', 'previous'): 'Previous track', ('media', 'playPause'): 'Play / pause',
    ('brightness', 'increase'): 'Brightness up', ('brightness', 'decrease'): 'Brightness down',
}


def label_for(item):
    label = item['label']
    match = re.search(r'ipc call (\w+) (\w+)', label)
    if match:
        return IPC_LABELS.get(match.groups(), f"{match.group(1).capitalize()}: {match.group(2)}")
    return label


def nice(key):
    key = key.strip()
    if key.lower() in NICE_LOWER:
        return NICE_LOWER[key.lower()]
    if key.startswith('XF86'):
        return re.sub(r'(?<!^)(?=[A-Z])', ' ', key[4:])
    return key.upper() if len(key) == 1 else key


def main():
    items = keybinds.merged(keybinds.BINDS.read_text())[3]
    rows, seen, numbered = [], set(), {}
    for item in items:
        keys = item.get('keys') or []
        if not keys:
            continue
        signature = '+'.join(k.lower() for k in keys)
        if signature in seen:
            continue
        seen.add(signature)
        action = item.get('action') or []
        section = item.get('section') or 'Other'
        if action and action[0] in NUMBERED and keys[-1].isdigit():
            group = (section, action[0], tuple(keys[:-1]))
            if group not in numbered:
                numbered[group] = {'section': section, 'label': NUMBERED[action[0]], 'mods': keys[:-1], 'digits': []}
                rows.append(numbered[group])
            numbered[group]['digits'].append(int(keys[-1]))
            continue
        rows.append({'section': section, 'label': label_for(item), 'keys': [nice(k) for k in keys]})

    # One row per action: keys that do the same thing are shown side by side
    out, by_label = [], {}
    for row in rows:
        if 'digits' in row:
            digits = sorted(row['digits'])
            span = f"{digits[0]}–{digits[-1]}" if len(digits) > 1 else str(digits[0])
            row = {'section': row['section'], 'label': row['label'], 'keys': [nice(k) for k in row['mods']] + [span]}
        key = (row['section'], row['label'].lower())
        if key in by_label:
            by_label[key]['combos'].append(row['keys'])
            continue
        by_label[key] = {'section': row['section'], 'label': row['label'], 'combos': [row['keys']]}
        out.append(by_label[key])
    print(json.dumps(out))


if __name__ == '__main__':
    try:
        main()
    except Exception as error:  # the overlay shows this instead of the list
        print(json.dumps([{'section': 'Error', 'label': str(error), 'combos': []}]))
        sys.exit(1)
