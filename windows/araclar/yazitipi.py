#!/usr/bin/env python3
"""Makes the small fonts in windows/yazitipi from the full ones. Needs fonttools.
yazitipi.py MATERIAL_SYMBOLS.ttf INTER.ttc JETBRAINS_MONO.ttf      makes them
yazitipi.py --denetle                                              checks that every icon is there"""
import re
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTCollection, TTFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "windows/yazitipi"
LATIN = [*range(0x20, 0x250), *range(0x2000, 0x2070), *range(0x20A0, 0x20C0), *range(0x2190, 0x2200), *range(0x2200, 0x2270), *range(0x2500, 0x2600), 0x2713, 0x2717]


def words():
    text = "".join(p.read_text("utf-8") for p in ROOT.rglob("*.qml") if "windows" not in p.parts)
    return set(re.findall(r'"([a-z][a-z0-9_]+)"', text))


def ligatures(font):
    cmap = {g: chr(c) for c, g in font.getBestCmap().items()}
    for lookup in font["GSUB"].table.LookupList.Lookup:
        for sub in lookup.SubTable:
            sub = getattr(sub, "ExtSubTable", sub)
            for first, rest in getattr(sub, "ligatures", {}).items():
                for lig in rest:
                    yield "".join(cmap.get(g, "?") for g in [first, *lig.Component]), sub, first, lig


def save(font, name, options=None, **what):
    options = options or subset.Options(layout_features=["*"], name_IDs=["*"], notdef_outline=True)
    s = subset.Subsetter(options)
    s.populate(**what)
    s.subset(font)
    font.save(OUT / name)
    print(name, (OUT / name).stat().st_size // 1024, "KB")


def make(symbols, inter, mono):
    OUT.mkdir(exist_ok=True)
    from fontTools.varLib import instancer
    font = instancer.instantiateVariableFont(TTFont(symbols), {"FILL": 0, "GRAD": 0, "opsz": 24, "wght": 400})
    want, glyphs = words(), set()
    for word, sub, first, lig in list(ligatures(font)):
        if word in want:
            glyphs.add(lig.LigGlyph)
        else:
            sub.ligatures[first].remove(lig)
    save(font, "MaterialSymbolsRounded.ttf", glyphs=glyphs, unicodes=[ord(c) for c in "abcdefghijklmnopqrstuvwxyz0123456789_ "])
    for face in TTCollection(inter).fonts:
        name = face["name"].getDebugName(4)
        if name in ("Inter Regular", "Inter Medium", "Inter SemiBold", "Inter Bold", "Inter Display Bold", "Inter Display SemiBold", "Inter", "Inter Display"):
            save(face, name.replace(" ", "") + ".ttf", unicodes=LATIN)
    save(TTFont(mono), "JetBrainsMono.ttf", unicodes=LATIN)


def check():
    have = {word for word, *_ in ligatures(TTFont(OUT / "MaterialSymbolsRounded.ttf"))}
    text = "".join(p.read_text("utf-8") for p in ROOT.rglob("*.qml") if "windows" not in p.parts)
    # where an icon is named for sure
    need = set(re.findall(r'(?:icon|symbol): "([a-z0-9_]+)"', text)) | set(re.findall(r'Icon \{[^}]*?\btext: "([a-z0-9_]+)"', text))
    missing = sorted(need - have)
    print(len(have), "icons,", len(need), "named; missing:", missing or "none")
    return bool(missing)


if __name__ == "__main__":
    sys.exit(check() if sys.argv[1:] == ["--denetle"] else make(*sys.argv[1:]))
