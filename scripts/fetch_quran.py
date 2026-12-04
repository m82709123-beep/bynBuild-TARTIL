#!/usr/bin/env python3
"""Fetch the official Tanzil Uthmani XML and package it without changing ayah text."""
from __future__ import annotations

import json
import sys
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
OUTPUT = ASSETS / "quran.json"
URL = "https://tanzil.net/pub/download/index.php?quranType=uthmani&outType=xml&agree=true"

# Standard ayah totals, used only as a completeness/integrity check.
AYAH_COUNTS = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
    111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
    54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
    49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52,
    44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19,
    26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3,
    6, 3, 5, 4, 5, 6,
]
ARABIC_NAMES = [
    "الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام", "الأعراف", "الأنفال", "التوبة", "يونس",
    "هود", "يوسف", "الرعد", "إبراهيم", "الحجر", "النحل", "الإسراء", "الكهف", "مريم", "طه", "الأنبياء",
    "الحج", "المؤمنون", "النور", "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت", "الروم", "لقمان",
    "السجدة", "الأحزاب", "سبأ", "فاطر", "يس", "الصافات", "ص", "الزمر", "غافر", "فصلت", "الشورى",
    "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح", "الحجرات", "ق", "الذاريات", "الطور",
    "النجم", "القمر", "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر", "الممتحنة", "الصف", "الجمعة",
    "المنافقون", "التغابن", "الطلاق", "التحريم", "الملك", "القلم", "الحاقة", "المعارج", "نوح", "الجن",
    "المزمل", "المدثر", "القيامة", "الإنسان", "المرسلات", "النبأ", "النازعات", "عبس", "التكوير", "الانفطار",
    "المطففين", "الانشقاق", "البروج", "الطارق", "الأعلى", "الغاشية", "الفجر", "البلد", "الشمس", "الليل",
    "الضحى", "الشرح", "التين", "العلق", "القدر", "البينة", "الزلزلة", "العاديات", "القارعة", "التكاثر",
    "العصر", "الهمزة", "الفيل", "قريش", "الماعون", "الكوثر", "الكافرون", "النصر", "المسد", "الإخلاص",
    "الفلق", "الناس",
]


def local_name(tag: str) -> str:
    return tag.rsplit("}", 1)[-1].lower()


def main() -> int:
    ASSETS.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(
        URL,
        headers={"User-Agent": "TARTIL-Android-Builder/1.0 (Quran text attribution: Tanzil Project)"},
    )
    print(f"Downloading Quran text from {URL}")
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            raw = response.read()
    except Exception as exc:  # fail the build rather than ship a partial mushaf
        print(f"ERROR: unable to download the official Tanzil text: {exc}", file=sys.stderr)
        return 1

    if len(raw) < 100_000:
        print("ERROR: downloaded response is unexpectedly small; refusing to package it.", file=sys.stderr)
        return 1
    try:
        root = ET.fromstring(raw)
    except ET.ParseError as exc:
        print(f"ERROR: Tanzil response is not valid XML: {exc}", file=sys.stderr)
        return 1

    sura_nodes = [node for node in root.iter() if local_name(node.tag) == "sura"]
    if len(sura_nodes) != 114:
        print(f"ERROR: expected 114 surahs, got {len(sura_nodes)}.", file=sys.stderr)
        return 1

    suras: list[dict] = []
    total = 0
    for expected_index, node in enumerate(sura_nodes, start=1):
        try:
            index = int(node.attrib.get("index", expected_index))
        except ValueError:
            index = expected_index
        if index != expected_index:
            print(f"ERROR: unexpected surah index {index} at position {expected_index}.", file=sys.stderr)
            return 1

        ayahs = []
        for child in node.iter():
            if local_name(child.tag) != "aya":
                continue
            try:
                number = int(child.attrib["index"])
                text = child.attrib["text"]
            except (KeyError, ValueError):
                print(f"ERROR: malformed ayah in surah {index}.", file=sys.stderr)
                return 1
            ayahs.append({"number": number, "text": text})

        ayahs.sort(key=lambda item: item["number"])
        if len(ayahs) != AYAH_COUNTS[index - 1]:
            print(
                f"ERROR: surah {index} should have {AYAH_COUNTS[index - 1]} ayahs, "
                f"but downloaded {len(ayahs)}.", file=sys.stderr
            )
            return 1
        if [a["number"] for a in ayahs] != list(range(1, len(ayahs) + 1)):
            print(f"ERROR: ayah numbering gap in surah {index}.", file=sys.stderr)
            return 1

        suras.append({"number": index, "name": ARABIC_NAMES[index - 1], "verses": ayahs})
        total += len(ayahs)

    if total != 6236:
        print(f"ERROR: expected 6,236 ayahs; got {total}.", file=sys.stderr)
        return 1

    # The Arabic ayah strings are copied verbatim from Tanzil. No normalization,
    # diacritic removal, punctuation edits, or rewriting is applied to this field.
    payload = {
        "source": "Tanzil Quran Text (Uthmani, Version 1.1)",
        "copyright": "Copyright (C) 2007-2021 Tanzil Project; License: Creative Commons Attribution 3.0",
        "notice": (
            "Tanzil Quran Text (Uthmani, Version 1.1)\n"
            "Copyright (C) 2007-2021 Tanzil Project\n"
            "License: Creative Commons Attribution 3.0\n"
            "This copy of the Quran text is carefully produced, highly verified and continuously monitored by a group of specialists in Tanzil Project.\n"
            "Permission is granted to copy and distribute verbatim copies of this text, but changing the text is not allowed.\n"
            "The text may be used in an application provided that Tanzil Project is clearly indicated and a link to https://tanzil.net/ is included.\n"
            "Updates: https://tanzil.net/updates/\n"
            "License terms: https://tanzil.net/docs/Text_License"
        ),
        "suras": suras,
    }
    OUTPUT.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Validated 114 surahs and {total} ayahs. Wrote {OUTPUT} ({OUTPUT.stat().st_size:,} bytes).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
