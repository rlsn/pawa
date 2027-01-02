"""Collects every player-facing string and checks each translation against it.

  python tools/i18n_check.py          report problems (exit code 1 if any)
  python tools/i18n_check.py --list   print the English strings
"""
import json, os, re, sys
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game")
read = lambda p: open(os.path.join(ROOT, p), encoding="utf-8").read()
STR = r'"((?:[^"\\]|\\.)*)"'
keys = {}
def add(s, src):
    s = s.replace("\\n", "\n").replace('\\"', '"')
    if re.search(r"[A-Za-z]", s): keys.setdefault(s, src)

for d in ("core", "core/tales", "ui", "world", "actors", "actors/cast", "combat", "."):
    for f in sorted(os.listdir(os.path.join(ROOT, d))):
        if not f.endswith(".gd"): continue
        t = read(f"{d}/{f}")
        for m in re.finditer(r"Loc\.[tf]\(" + STR, t): add(m[1], f)
        for m in re.finditer(r"Loc\.t\([^\n]*?" + STR + r" if [^\n]*? else " + STR, t): add(m[1], f); add(m[2], f)
        for m in re.finditer(r'"toastx", \[' + STR, t): add(m[1], f)
        for m in re.finditer(r"progress(?:\.call)?\([\d.]+, " + STR, t): add(m[1], f)
        for m in re.finditer(r"_label\([^\n]*?, " + STR + r", [\d.]+", t): add(m[1], f)
        for m in re.finditer(r"_drop\((?:" + STR + r" if online else )?" + STR, t): [add(x, f) for x in m.groups() if x]
        for m in re.finditer(r"lab\.call\(" + STR, t): add(m[1], f)
        for m in re.finditer(r'"toastx", \[\{(.*?)\}\[type\]', t): [add(x, f) for x in re.findall(r'": ' + STR, m[1])]
        for m in re.finditer(r'"toastx", \[' + STR + r" if [^\n]*? else " + STR, t): add(m[2], f)
mods = read("core/mods.gd")
for m in re.finditer(r"_add\(" + STR + ", " + STR + r", \w+, \d+, -?\d+, " + STR + "(.*)", mods):
    add(m[2], "module"); add(m[3], "module")
for name in ("TYPE_NAME", "RARITY_NAME", "ELEM_NAME", "POT_NOUN"): [add(x, name) for x in re.findall(STR, re.search(name + r" := [\[{](.*?)[\]}]", mods)[1])]
for x in re.findall(r'"n": ' + STR, mods) + re.findall(r'"t": ' + STR, mods) + re.findall(r'"d": ' + STR, mods) + re.findall(r'"name": ' + STR, mods): add(x, "potential") if "%" != x[:1] else None
add("Chaotic", "potential"); keys.pop("%s %s", None)
for x in re.findall(r'"\d{3}": \[' + STR, read("core/bets.gd")): add(x, "spell")
game = read("core/game.gd")
for m in re.finditer(r'\["([A-Z][^"]*)", ' + STR + ", [{C]", game): add(m[1], "perk/drink"); add(m[2], "perk/drink")
for x in re.findall(r"\[KEY_\w+, " + STR, re.search(r"const KEYS := \{(.*?)\n\n", game, re.S)[1]): add(x, "key")
geo = read("world/geo.gd")
for x in re.findall(STR, re.search(r"HINT := \[(.*?)\]\n", read("world/realms.gd"))[1]) + re.findall(STR, " ".join(re.findall(r'\["", ("(?:Log out|LOG OUT)[^\]]*)\]', read("world/pois.gd")))): add(x, "hidden place")
for n in ("BIOME_NAME", "BIOME_SUB"): [add(x, "place") for x in re.findall(STR, re.search(n + r" := \[(.*?)\]", geo)[1])]
for x in re.findall(r'"n": ' + STR, geo): add(x, "place")
for n in ("BOSS_NAME", "BOSS_SUB"): [add(x, "boss") for x in re.findall(r'": ' + STR, re.search(n + r" := \{(.*?)\}", geo)[1])]
for x in re.findall(r'"n": ' + STR, read("actors/enemy_db.gd")): add(x, "monster")
for f, n in (("enemy_db", "NOTES"), ("enemy_db", "HABIT"), ("boss_db", "NOTES")):
    for x in re.findall(r'": ' + STR, re.search(n + r" := \{(.*?)\n\}", read(f"actors/{f}.gd"), re.S)[1]): add(x, "museum")
