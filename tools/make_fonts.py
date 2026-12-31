"""Cuts the UI fonts down to the characters the game uses.

  python tools/make_fonts.py [folder with NotoSansSC-VF.ttf and NotoSansJP-VF.ttf] [--names]

--names also rebuilds the two fonts for player names, and needs NotoSansKR-VF.ttf (or NotoSansKR[wght].ttf
from Google Fonts, renamed) in the same folder.
--rare rebuilds only the two for rare characters and emoji, from NotoSansSC-Bold.ttf and NotoEmoji-Bold.ttf
(Google Fonts, weight 700). They hold whatever the fonts above do not, so run it after those have changed.

Needs fonttools and brotli. Run it again whenever i18n/*.json changes.
"""
import json, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "C:/Windows/Fonts"
OUT = os.path.join(ROOT, "game", "fonts")
LATIN = set(range(0x20, 0x7F)) | set(range(0xA0, 0x180)) | {0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x2190, 0x2191, 0x2192, 0x2193, 0x25A1, 0x25B3, 0x25CB, 0xD7, 0x2122}
KANA = set(range(0x3040, 0x3100))
CJKP = set(range(0x3000, 0x3020)) | set(range(0xFF01, 0xFF5F))
PICKER = {ord(c) for c in "简体中文日本語"}


def used(lang):
    p = os.path.join(ROOT, "game", "i18n", lang + ".json")
    return {ord(c) for v in json.load(open(p, encoding="utf-8")).values() for c in v} if os.path.exists(p) else set()


def cut(src, chars, name, out, weight, flavor=None):
    f = TTFont(os.path.join(SRC, src))
    f["cmap"].tables = [t for t in f["cmap"].tables if t.format != 14]      # other shapes of the same character, which newer releases have for hundreds of them. Nothing here asks for one
    o = subset.Options(); o.layout_features = ["kern", "ccmp", "locl"]; o.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]; o.notdef_outline = True; o.hinting = False; o.drop_tables += ["vhea", "vmtx", "VORG", "BASE", "VVAR", "STAT"]
    s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(f)
    if "fvar" in f: f = instancer.instantiateVariableFont(f, {"wght": weight})
    for r in f["name"].names:
        if r.nameID in (1, 3, 4, 6): r.string = name.replace(" ", "") if r.nameID == 6 else name
    f["hhea"].ascent, f["hhea"].descent = 1000, -200      # newer releases of Noto have taller lines, which would move every text on the screen
    f.flavor = flavor
    path = os.path.join(OUT, out); f.save(path)
    print(f"{out:14} {len(f.getBestCmap()):6} characters {os.path.getsize(path) / 1024:8.0f} KB")


def rare():
    # the last resort, downloaded only when somebody types one of these. Rare names, Cantonese, traditional characters and symbols; then emoji
    web = os.path.join(ROOT, "web-extra"); have = set(range(0x20)) | set(range(0xAC00, 0xD7B0))
    for p in [os.path.join(OUT, f"ui_{k}.ttf") for k in ("latin", "sc", "jp")] + [os.path.join(web, n) for n in ("names.woff2", "names_kr.woff2")]: have |= set(TTFont(p).getBestCmap())
    for src, name, out in (("NotoSansSC-Bold.ttf", "PAWA Names Rare", "names_rare.woff2"), ("NotoEmoji-Bold.ttf", "PAWA Names Emoji", "names_emoji.woff2")):
        chars = set(TTFont(os.path.join(SRC, src)).getBestCmap()) - have; have |= chars
        cut(src, chars, name, os.path.join("..", "..", "web-extra", out), 700, "woff2")


if "--rare" in sys.argv: rare(); sys.exit()
zh, ja = used("zh"), used("ja")
os.makedirs(OUT, exist_ok=True)
cut("NotoSansSC-VF.ttf", LATIN, "PAWA UI Latin", "ui_latin.ttf", (400, 900))
cut("NotoSansSC-VF.ttf", (zh | CJKP | PICKER) - LATIN, "PAWA UI SC", "ui_sc.ttf", (400, 900))
cut("NotoSansJP-VF.ttf", (ja | KANA | CJKP | PICKER) - LATIN, "PAWA UI JP", "ui_jp.ttf", (400, 900))
if "--names" in sys.argv or not os.path.exists(os.path.join(ROOT, "web-extra", "names.woff2")):
    # everything a player might type into the name box; downloaded only when somebody does
    wide = set()
    for hi in range(0x81, 0xFF):
        for lo in range(0x40, 0xFF):
            for enc in ("gb2312", "shift_jis"):
                try: c = bytes((hi, lo)).decode(enc)
                except UnicodeDecodeError: continue
                if len(c) == 1 and (enc == "gb2312" or hi < 0x99): wide.add(ord(c))
    for hi in range(0xA4, 0xC7):      # the common half of traditional Chinese
        for lo in range(0x40, 0xFF):
            try: wide.add(ord(bytes((hi, lo)).decode("big5")))
            except (UnicodeDecodeError, TypeError): pass
    wide |= set(range(0x370, 0x530)) | set(range(0x1E00, 0x1F00))      # Greek, Cyrillic, Vietnamese
    os.makedirs(os.path.join(ROOT, "web-extra"), exist_ok=True)
    cut("NotoSansSC-VF.ttf", wide | KANA, "PAWA Names", os.path.join("..", "..", "web-extra", "names.woff2"), 700, "woff2")
    hangul = set(range(0x1100, 0x1200)) | set(range(0x3130, 0x3190))
    for hi in range(0xB0, 0xC9):
        for lo in range(0xA1, 0xFF): hangul.add(ord(bytes((hi, lo)).decode("euc-kr")))
    cut("NotoSansKR-VF.ttf", hangul, "PAWA Names KR", os.path.join("..", "..", "web-extra", "names_kr.woff2"), 700, "woff2")
