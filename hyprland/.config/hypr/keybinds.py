#!/usr/bin/env python3
import json
import shutil
import subprocess
import sys

MODS = [
    (64, "SUPER"),
    (4, "CTRL"),
    (8, "ALT"),
    (1, "SHIFT"),
]

KEY_NAMES = {
    "return": "Enter",
    "SPACE": "Space",
    "Escape": "Esc",
    "slash": "/",
    "backslash": "\\",
    "period": ".",
    "grave": "`",
    "equal": "+",
    "minus": "-",
    "mouse:272": "ЛКМ",
    "mouse:273": "ПКМ",
    "mouse_down": "Колесо ↓",
    "mouse_up": "Колесо ↑",
    "XF86AudioRaiseVolume": "Vol +",
    "XF86AudioLowerVolume": "Vol -",
    "XF86AudioMute": "Mute",
    "XF86AudioMicMute": "Mic Mute",
    "XF86MonBrightnessUp": "Bright +",
    "XF86MonBrightnessDown": "Bright -",
    "XF86AudioNext": "Next",
    "XF86AudioPrev": "Prev",
    "XF86AudioPlay": "Play/Pause",
    "XF86AudioPause": "Pause",
}


def format_combo(modmask: int, key: str) -> str:
    parts = [name for bit, name in MODS if modmask & bit]
    parts.append(KEY_NAMES.get(key, key))
    return " + ".join(parts)


def main() -> None:
    use_fuzzel = shutil.which("fuzzel") is not None
    launcher = "fuzzel" if use_fuzzel else "wofi"
    # Toggle off if launcher is already open
    if subprocess.run(["pkill", "-x", launcher], check=False).returncode == 0:
        return

    raw = subprocess.check_output(["hyprctl", "binds", "-j"], text=True)
    binds = json.loads(raw)

    rows: list[tuple[str, str]] = []
    seen_ws_focus = False
    seen_ws_move = False

    for b in binds:
        desc = (b.get("description") or "").strip()
        if not desc:
            continue

        key = b.get("key", "")
        modmask = int(b.get("modmask", 0))

        # Collapse 1..0 workspace binds into two compact lines
        if key in {"1", "2", "3", "4", "5", "6", "7", "8", "9", "0"} and (modmask & 8):
            if desc.startswith("Воркспейс: перейти"):
                if seen_ws_focus:
                    continue
                seen_ws_focus = True
                rows.append((format_combo(modmask, "1..0"), "Воркспейс: перейти на 1..10"))
                continue
            if desc.startswith("Воркспейс: перенести окно"):
                if seen_ws_move:
                    continue
                seen_ws_move = True
                rows.append((format_combo(modmask, "1..0"), "Воркспейс: перенести окно на 1..10"))
                continue

        combo = format_combo(modmask, key)
        rows.append((combo, desc))

    if not rows:
        sys.exit(0)

    width = max(len(combo) for combo, _ in rows)
    lines = "\n".join(f"{combo:<{width}}  │  {desc}" for combo, desc in rows)

    if use_fuzzel:
        cmd = [
            "fuzzel",
            "--dmenu",
            "--prompt",
            "Клавиши ❯  ",
            "--width",
            "78",
            "--lines",
            "20",
        ]
    else:
        cmd = [
            "wofi",
            "--dmenu",
            "--insensitive",
            "--prompt",
            "Горячие клавиши",
            "--width",
            "820",
            "--height",
            "620",
            "--cache-file",
            "/dev/null",
        ]

    subprocess.run(cmd, input=lines, text=True, check=False)


if __name__ == "__main__":
    main()