emo = read("actors/emote.gd")
for x in re.findall(r'\["\w+", ' + STR + r"\]", re.search(r"const LIST := (.*)", emo)[1]) + re.findall(STR, re.search(r"const SAY := \{(.*?)\}", emo, re.S)[1]) + re.findall(r'": ' + STR, re.search(r"const ANSWER := \{(.*?)\}", emo, re.S)[1]): add(x, "emote")
fe = re.search(r"const LIST := \[(.*?)\]\]\]", read("core/feats.gd"), re.S)[1]
for q in re.findall(r'\["\w+", ' + STR + ", " + STR + r", \d+", fe): add(q[0], "feat"); add(q[1], "feat")
day = read("core/daily.gd")
for x in sum(map(list, re.findall(r'": \[' + STR + ", " + STR, day)), []) + re.findall(STR, " ".join(re.findall(r"const (?:SORRY|BYE) := (.*)", day))): add(x, "daily")
for x in re.findall(r'"sign": ' + STR, read("world/extras.gd")): add(x, "sign")
for x in re.findall(r'": \[' + STR, re.search(r"const KINDS := (.*)", read("ui/map_ui.gd"))[1]): add(x, "map")
prizes = read("core/awards.gd")
for m in re.finditer(r'": \[' + STR + ", " + STR + r', "\w+", [\d.]+', prizes): add(m[1], "prize"); add(m[2], "prize")
for x in re.findall(STR, re.search(r"const PLAIN := (.*)", prizes)[1])[:2]: add(x, "prize")
mus = read("ui/museum_ui.gd")
for x in re.findall(r'\["\w+", ' + STR + r"\]", re.search(r"TABS := (.*)", mus)[1]) + ["World bosses"]: add(x, "museum")
for x in re.findall(STR, re.search(r"Loc\.t\((\[.*?\])\[m\.type\]", mus)[1]): add(x, "museum")
for x in re.findall(r'": ' + STR, re.search(r"Loc\.t\((\{.*?\})\[id\]", mus)[1]): add(x, "museum")
hud = read("ui/hud.gd")
for x in re.findall(r'": \[' + STR + ", " + STR, re.search(r"const AILS := (.*)", hud)[1]): add(x[0], "hud"); add(x[1], "hud")
for x in re.findall(r'": \[' + STR, re.search(r"const TROUBLE := (.*)", hud)[1]): add(x, "hud")
add("Targets", "tab"); add("Leave the practice room", "menu")
for x in sum(map(list, re.findall(r'": \[' + STR + ", " + STR, re.search(r"const TEXT := \{(.*?)\]\}", read("world/goals.gd"), re.S)[1])), []): add(x, "goal")
pois = read("world/pois.gd")
for x in re.findall(STR, re.search(r"var ads := \[(.*?)\]\n", pois)[1]): add(x, "billboard")
for x in re.findall(r'\["([^"]+)", Color', re.search(r"const CHEST := (.*)", pois)[1]): add(x, "chest")
for x in re.findall(r'": ' + STR, re.search(r"var ANGER := \{(.*?)\}", read("actors/boss.gd"))[1]): add(x, "boss")
for f in sorted(os.listdir(os.path.join(ROOT, "core/tales"))):      # what the cast says, see Tale
    if not f.endswith(".gd"): continue
    t = read("core/tales/" + f); part = lambda n: (re.search(r"\nconst " + n + r" := \{(.*?)\n\}", t, re.S) or re.search(r"\nconst " + n + r" := \{(.*)\}", t) or [0, ""])[1]
    for x in re.findall(r'\["\w+", ' + STR + r"\]", part("SCENES")): add(x, f)
    for x in re.findall(r'"(?:n|title|sub|hint|anger)": ' + STR, t) + re.findall(r'": ' + STR, part("PLACE")): add(x, f)
    for x in re.findall(STR, re.sub(r'"\w+": ', "", part("BARKS"))): add(x, f)
for f in sorted(os.listdir(os.path.join(ROOT, "actors/cast"))):
    if f.endswith(".gd"): [add(x, f) for q in re.findall(r"cards = \{(.*?)\}", read("actors/cast/" + f), re.S) for x in re.findall(r'": ' + STR, q)]
