#!/usr/bin/env python3
"""time_zones.py [LANGUAGE]: clock settings of the system for the Settings window, as one JSON object: automatic time,
the time zone, all zones with city and country names in that language where they are known.
Reading only, changes go through timedatectl."""
import gettext
import json
import subprocess
import sys
from datetime import datetime
from zoneinfo import ZoneInfo

# What the biggest cities are called in Ukrainian. The others are found by country
CITIES = {
    "Europe/Kyiv": "Київ", "Europe/Warsaw": "Варшава", "Europe/Berlin": "Берлін", "Europe/London": "Лондон", "Europe/Paris": "Париж",
    "Europe/Prague": "Прага", "Europe/Vienna": "Відень", "Europe/Rome": "Рим", "Europe/Madrid": "Мадрид", "Europe/Lisbon": "Лісабон",
    "Europe/Bratislava": "Братислава", "Europe/Budapest": "Будапешт", "Europe/Bucharest": "Бухарест", "Europe/Chisinau": "Кишинів",
    "Europe/Vilnius": "Вільнюс", "Europe/Riga": "Рига", "Europe/Tallinn": "Таллінн", "Europe/Helsinki": "Гельсінкі",
    "Europe/Stockholm": "Стокгольм", "Europe/Oslo": "Осло", "Europe/Copenhagen": "Копенгаген", "Europe/Amsterdam": "Амстердам",
    "Europe/Brussels": "Брюссель", "Europe/Zurich": "Цюрих", "Europe/Dublin": "Дублін", "Europe/Athens": "Афіни", "Europe/Sofia": "Софія",
    "Europe/Istanbul": "Стамбул", "Europe/Belgrade": "Белград", "Europe/Zagreb": "Загреб", "Europe/Simferopol": "Сімферополь",
    "Asia/Tbilisi": "Тбілісі", "Asia/Yerevan": "Єреван", "Asia/Baku": "Баку", "Asia/Jerusalem": "Єрусалим", "Asia/Dubai": "Дубай",
    "Asia/Tokyo": "Токіо", "Asia/Shanghai": "Шанхай", "Asia/Singapore": "Сингапур", "Asia/Seoul": "Сеул", "Asia/Bangkok": "Бангкок",
    "Asia/Kolkata": "Колката", "Africa/Cairo": "Каїр", "Australia/Sydney": "Сідней", "America/New_York": "Нью-Йорк",
    "America/Chicago": "Чикаго", "America/Denver": "Денвер", "America/Los_Angeles": "Лос-Анджелес", "America/Toronto": "Торонто",
    "America/Vancouver": "Ванкувер", "America/Sao_Paulo": "Сан-Паулу", "America/Argentina/Buenos_Aires": "Буенос-Айрес",
}


def lines(path):
    try:
        with open(path, encoding="utf-8") as f:
            return [line.rstrip("\n").split("\t") for line in f if line.strip() and not line.startswith("#")]
    except OSError:
        return []


def offset(zone):
    minutes = int(datetime.now(ZoneInfo(zone)).utcoffset().total_seconds() // 60)
    hours, rest = divmod(abs(minutes), 60)
    return "UTC" + ("" if minutes == 0 else f"{'+' if minutes > 0 else '−'}{hours}" + (f":{rest:02}" if rest else ""))


def zones(current, language):
    names = dict(line[:2] for line in lines("/usr/share/zoneinfo/iso3166.tab"))
    try:  # Country names of the iso-codes package go by their full English ones
        with open("/usr/share/iso-codes/json/iso_3166-1.json", encoding="utf-8") as f:
            official = {c["alpha_2"]: c.get("common_name", c["name"]) for c in json.load(f)["3166-1"]}
        names.update(official)
        translated = gettext.translation("iso_3166-1", "/usr/share/locale", languages=[language])
        names.update({code: translated.gettext(name) for code, name in official.items()})
    except (OSError, KeyError, ValueError):
        pass  # No translation, English names stay
    cities = CITIES if language.startswith("uk") else {}
    found = {line[2]: names.get(line[0], "") for line in lines("/usr/share/zoneinfo/zone.tab")}
    found["UTC"] = ""
    found.setdefault(current, "")
    result = []
    for zone, country in found.items():
        try:
            result.append({"id": zone, "city": cities.get(zone, zone.split("/")[-1].replace("_", " ")), "country": country,
                           "offset": offset(zone), "search": CITIES.get(zone, "")})
        except (KeyError, ValueError, OSError):
            continue
    alphabet = "абвгґдеєжзиіїйклмнопрстуфхцчшщьюя"
    return sorted(result, key=lambda z: (z["id"] not in CITIES, [alphabet.find(c) if c in alphabet else ord(c) for c in z["city"].lower()]))


status = dict(line.split("=", 1) for line in
              subprocess.run(["timedatectl", "show"], capture_output=True, text=True, check=False).stdout.splitlines() if "=" in line)
current = status.get("Timezone") or "UTC"
print(json.dumps({"zone": current, "ntp": status.get("NTP") == "yes", "canNtp": status.get("CanNTP") == "yes",
                  "synchronized": status.get("NTPSynchronized") == "yes", "zones": zones(current, sys.argv[1] if len(sys.argv) > 1 else "en")}, ensure_ascii=False))
