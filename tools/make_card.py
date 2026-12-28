"""Puts together the picture shown when somebody shares the link: web-extra/card.jpg, 1200 x 630.

  python tools/make_card.py

The power editor with its damage, a boss fight and a night in the city, from the screenshots in web-extra, with the logo of
game/web/shell.html and the font of the game. Needs Pillow. Run it again when one of those pictures changes.
"""
import math, os, re
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXTRA = os.path.join(ROOT, "web-extra")
W, H = 1200, 630
INK = (16, 13, 30)
SUN = (255, 210, 63)
PINK = (255, 61, 129)
HEAD = ["Program your own", "superpowers."]
SUB = "Take down eleven bosses with up to five friends."
PILL = "Free \u00b7 no download \u00b7 up to 6 players"
SMALL = "Everyone woke up with powers.   pawa.dev"


def font(size, weight):
    f = ImageFont.truetype(os.path.join(ROOT, "game", "fonts", "ui_latin.ttf"), size)
    f.set_variation_by_axes([weight])
    return f


def logo(scale):
    """The logo of the loading screen, drawn from its own paths: H, V, L and M only, in layers of fill and round stroke."""
    svg = open(os.path.join(ROOT, "game", "web", "shell.html"), encoding="utf-8").read()
    box = [float(v) for v in re.search(r'id="logo"[^>]*viewBox="([^"]+)"', svg).group(1).split()]
    group = re.search(r'<g transform="translate\(([-\d.]+) ([-\d.]+)\) skewX\(([-\d.]+)\)">(.*?)</g>', svg, re.S)
    gx, gy, skew = float(group.group(1)), float(group.group(2)), math.tan(math.radians(float(group.group(3))))
    out = Image.new("RGBA", (int(box[2] * scale), int(box[3] * scale)), (0, 0, 0, 0))
    for m in re.finditer(r'<path transform="translate\(([-\d.]+) ([-\d.]+)\) rotate\(([-\d.]+)\) scale\(([-\d.]+)\)" d="([^"]+)" fill="(#\w+)"[^>]*stroke-width="([\d.]+)"', group.group(4)):
        tx, ty, rot, sc, d, col, sw = float(m[1]), float(m[2]), math.radians(float(m[3])), float(m[4]), m[5], m[6], float(m[7])

        def at(x, y):
            x, y = x * sc, y * sc
            x, y = x * math.cos(rot) - y * math.sin(rot) + tx, x * math.sin(rot) + y * math.cos(rot) + ty
            return ((x + skew * y + gx) * scale, (y + gy) * scale)
        rings, x, y = [], 0.0, 0.0
        for op, args in re.findall(r"([MHVLZ])([^MHVLZ]*)", d):
            n = [float(v) for v in args.replace(",", " ").split()]
            if op == "M": x, y = n; rings.append([(x, y)])
            elif op == "H": x = n[0]; rings[-1].append((x, y))
            elif op == "V": y = n[0]; rings[-1].append((x, y))
            elif op == "L": x, y = n; rings[-1].append((x, y))
        mask = Image.new("L", out.size, 0); g = ImageDraw.Draw(mask)
        for i, r in enumerate(rings): g.polygon([at(*p) for p in r], fill=255 if i == 0 else 0)
        w = sw * sc * scale
        for r in rings:
            pts = [at(*p) for p in r] + [at(*r[0])]
            g.line(pts, fill=255, width=max(int(round(w)), 1))
            for p in pts: g.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=255)
        out.paste(Image.new("RGBA", out.size, col), (0, 0), mask)
    return out


def shot(name, crop, size, tilt=0.0, edge=(255, 255, 255)):
    """A piece of a screenshot as a card with a border and a shadow."""
    im = Image.open(os.path.join(EXTRA, name)).convert("RGB").crop(crop).resize(size, Image.LANCZOS)
    b = 6; card = Image.new("RGBA", (size[0] + b * 2, size[1] + b * 2), edge + (255,)); card.paste(im, (b, b))
    round_ = Image.new("L", card.size, 0); ImageDraw.Draw(round_).rounded_rectangle([0, 0, card.size[0] - 1, card.size[1] - 1], 16, fill=255); card.putalpha(round_)
    card = card.rotate(tilt, Image.BICUBIC, expand=True)
    shade = Image.new("RGBA", (card.size[0] + 40, card.size[1] + 40), (0, 0, 0, 0)); shade.paste((0, 0, 0, 150), (20, 26), card.split()[3]); shade = shade.filter(ImageFilter.GaussianBlur(12))
    shade.alpha_composite(card, (20, 20)); return shade


def main():
    bg = Image.open(os.path.join(EXTRA, "boss.jpg")).convert("RGB").crop((200, 110, 1060, 540)).resize((1260, 630), Image.LANCZOS)      # without the bars along the edges
    card = Image.new("RGBA", (W, H), INK + (255,)); card.paste(bg, (W - 1260 + 200, 0))
    fade = Image.new("RGBA", (W, H)); px = fade.load()
    for x in range(W):
        a = int(255 * max(0.0, min(1.0, (760 - x) / 460.0)) ** 0.8)
        for y in range(H): px[x, y] = INK + (a,)
    card.alpha_composite(fade)
    card.alpha_composite(shot("city.jpg", (300, 140, 1000, 560), (250, 150), 4, PINK), (906, 10))
    card.alpha_composite(shot("powers.jpg", (816, 40, 1272, 236), (444, 191), -2, SUN), (690, 372))

    g = ImageDraw.Draw(card)
    lg = logo(0.62); card.alpha_composite(lg, (34, 52))
    y = 52 + lg.size[1] + 8
    for line in HEAD:
        g.text((58, y), line, font=font(64, 900), fill=(255, 255, 255), stroke_width=3, stroke_fill=INK); y += 70
    g.text((60, y + 10), SUB, font=font(27, 650), fill=(236, 232, 250), stroke_width=2, stroke_fill=INK)
    f = font(28, 800); w = g.textlength(PILL, font=f); top = y + 70
    g.rounded_rectangle([58, top, 58 + w + 44, top + 54], 27, fill=SUN, outline=INK, width=3); g.text((58 + 22, top + 11), PILL, font=f, fill=INK)
    g.text((60, H - 62), SMALL, font=font(22, 600), fill=(185, 180, 210))
    card.convert("RGB").save(os.path.join(EXTRA, "card.jpg"), quality=90, optimize=True)
    print("web-extra/card.jpg", card.size)


if __name__ == "__main__":
    main()