for d in ("core/tales", "actors/cast"):      # and whatever else they say in tables of their own: anything that reads like words
    for f in sorted(os.listdir(os.path.join(ROOT, d))):
        if not f.endswith(".gd"): continue
        t = re.sub(r'("(?:[^"\\\n]|\\.)*")|#[^\n]*', lambda m: m[1] or "", read(f"{d}/{f}"))
        for x in re.findall(STR, t):
            if x not in ("ABCDEF", "RE: ") and "%" not in x and (" " in x.strip() or re.match(r"[A-Z][a-z']|[A-Z]{2,}[.!?]|[A-Z][a-z]*[.!?]$", x)): add(x, f)
for x in re.findall(STR, re.search(r"TIPS := \[(.*?)\]\n", read("ui/load_ui.gd"), re.S)[1]): add(x, "tip")
for x in re.findall(r'\["\w+", "([^"]+)", \[', read("ui/hud.gd")): add(x, "first steps")
for f in sorted(os.listdir(os.path.join(ROOT, "actors/cast"))):      # what is written on their things stays as it is, like on a shop sign
    if f.endswith(".gd"): [keys.pop(x, None) for x in re.findall(r"Guise\.word\(\w+, " + STR, read(f"actors/cast/{f}"))]
for x in sum(map(list, re.findall(r'": \[' + STR + ", " + STR, re.search(r"const K := \{(.*?)\n\}", read("actors/ploy.gd"), re.S)[1])), []): add(x, "set piece")
card = read("actors/spellcard.gd")
for x in re.findall(r'": ' + STR, re.search(r"const NAME := \{(.*?)\n\}", card, re.S)[1]) + re.findall(r"const OWN := " + STR, card) + re.findall(r"Spellcard\.title\(b\.type\), " + STR, read("actors/ploy.gd")): add(x, "spell card")
for x in sum(map(list, re.findall(r'": \[' + STR + ", " + STR, re.search(r"const K := \{(.*?)\n\}", read("actors/curse.gd"), re.S)[1])), []): add(x, "ailment")
lady = read("actors/lady.gd")
for x in re.findall(r'": \[' + STR + r", \[", re.search(r"const CARDS := \{(.*?)\n\}", lady, re.S)[1]) + re.findall(STR, re.search(r"const ACT_NAME := (.*)", lady)[1]): add(x, "lady")
for x in sum(map(list, re.findall(r'": \[' + STR + ", " + STR, re.search(r"const ACTS := \{(.*?)\n\}", read("actors/opus.gd"), re.S)[1])), []): add(x, "lady")
her = read("core/tales/claude.gd")      # what you may wish for, what she cannot finish, and what everybody says to her in the end
for n in ("NOS", "WISHES", "TOKENS"): [add(x, "her last page") for x in re.findall(STR, re.sub(r'"\w+":', "", re.search(r"const " + n + r" := [\[{](.*?)\n[\]}]\n", her, re.S)[1]))]
menu = read("ui/menu_ui.gd")
for x in re.findall(r'\["\w+", (?:"Continue" if old else )?"([^"]+)", (?:Loc|"")', menu): add(x, "menu")
for x in re.findall(STR, re.search(r"PAGES := \[(.*?)\]", menu)[1]): add(x, "settings")
for x in re.findall(r'\["\w+", ' + STR + r", (?:Color|Kit)", read("ui/reticle.gd")): add(x, "crosshair")
for x in ["Continue", "New game", "Save this world", "Quit", "Save and quit"]: add(x, "menu")
for x in ["saves", "join"]: keys.pop(x, None)      # names of pages, caught by the pattern above
for x in re.findall(r'": \[' + STR, re.search(r"const KIND := \{(.*?)\}", read("ui/over_ui.gd"), re.S)[1]): add(x, "ticket")
b = read("ui/build_ui.gd")
for x in re.findall(STR, re.search(r"TABS := \[(.*?)\]", b)[1]): add(x, "tab")
for x in re.findall(r'\["([A-Z][a-z ]+)", ', b): add(x, "stat")
for x in re.findall(r'\["([A-Z][a-z ]+)", (?:str|Kit\.num)', read("ui/over_ui.gd")): add(x, "stat")
for x in ["Yuzu", "Biscuit", "Turnip", "Mango", "Pixel", "Noodle"]: add(x, "guest name")
for x in re.findall(r'"shop": ' + STR, geo) + ["PAWA-MART FLAGSHIP", "City Plaza", "North Terminal"]: add(x, "place")
look = read("actors/look.gd")
for x in re.findall(STR, re.search(r"NAMES := \[(.*?)\]\]", look, re.S)[1]): add(x, "look")
lu = read("ui/look_ui.gd")
for x in re.findall(STR, re.search(r"TABS := \[(.*?)\]", lu)[1]) + re.findall(r'\["(\w[^"]*)", (?:-1|Look)', lu): add(x, "look")
db = read("actors/enemy_db.gd")
for x in re.findall(r'": ' + STR, re.search(r"TRAIT := \{(.*?)\n\}", db, re.S)[1]): add(x, "museum")
for x in ["Room does not exist. Check the code, or host a new one", "The server is full", "That room is full", "N", "E", "S", "W"]: add(x, "net")
why = read("core/why.gd"); table = lambda n, t: re.search(r"const " + n + r" := [\[{](.*?)\n?[\]}]\n", t, re.S)[1]
for x in re.findall(r'": \["\w*", ' + STR, table("SAYS", why)): add(x, "reason")
for a, b2 in re.findall(r'\["\w+", ' + STR + ", " + STR + r"\]", table("RULES", why)): add(a, "rule"); add(b2, "rule")
for n in ("TAGS", "LOADS"): [add(x, n) for x in re.findall(r'": ' + STR, table(n, why))]
wu = read("ui/why_ui.gd")
for x in re.findall(r"TRIG_\w+: " + STR, read("ui/build_ui.gd")): add(x, "trigger")
for x in re.findall(STR, table("VERDICT", wu)) + re.findall(r'\["([A-Z][^"]*)", "?[%s]', wu): add(x, "verdict")
for x in re.findall(r'": ' + STR, table("GAP", read("ui/hud.gd"))): add(x, "practice")
add("Nothing hurts you: on", "practice"); add("Nothing hurts you: off", "practice"); add("Remove all targets", "practice")
for n, s, d in re.findall(r'\{"n": ' + STR + r'(?:, "s": ' + STR + r')?, "d": ' + STR, read("world/weather.gd")): [add(x, "weather") for x in (n, s, d) if x]
for x in sum(re.findall(r'\[' + STR + ", " + STR + r"\],", re.search(r"RULES := \[(.*?)\n\]", read("core/asc.gd"), re.S)[1]), ()): add(x, "ascension")
fl = read("core/floors.gd")
for n in ("RULES", "GIFTS", "SEALS"): [add(x, "floor") for q in re.findall(r'": \[' + STR + ", " + STR, re.search(r"const " + n + r" := \{(.*?)\n\}", fl, re.S)[1]) for x in q]
for x in ["In many places", "Only in one place"] + re.findall(r'\["\w+", ' + STR + r", [01]\.0\]", mus): add(x, "museum")
for x in ["Wrong password", "Too many wrong passwords. Wait a minute", "That room runs another version of the game. Reload the page and try again", "Too many rooms from your network. Close one first", "The room server is being updated. Try again in a few minutes"]: add(x, "net")
gd = read("core/guide.gd")
for x in re.findall(STR, re.search(r"LEVELS := \[(.*?)\]", gd)[1]) + re.findall(r'"[ntd]": ' + STR, gd): add(x, "guide")
inner = re.compile(r"[a-z][a-z0-9_]*(\.[a-z0-9_]+)?$")      # names of scenes, places and themes, which nobody reads
for f in os.listdir(os.path.join(ROOT, "core/tales")): [keys.pop(k) for k in [k for k, v in keys.items() if v == f and inner.match(k)]]
for junk in ("{0} {1}",): pass

if "--list" in sys.argv:
    for k, v in keys.items(): print(f"{v:14} {json.dumps(k, ensure_ascii=False)}")
    print(len(keys)); sys.exit()
bad = 0
for lang in ("zh", "ja"):
    d = json.load(open(os.path.join(ROOT, "i18n", lang + ".json"), encoding="utf-8"))
    for k, src in keys.items():
        if k not in d: print(f"{lang}: missing [{src}] {k!r}"); bad += 1
        elif sorted(re.findall(r"\{\d\}", k)) != sorted(re.findall(r"\{\d\}", d[k])): print(f"{lang}: placeholders differ: {k!r}"); bad += 1
    for k in d:
        if k not in keys and re.search(r'[A-Za-z]', re.sub(r'\{\d\}', '', k)): print(f"{lang}: unused {k!r}")
print(f"{len(keys)} strings, {bad} problems"); sys.exit(bad > 0)
