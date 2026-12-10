#!/usr/bin/env python3
import json
import time
import urllib.request
from pathlib import Path

CACHE_FILE = Path("/tmp/waybar-weather-astana.json")
CACHE_TTL = 900  # 15 minutes
LAT, LON = 51.1694, 71.4491  # Astana

WMO = {
    0: ("󰖙", "Ясно"),
    1: ("󰖕", "Малооблачно"),
    2: ("󰖕", "Переменная облачность"),
    3: ("󰖐", "Пасмурно"),
    45: ("󰖑", "Туман"),
    48: ("󰖑", "Изморозь"),
    51: ("󰖗", "Морось"),
    53: ("󰖗", "Морось"),
    55: ("󰖗", "Сильная морось"),
    61: ("󰖖", "Небольшой дождь"),
    63: ("󰖖", "Дождь"),
    65: ("󰙾", "Ливень"),
    71: ("󰖘", "Небольшой снег"),
    73: ("󰖘", "Снег"),
    75: ("󰼶", "Снегопад"),
    77: ("󰖘", "Снежная крупа"),
    80: ("󰖖", "Ливневый дождь"),
    81: ("󰖖", "Ливневый дождь"),
    82: ("󰙾", "Сильный ливень"),
    85: ("󰖘", "Снегопад"),
    86: ("󰼶", "Сильный снегопад"),
    95: ("󰖓", "Гроза"),
    96: ("󰖓", "Гроза с градом"),
    99: ("󰖓", "Сильная гроза"),
}


def load_weather():
    if CACHE_FILE.is_file() and (time.time() - CACHE_FILE.stat().st_mtime) < CACHE_TTL:
        try:
            return json.loads(CACHE_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass

    url = (
        f"https://api.open-meteo.com/v1/forecast?"
        f"latitude={LAT}&longitude={LON}"
        f"&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,is_day"
        f"&wind_speed_unit=ms&timezone=auto"
    )
    req = urllib.request.Request(url, headers={"User-Agent": "waybar-weather/1.0"})
    with urllib.request.urlopen(req, timeout=6) as resp:
        data = json.loads(resp.read().decode("utf-8"))

    cur = data.get("current", {})
    temp = round(float(cur.get("temperature_2m", 0)))
    feels = round(float(cur.get("apparent_temperature", temp)))
    wind = round(float(cur.get("wind_speed_10m", 0)), 1)
    code = int(cur.get("weather_code", 0))
    is_day = int(cur.get("is_day", 1))

    icon, desc = WMO.get(code, ("󰖐", "Погода"))
    if code == 0 and not is_day:
        icon = "󰖔"
    elif code in (1, 2) and not is_day:
        icon = "󰼱"

    sign = "+" if temp > 0 else ""
    fsign = "+" if feels > 0 else ""
    out = {
        "text": f"{icon}\u2009 {sign}{temp}°",
        "tooltip": f"Астана: {desc}\nТемпература: {sign}{temp}°C (ощущается {fsign}{feels}°C)\nВетер: {wind} м/с",
        "class": "weather",
    }
    try:
        CACHE_FILE.write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
    except Exception:
        pass
    return out


def main():
    try:
        print(json.dumps(load_weather(), ensure_ascii=False))
    except Exception:
        if CACHE_FILE.is_file():
            print(CACHE_FILE.read_text(encoding="utf-8"))
        else:
            print(json.dumps({"text": ""}))


if __name__ == "__main__":
    main()
