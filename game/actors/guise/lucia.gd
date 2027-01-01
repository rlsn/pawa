extends Guise
## LUCIA. Always the same girl: a chestnut bob, one lock that will not stay down, and a badge with her name on it. With every promotion she loses some of it, a
## letter of her name too, and then she comes back. 1 the intern, 2 the team lead, 3 the director, 4 the vice president, 5 herself.

const HAIR := Color("8a5230"); const CREAM := Color("f6e6c8"); const MINT := Color("6fc9a4"); const CORAL := Color("e0503f"); const COFFEE := Color("7a4a2c"); const PAPER := Color("fffaf0")

func wear() -> void:
	skin = Color("ffe2c8"); skull(); call({"2": "_lead", "3": "_director", "4": "_vice", "5": "_herself"}.get(form, "_intern"))
func _bob(c := HAIR) -> void:
	hair(c, {"low": 0.0, "side": 0.02, "high": 0.14, "fringe": [[-0.1, 0.22], [0.14, 0.14]]}); var h: Mk = m.head; spike(h, Vector3(0.02, 0.46, 0.0), Vector3(0.5, 0, -0.3), 0.06, 0.24, c)
	for s in [-1.0, 1.0]: h.box(Vector3(s * 0.26, 0.04, 0.05), Vector3(0.07, 0.1, 0.3), c.darkened(0.08))      # it flips outwards
func _badge(name: String, strap: Color) -> void:
	var b: Mk = m.body; for s in [-1.0, 1.0]: b.at(Vector3(s * 0.07, 0.48, -0.2), Vector3(0, 0, -s * 0.35)); b.box(Vector3.ZERO, Vector3(0.03, 0.28, 0.02), strap)
	b.at(); b.box(Vector3(0, 0.28, -0.205), Vector3(0.24, 0.14, 0.02), PAPER); word(b, name, Vector3(0, 0.28, -0.218), 0.0115, INK)
static func cup(k: Mk, y: float, c: Color) -> void: k.cyl(Vector3(0, y + 0.07, 0), 0.065, 0.09, 0.14, PAPER, 7); k.cyl(Vector3(0, y + 0.07, 0), 0.08, 0.09, 0.06, c, 7)
func _intern() -> void:
	## Everybody's coffee.
	eye = Color("9a5210"); glow = Color("ffc04a"); high = 2.6; var coat := Color("d69a3c"); eyes({"tall": 0.13}); brows(HAIR.darkened(0.3), 0.3, 0.32); _bob(); torso(CREAM, CREAM); var b: Mk = m.body; for s in [-1.0, 1.0]: b.box(Vector3(s * 0.21, 0.26, 0), Vector3(0.2, 0.68, 0.42), coat)
	b.box(Vector3(0, 0.3, 0.17), Vector3(0.56, 0.6, 0.06), coat); skirt(0.06, 0.34, 0.26, 0.4, CREAM, COFFEE); _badge("LUCIA", MINT); arms(coat, coat, coat.darkened(0.2), skin, 1.25, 1.2); leg("l", Color("4a3a5c"), MINT, COFFEE, INK); leg("r", Color("4a3a5c"), CORAL, COFFEE, INK)
	var k := Mk.new(); for i in 6: k.at(Vector3(sin(i * 1.9) * 0.025, 0, 0)); cup(k, i * 0.145, [CORAL, MINT, COFFEE][i % 3])
	beat("cups", k, Vector3(0.1, 0.2, 0.32), "body", {"by": 0.03, "hz": 4.0, "run": 2.0}); b.box(Vector3(0.1, 0.18, 0.3), Vector3(0.22, 0.05, 0.22), COFFEE)
func _lead() -> void:
	## One team, one printer, and a whiteboard to explain it on.
	eye = Color("2f8444"); glow = Color("8aef9a"); high = 2.5; var mint := Color("58b48c"); var navy := Color("37426a"); eyes({"tall": 0.12}); brows(HAIR.darkened(0.3), 0.12, 0.32); _bob(); var h: Mk = m.head; h.ball(Vector3(0, 0.5, 0.18), Vector3(0.11, 0.1, 0.11), HAIR.darkened(0.1), 7, 5); h.box(Vector3(-0.26, 0.22, 0.02), Vector3(0.07, 0.16, 0.16), navy); h.box(Vector3(-0.2, 0.09, -0.15), Vector3(0.03, 0.03, 0.24), navy)
	torso(mint, navy, 0.92); var b: Mk = m.body; b.box(Vector3(0, 0.45, -0.165), Vector3(0.18, 0.32, 0.03), PAPER); b.box(Vector3(0, 0.45, -0.183), Vector3(0.06, 0.3, 0.02), CORAL); tails(mint.darkened(0.08), 0.18, 0.6); _badge("LUCI", Color("4a86d8")); arms(mint, mint.darkened(0.08), PAPER, skin, 1.1); m.armr.box(Vector3(0, -0.2, 0), Vector3(0.2, 0.11, 0.21), CORAL); legs(navy, navy, MINT, PAPER)
	var k := Mk.new(); k.box(Vector3.ZERO, Vector3(0.84, 0.6, 0.03), Color("8e98b0")); k.box(Vector3(0, 0, 0.005), Vector3(0.78, 0.54, 0.035), PAPER); k.box(Vector3(-0.14, 0.14, 0.02), Vector3(0.36, 0.035, 0.02), CORAL); k.box(Vector3(-0.1, 0.02, 0.02), Vector3(0.44, 0.035, 0.02), Color("4a86d8")); word(k, "C?", Vector3(0.18, -0.12, 0.025), 0.03, navy, Vector3.ZERO); hang("board", k, Vector3(0, 0.3, 0.27), "body", {"free": 0.02, "lift": 0.2})
