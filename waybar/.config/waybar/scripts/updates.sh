#!/usr/bin/env python3
"""Cross-platform Waybar updates indicator for Arch Linux (pacman + AUR) and Ubuntu (apt)."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import time
from pathlib import Path

CACHE_FILE = Path("/tmp/waybar-updates.cache")
NOTIFY_STATE_FILE = Path("/tmp/waybar-updates.notified")
CACHE_TTL = 1800  # 30 minutes (bypassed when cache file is removed on RTMIN+11)


def notify_if_changed(total: int, summary: str, body: str) -> None:
    """Send a single unobtrusive desktop notification when new updates appear (no hourly spam)."""
    if total <= 0:
        NOTIFY_STATE_FILE.unlink(missing_ok=True)
        return
    if not shutil.which("notify-send"):
        return
    prev = ""
    if NOTIFY_STATE_FILE.is_file():
        try:
            prev = NOTIFY_STATE_FILE.read_text(encoding="utf-8").strip()
        except Exception:
            pass
    sig = f"{total}:{summary}"
    if prev == sig:
        return
    try:
        subprocess.run(
            [
                "notify-send",
                "-u",
                "low",
                "-a",
                "Обновления",
                "-i",
                "system-software-update",
                "-t",
                "6000",
                summary,
                body,
            ],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        NOTIFY_STATE_FILE.write_text(sig, encoding="utf-8")
    except Exception:
        pass


def detect_os() -> str:
    os_rel = Path("/etc/os-release")
    if os_rel.is_file():
        for line in os_rel.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("ID="):
                return line.split("=", 1)[1].strip().strip('"').lower()
    return "unknown"


def run_lines(cmd: list[str], timeout: int = 35) -> list[str]:
    try:
        res = subprocess.run(cmd, text=True, capture_output=True, timeout=timeout, check=False)
        # checkupdates returns 2 when 0 updates are available
        if res.returncode not in (0, 2):
            return []
        return [ln.strip() for ln in res.stdout.splitlines() if ln.strip()]
    except Exception:
        return []


def check_arch() -> dict:
    repo_pkgs: list[str] = []
    aur_pkgs: list[str] = []

    if shutil.which("checkupdates"):
        repo_pkgs = run_lines(["checkupdates"], timeout=40)
    if shutil.which("yay"):
        aur_pkgs = run_lines(["yay", "-Qua"], timeout=35)
    elif shutil.which("paru"):
        aur_pkgs = run_lines(["paru", "-Qua"], timeout=35)

    kernel_rel = os.uname().release
    reboot_needed = not Path(f"/usr/lib/modules/{kernel_rel}").is_dir()

    total = len(repo_pkgs) + len(aur_pkgs)
    lines = []
    if total > 0:
        lines.append(f"Доступно обновлений: {total} (pacman: {len(repo_pkgs)}, AUR: {len(aur_pkgs)})")
        combined = [f"• {p}" for p in repo_pkgs[:12]] + [f"• [AUR] {p}" for p in aur_pkgs[:6]]
        lines.extend(combined)
        shown = min(12, len(repo_pkgs)) + min(6, len(aur_pkgs))
        if total > shown:
            lines.append(f"… и ещё {total - shown}")
        if reboot_needed:
            lines.append("\n󰜉 Требуется перезагрузка (ядро уже обновлено)")
        lines.append("\nЛКМ — обновить (pacman → yay) · ПКМ — перепроверить")
        return {
            "text": f"󰏗\u2009 {total}",
            "tooltip": "\n".join(lines),
            "class": "has-updates",
        }

    if reboot_needed:
        return {
            "text": "󰜉",
            "tooltip": "Система актуальна, но требуется перезагрузка (обновлено ядро)\nЛКМ — открыть обновление · ПКМ — перепроверить",
            "class": "reboot",
        }

    return {
        "text": "󰄬",
        "tooltip": "Arch Linux: система актуальна (обновлений нет)\nЛКМ — запустить pacman → yay · ПКМ — перепроверить",
        "class": "up-to-date",
    }


def check_ubuntu() -> dict:
    raw = run_lines(["apt", "list", "--upgradable"], timeout=25)
    pkgs = [ln for ln in raw if "/" in ln and not ln.startswith("Listing") and not ln.startswith("Вывод")]
    reboot_needed = Path("/var/run/reboot-required").is_file()

    total = len(pkgs)
    if total > 0:
        lines = [f"Доступно обновлений (apt): {total}"]
        for p in pkgs[:15]:
            name = p.split("/", 1)[0]
            ver = p.split(" ", 2)[1] if len(p.split(" ")) > 1 else ""
            lines.append(f"• {name} {ver}".strip())
        if total > 15:
            lines.append(f"… и ещё {total - 15}")
        if reboot_needed:
            lines.append("\n󰜉 Требуется перезагрузка")
        lines.append("\nЛКМ — обновить (apt upgrade) · ПКМ — перепроверить")
        return {
            "text": f"󰏗\u2009 {total}",
            "tooltip": "\n".join(lines),
            "class": "has-updates",
        }

    if reboot_needed:
        return {
            "text": "󰜉",
            "tooltip": "Ubuntu: обновлений нет, но требуется перезагрузка\nЛКМ — запустить apt · ПКМ — перепроверить",
            "class": "reboot",
        }

    return {
        "text": "󰄬",
        "tooltip": "Ubuntu: система актуальна (обновлений нет)\nЛКМ — запустить apt update/upgrade · ПКМ — перепроверить",
        "class": "up-to-date",
    }


def main() -> None:
    if CACHE_FILE.is_file() and (time.time() - CACHE_FILE.stat().st_mtime) < CACHE_TTL:
        try:
            cached = CACHE_FILE.read_text(encoding="utf-8").strip()
            if cached:
                print(cached)
                return
        except Exception:
            pass

    os_id = detect_os()
    if os_id in ("arch", "endeavouros", "cachyos", "manjaro"):
        out = check_arch()
    elif os_id in ("ubuntu", "debian", "pop", "linuxmint"):
        out = check_ubuntu()
    else:
        out = {"text": "󰄬", "tooltip": f"ОС: {os_id}", "class": "up-to-date"}

    payload = json.dumps(out, ensure_ascii=False)
    try:
        CACHE_FILE.write_text(payload, encoding="utf-8")
    except Exception:
        pass

    if out.get("class") == "has-updates":
        first_line = out.get("tooltip", "").splitlines()[0] if out.get("tooltip") else "Доступны обновления"
        count_str = "".join(ch for ch in out.get("text", "") if ch.isdigit())
        total_n = int(count_str) if count_str else 1
        notify_if_changed(total_n, first_line, "Нажмите на иконку 󰏗 в Waybar для обновления")
    else:
        notify_if_changed(0, "", "")

    print(payload)


if __name__ == "__main__":
    main()
