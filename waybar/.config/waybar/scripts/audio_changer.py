#!/usr/bin/env python3
import shutil
import subprocess
import sys


def parse_wpctl_status():
    output = subprocess.check_output(["wpctl", "status"], text=True)
    lines = output.replace("├", "").replace("─", "").replace("│", "").replace("└", "").splitlines()

    sinks_index = None
    for index, line in enumerate(lines):
        if "Sinks:" in line:
            sinks_index = index
            break
    if sinks_index is None:
        return []

    sinks = []
    for line in lines[sinks_index + 1:]:
        if not line.strip():
            break
        sinks.append(line.strip())

    result = []
    for sink in sinks:
        clean = sink.split("[vol:")[0].strip()
        is_default = clean.startswith("*")
        if is_default:
            clean = clean.lstrip("*").strip()
        if "." not in clean:
            continue
        sid_str, name = clean.split(".", 1)
        result.append(
            {
                "sink_id": int(sid_str.strip()),
                "sink_name": name.strip(),
                "is_default": is_default,
            }
        )
    return result


def main():
    sinks = parse_wpctl_status()
    if not sinks:
        sys.exit(0)

    use_fuzzel = shutil.which("fuzzel") is not None
    launcher = "fuzzel" if use_fuzzel else "wofi"
    if subprocess.run(["pkill", "-x", launcher], check=False).returncode == 0:
        sys.exit(0)

    by_label = {}
    rows = []
    for item in sinks:
        prefix = "● " if item["is_default"] else "○ "
        suffix = " (активно)" if item["is_default"] else ""
        label = f"{prefix}{item['sink_name']}{suffix}"
        rows.append(label)
        by_label[label] = item["sink_id"]

    if use_fuzzel:
        cmd = [
            "fuzzel",
            "--dmenu",
            "--prompt",
            "Аудио ❯  ",
            "--width",
            "52",
            "--lines",
            str(min(10, len(rows))),
            "--anchor",
            "top-right",
            "--x-margin",
            "20",
            "--y-margin",
            "10",
        ]
    else:
        cmd = [
            "wofi",
            "--dmenu",
            "--prompt",
            "Аудиоустройство",
            "--width",
            "600",
            "--height",
            "240",
            "--location",
            "top_right",
            "--xoffset",
            "-60",
            "--cache-file",
            "/dev/null",
        ]

    res = subprocess.run(cmd, input="\n".join(rows), text=True, stdout=subprocess.PIPE, check=False)
    if res.returncode != 0:
        sys.exit(0)

    picked = res.stdout.strip()
    if picked in by_label:
        subprocess.run(["wpctl", "set-default", str(by_label[picked])], check=False)


if __name__ == "__main__":
    main()