func _director() -> void:
	## Please book a slot.
	eye = Color("b02a3c"); glow = Color("ff6a6a"); high = 2.5; var red := Color("b83a4c"); var wine := Color("571c34"); var gold := Color("e0a93a"); eyes({"tall": 0.09, "tilt": 0.1}); brows(HAIR.darkened(0.4), -0.2, 0.32); glasses(gold); hair(HAIR.darkened(0.15), {"low": 0.16, "side": 0.14, "fringe": [[0.08, 0.28]]}); var h: Mk = m.head; h.box(Vector3(0, 0.44, 0.27), Vector3(0.12, 0.12, 0.08), gold)
	var t := Mk.new(); t.box(Vector3(0, -0.26, 0), Vector3(0.18, 0.56, 0.13), HAIR.darkened(0.15), 0.8); hang("tail", t, Vector3(0, 0.44, 0.34), "head", {"free": 0.05}); torso(red, wine, 0.9); var b: Mk = m.body; b.box(Vector3(0, 0.45, -0.165), Vector3(0.16, 0.32, 0.03), PAPER); tails(red.darkened(0.1), 0.24, 0.62); buttons(gold, 2, 0.13, 0.34, 0.14); b.box(Vector3(0, 0.38, -0.2), Vector3(0.12, 0.12, 0.02), gold); word(b, "L", Vector3(0, 0.38, -0.213), 0.018, wine)
	for s in [-1.0, 1.0]: b.box(Vector3(s * 0.34, 0.61, 0), Vector3(0.26, 0.09, 0.4), wine)
	var c := Mk.new(); c.box(Vector3(0, -0.5, 0), Vector3(0.84, 1.0, 0.05), wine, 0.75); c.box(Vector3(0, -1.0, 0), Vector3(0.86, 0.05, 0.06), gold); hang("cape", c, Vector3(0, 0.6, 0.23), "body", {"lift": 0.8, "free": 0.03}); arms(red, red.darkened(0.08), gold, skin); legs(wine, wine, red, gold)
func _vice() -> void:
	## Kind regards. A clock for a halo, and one white lock.
	eye = Color("4a6ab4"); glow = Color("a8c8ff"); high = 2.85; var silver := Color("a4b0d0"); var slate := Color("47506f"); var dark := Color("2c3044"); eyes({"tall": 0.08, "tilt": 0.05}); brows(HAIR.darkened(0.5), -0.05, 0.3); hair(HAIR.darkened(0.3), {"low": -0.42, "side": -0.2, "fringe": [[-0.1, 0.22]]}); var h: Mk = m.head; h.box(Vector3(0.14, 0.12, -0.215), Vector3(0.09, 0.62, 0.05), Color("eef2ff"))
	var k := Mk.new(); k.at(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)); k.torus(Vector3.ZERO, 0.42, 0.02, silver, 16, 4); k.at(); for i in 12: var a := i * TAU / 12.0; k.at(Vector3(sin(a), cos(a), 0) * 0.42, Vector3(0, 0, -a)); k.box(Vector3.ZERO, Vector3(0.04, 0.13 if i % 3 == 0 else 0.07, 0.05), G() if i % 3 == 0 else slate)
	float_("clock", k, Vector3(0, 0.42, 0.3), "head", {"bob": 0.02, "hz": 1.4})
	torso(dark, dark, 0.92); var b: Mk = m.body; for s in [-1.0, 1.0]: b.box(Vector3(s * 0.2, 0.3, 0), Vector3(0.18, 0.62, 0.4), silver); b.box(Vector3(s * 0.36, 0.61, 0), Vector3(0.32, 0.09, 0.42), silver.lightened(0.2), 0.8)
	b.box(Vector3(0, 0.3, 0.18), Vector3(0.56, 0.6, 0.05), silver); b.box(Vector3(0, 0.38, -0.18), Vector3(0.1, 0.13, 0.02), PAPER); b.box(Vector3(0, 0.07, 0), Vector3(0.6, 0.06, 0.42), slate); for s in [-1.0, 1.0]: var t := Mk.new(); t.box(Vector3(0, -0.34, 0), Vector3(0.3, 0.68, 0.3), silver, 0.85); hang("coat" + ("l" if s < 0 else "r"), t, Vector3(s * 0.19, 0.08, 0.1), "body", {"lift": 0.8, "free": 0.02})
	arms(silver, silver.darkened(0.08), slate, dark, 1.1); legs(dark, dark, PAPER, slate)
func _herself() -> void:
	## Off the clock, with a flower in her hair.
	eye = Color("9a5210"); glow = Color("ffc04a"); high = 2.55; var knit := Color("e07c96"); eyes({"tall": 0.13}); _bob(); var h: Mk = m.head; flower(h, Vector3(0.22, 0.42, -0.17), 0.12, PAPER, GOLD, Vector3(0, -0.6, 0)); torso(knit, knit.darkened(0.15), 0.94, 0.58); var b: Mk = m.body; b.box(Vector3(0, 0.62, 0), Vector3(0.42, 0.1, 0.38), knit.darkened(0.12)); b.box(Vector3(0, 0.1, 0), Vector3(0.62, 0.08, 0.4), CREAM)
	skirt(0.06, 0.34, 0.27, 0.4, CREAM); _badge("LUCIA", GOLD); arms(knit, knit, CREAM, skin, 1.25, 1.2); leg("l", Color("4a3a5c"), MINT, PAPER, MINT); leg("r", Color("4a3a5c"), CORAL, PAPER, CORAL)
	b.box(Vector3(0, 0.3, 0.29), Vector3(0.42, 0.44, 0.2), Color("c48d36")); b.box(Vector3(0, 0.22, 0.4), Vector3(0.28, 0.2, 0.05), COFFEE)
