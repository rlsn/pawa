class_name Look
## What a player wears. A look is a short list of numbers, one per slot, so it is cheap to save and to send:
## outfit, hair, hat, face, back, skin, hair colour, trousers, glow, the colour of what is on the back. The main colour lives apart, in Game.color,
## because it is also your colour on the map. All zeros is the outfit everyone woke up in.
enum { OUTFIT, HAIR, HAT, FACE, BACK, SKIN, HAIR_COL, LEGS, GLOW, BACK_COL }
const SLOTS := 10
const NAMES := [
	["Hoodie", "Puffer jacket", "Suit and tie", "Overalls", "Team jersey", "Robe", "Dress", "Knight's armour", "Spacesuit", "Raincoat", "Dinosaur"],
	["Spikes", "Buzz cut", "Bob", "Long", "Ponytail", "Bun", "Afro", "Mohawk", "Twin tails", "Curls", "Side part", "Bald"],
	["Headphones", "No hat", "Cap", "Beanie", "Straw hat", "Top hat", "Crown", "Cat ears", "Halo", "Traffic cone", "Chef's hat", "Horned helmet", "Party hat", "Flower", "Tombstone", "Goose", "Candle", "TV aerial", "Drink helmet", "Bird's nest", "Rubbish bin", "Propeller hat"],
	["Nothing on", "Round glasses", "Sunglasses", "Visor", "Eye patch", "Face mask", "Moustache", "Full beard", "Clown nose", "Monocle", "Plasters"],
	["Backpack", "Nothing", "Cape", "Wings", "Guitar", "Jetpack", "Big sword", "Turtle shell", "Balloon", "Duck float", "Kick me sign", "Piggy bank"]]
const COLORS := {
	SKIN: ["f0c8a4", "ffe0c8", "d9a27a", "b57a50", "8a5636", "5c3825", "8fd46a", "7ab8f0", "c9a0f0", "c9d1e0"],
	HAIR_COL: ["2a2238", "15141a", "4a2f20", "8a5a30", "d9a441", "f4e3b0", "c8442e", "ff6fc8", "39d98a", "2ec8e8", "8a6ae0", "f4f7ff"],
	LEGS: ["343a52", "1d1f2a", "5b7bb0", "6b4a34", "c9b48a", "e8ecf4", "8a2f3c", "3f6b4a", "ff6fc8", "ffc93d"],
	GLOW: ["9ff4ff", "ffffff", "ffe45c", "8dff7a", "ff7ac0", "ff5a4a", "b48aff", "ff9a3d"],
	BACK_COL: ["00000000", "ffc93d", "f4f7ff", "b8c2d0", "1d1f2a", "d8344a", "ff8a3d", "39d98a", "2ec8e8", "4d7dff", "8a6ae0", "ff6fc8"]}      # the first one is no paint: it looks as it was made
const COVERS := [2, 3, 4, 5, 10, 11, 14, 15, 16, 17, 18, 19, 20, 21]        # hats that sit where the top of the hair would be

static func size(slot: int) -> int: return NAMES[slot].size() if slot < SKIN else COLORS[slot].size()
static func fix(a) -> Array:
	## Whatever came from a save or another player, made safe.
	var out := []; for i in SLOTS: out.append(clampi(int(a[i]), 0, size(i) - 1) if a is Array and i < a.size() and (a[i] is float or a[i] is int) else 0)
	return out
static func random(mine := false) -> Array:
	## Strangers wear nothing that has to be earned. You may get what you have, see Feats.
	var out := []; for i in SLOTS: out.append(range(size(i)).filter(func(k): return Feats.of(i, k).is_empty() or mine and not Feats.locked(i, k)).pick_random())
	if randf() < 0.75: out[SKIN] = randi() % 6      # mostly human
	if randf() < 0.5: out[BACK_COL] = 0
	return out
static func col(l: Array, slot: int) -> Color: return Color(COLORS[slot][l[slot]])
static func hero(color: int, look: Array) -> Rig:
	var l := fix(look); var r := Rig.new(); r.look = l
	return r.build("hero", Game.HERO_COLORS[posmod(color, Game.HERO_COLORS.size())], col(l, LEGS), col(l, SKIN), col(l, GLOW))

static func of(p: Node3D) -> Rig:
	## Somebody who looks exactly like this player.
	return hero(p.color, p.look) if p is Puppet else hero(Game.color, Game.look)

const W := Color("f2f4fa")
const INK := Color("2b2f42")
const STEEL := Color("b8c2d0")
const GOLD := Color("ffc93d")

static func dress(rig: Rig, top: Color, bot: Color, skin: Color) -> void:
	var l: Array = rig.look; var hair := col(l, HAIR_COL); var fit: int = l[OUTFIT]
	var g := Rig.G(); var dark := top.darkened(0.18); var pale := top.get_luminance() > 0.75; var trim := INK if pale else Color.WHITE
	# what the outfit does to the limbs: sleeve, forearm, thigh, shin, shoe, sleeve width
	var sleeve := top; var fore := top.darkened(0.08); var thigh := bot; var shin := bot.darkened(0.08); var shoe := Color("f4f4f8"); var puff := 1.0
	var m := Mk.new()
	match fit:
		0, 1, 4, 9: m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), top, 0.86); m.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.16, 0.31), bot)
	match fit:
		0:
			m.box(Vector3(0, 0.60, 0.05), Vector3(0.46, 0.14, 0.42), dark); m.box(Vector3(0, 0.36, -0.175), Vector3(0.05, 0.34, 0.02), trim); m.box(Vector3(0, 0.13, -0.17), Vector3(0.34, 0.16, 0.03), top.darkened(0.12))
		1:
			for i in 3: m.box(Vector3(0, 0.08 + i * 0.2, 0), Vector3(0.66 - i * 0.02, 0.17, 0.46), top if i % 2 == 0 else top.lightened(0.12), 0.94)
			m.box(Vector3(0, 0.63, 0.02), Vector3(0.44, 0.14, 0.42), top.darkened(0.12)); m.box(Vector3(0, 0.3, -0.235), Vector3(0.04, 0.58, 0.02), trim); puff = 1.32
		2:
			var suit := top.darkened(0.5); m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), suit, 0.9); m.box(Vector3(0, -0.03, 0), Vector3(0.54, 0.16, 0.36), suit)
			m.box(Vector3(0, 0.40, -0.165), Vector3(0.2, 0.42, 0.02), Color.WHITE); m.box(Vector3(0, 0.36, -0.18), Vector3(0.07, 0.42, 0.02), top)
			for s in [-1, 1]: m.at(Vector3(s * 0.12, 0.42, -0.178), Vector3(0, 0, s * 0.24)); m.box(Vector3.ZERO, Vector3(0.09, 0.4, 0.03), suit.lightened(0.12)); m.at()
			m.box(Vector3(-0.17, 0.42, -0.19), Vector3(0.09, 0.05, 0.02), top); sleeve = suit; fore = suit.darkened(0.1); shoe = Color("1d1a24")
		3:
			var shirt := Color("f4f1ea") if not pale else Color("ff5a5f"); m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), shirt, 0.86); m.box(Vector3(0, 0.04, 0), Vector3(0.58, 0.3, 0.38), top); m.box(Vector3(0, 0.32, -0.17), Vector3(0.36, 0.3, 0.04), top)
			for s in [-1, 1]: m.box(Vector3(s * 0.15, 0.5, 0), Vector3(0.08, 0.26, 0.37), dark); m.box(Vector3(s * 0.15, 0.43, -0.195), Vector3(0.07, 0.07, 0.02), GOLD)
			m.box(Vector3(0, 0.33, -0.195), Vector3(0.18, 0.13, 0.02), dark); sleeve = shirt; fore = skin; thigh = top; shin = top.darkened(0.08); shoe = Color("8a5a3c")
		4:
			for s in [-1, 1]: m.box(Vector3(s * 0.245, 0.3, 0), Vector3(0.05, 0.6, 0.345), trim)
			for z in [-0.178, 0.178]: m.box(Vector3(-0.09, 0.32, z), Vector3(0.05, 0.28, 0.02), trim); m.box(Vector3(0.08, 0.44, z), Vector3(0.16, 0.05, 0.02), trim); m.box(Vector3(0.13 * signf(-z), 0.32, z), Vector3(0.05, 0.28, 0.02), trim)
			m.box(Vector3(0, 0.61, 0), Vector3(0.36, 0.05, 0.31), trim); fore = skin; thigh = top; shin = skin; m.box(Vector3(0, -0.02, 0), Vector3(0.5, 0.17, 0.33), top)
		5:
			m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), top, 0.88); m.box(Vector3(0, -0.2, 0), Vector3(0.66, 0.44, 0.5), top, 0.8); m.box(Vector3(0, 0.08, 0), Vector3(0.58, 0.15, 0.39), INK if not pale else Color("d8344a")); m.box(Vector3(0, 0.1, 0.24), Vector3(0.26, 0.24, 0.1), INK.lightened(0.15))
			for s in [-1, 1]: m.at(Vector3(s * 0.08, 0.4, -0.175), Vector3(0, 0, s * 0.42)); m.box(Vector3.ZERO, Vector3(0.08, 0.46, 0.03), W); m.at()
			sleeve = top; fore = top; puff = 1.4; thigh = bot; shoe = Color("6b4a34")
		6:
			m.box(Vector3(0, 0.34, 0), Vector3(0.48, 0.54, 0.31), top, 0.98); m.cyl(Vector3(0, -0.1, 0), 0.5, 0.25, 0.4, top, 10); m.cyl(Vector3(0, -0.27, 0), 0.52, 0.49, 0.07, trim, 10); m.box(Vector3(0, 0.1, 0), Vector3(0.5, 0.09, 0.34), trim); m.box(Vector3(0, 0.58, -0.02), Vector3(0.34, 0.06, 0.34), trim)
			for s in [-1, 1]: m.at(Vector3(s * 0.12, 0.12, 0.2), Vector3(0, 0, s * 0.3)); m.box(Vector3.ZERO, Vector3(0.2, 0.14, 0.05), trim); m.at()
			sleeve = top; fore = skin; puff = 1.12; shoe = top.darkened(0.25)
		7:
			m.box(Vector3(0, 0.34, 0), Vector3(0.60, 0.54, 0.40), STEEL, 0.92); m.box(Vector3(0, 0.34, -0.2), Vector3(0.09, 0.5, 0.05), STEEL.lightened(0.3)); m.box(Vector3(0, 0.03, 0), Vector3(0.56, 0.12, 0.40), Color("6b4a34")); m.box(Vector3(0, 0.03, -0.205), Vector3(0.12, 0.1, 0.02), GOLD)
			m.box(Vector3(0, -0.17, -0.17), Vector3(0.24, 0.32, 0.03), top); m.box(Vector3(0, -0.17, 0.17), Vector3(0.24, 0.32, 0.03), top); m.box(Vector3(0, 0.62, 0), Vector3(0.40, 0.08, 0.36), STEEL.darkened(0.2)); m.box(Vector3(0, -0.04, 0), Vector3(0.48, 0.14, 0.31), bot)
			for s in [-1, 1]: m.ball(Vector3(s * 0.36, 0.6, 0), Vector3(0.19, 0.14, 0.2), top, 8, 4)
			sleeve = STEEL.darkened(0.25); fore = STEEL; shin = STEEL; shoe = STEEL.darkened(0.3)
		8:
			m.box(Vector3(0, 0.30, 0), Vector3(0.62, 0.64, 0.42), W, 0.9); m.box(Vector3(0, -0.03, 0), Vector3(0.54, 0.16, 0.38), Color("cdd4e2")); m.box(Vector3(0, 0.28, -0.22), Vector3(0.34, 0.2, 0.05), Color("8f99ad")); m.box(Vector3(-0.08, 0.31, -0.25), Vector3(0.12, 0.06, 0.02), g); m.box(Vector3(0.09, 0.31, -0.25), Vector3(0.06, 0.06, 0.02), Color("ff5a4a")); m.box(Vector3(0.09, 0.23, -0.25), Vector3(0.06, 0.05, 0.02), GOLD)
			m.torus(Vector3(0, 0.64, 0), 0.22, 0.055, top, 12, 5); m.box(Vector3(0, 0.08, 0), Vector3(0.63, 0.06, 0.43), top); sleeve = W; fore = W; thigh = W; shin = W; puff = 1.22; shoe = Color("8f99ad")
		9:
			m.box(Vector3(0, -0.12, 0), Vector3(0.68, 0.36, 0.48), top, 0.82); m.box(Vector3(0, 0.62, 0.06), Vector3(0.5, 0.16, 0.44), dark); m.box(Vector3(0, 0.2, -0.19), Vector3(0.05, 0.84, 0.04), dark)
			for i in 4: m.box(Vector3(0.06, 0.5 - i * 0.18, -0.2 - (0.03 if i == 3 else 0.0)), Vector3(0.05, 0.05, 0.03), GOLD if not pale else INK)
			puff = 1.15; shoe = GOLD if not pale else Color("ff5a5f"); shin = shoe
		10:
			m.box(Vector3(0, 0.28, 0), Vector3(0.62, 0.7, 0.44), top, 0.8); m.box(Vector3(0, 0.24, -0.2), Vector3(0.36, 0.52, 0.05), top.lightened(0.45), 0.8)
			for i in 4: m.box(Vector3(0, -0.02 - i * 0.05, 0.28 + i * 0.14), Vector3(0.34 - i * 0.075, 0.3 - i * 0.06, 0.17), top)
			for i in 3: m.at(Vector3(0, 0.52 - i * 0.19, 0.22 + i * 0.015), Vector3(PI * 0.4, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.0, 0.18, trim if pale else GOLD, 4)
			m.at(); thigh = top; shin = top.darkened(0.08); shoe = top.darkened(0.25); puff = 1.1
	var paint := col(l, BACK_COL); _back_flat(m, l[BACK], top, paint, g, {1: 0.235, 5: 0.215, 7: 0.205, 8: 0.215, 9: 0.23, 10: 0.33}.get(fit, 0.215))
	var body := rig._p("body", m, Vector3(0, 0.88, 0)); _back_moving(rig, body, l[BACK], top, trim, paint)
	_hat_moving(rig, rig._p("head", _head(l, top, skin, hair, trim, fit == 10), Vector3(0, 0.64, 0), body), l[HAT])
	for s in [-1, 1]:
		var n := "l" if s < 0 else "r"
		var a := Mk.new(); a.box(Vector3(0, -0.17, 0), Vector3(0.17 * puff, 0.36, 0.18 * puff), sleeve, 1.1)
		if fit == 6: a.ball(Vector3(0, -0.03, 0), Vector3(0.15, 0.13, 0.15), top, 7, 4)
		if fit == 4: a.box(Vector3(0, -0.3, 0), Vector3(0.2, 0.06, 0.21), trim)
		var up := rig._p("arm" + n, a, Vector3(s * 0.365, 0.54, 0), body)
		var f := Mk.new(); f.box(Vector3(0, -0.13, 0), Vector3(0.15 * (puff if fore != skin else 1.0), 0.26, 0.16 * (puff if fore != skin else 1.0)), fore); f.box(Vector3(0, -0.32, 0), Vector3(0.15, 0.14, 0.17), g); f.box(Vector3(0, -0.24, 0), Vector3(0.18, 0.05, 0.2) * (Vector3(puff, 1, puff) if fore != skin else Vector3.ONE), top if fit == 8 else W)
		rig._p("fore" + n, f, Vector3(0, -0.34, 0), up)
		var t := Mk.new(); t.box(Vector3(0, -0.2, 0), Vector3(0.21, 0.42, 0.23), thigh)
		var th := rig._p("leg" + n, t, Vector3(s * 0.135, 0.88, 0))
		var sh := Mk.new(); sh.box(Vector3(0, -0.18, 0), Vector3(0.18, 0.36, 0.2), shin); sh.box(Vector3(0, -0.40, -0.05), Vector3(0.21, 0.13, 0.35), shoe); sh.box(Vector3(0, -0.455, -0.05), Vector3(0.22, 0.04, 0.37), g)
		if fit == 7: sh.box(Vector3(0, 0.0, -0.1), Vector3(0.2, 0.14, 0.08), STEEL.lightened(0.2))
		if fit == 4: sh.box(Vector3(0, -0.24, 0), Vector3(0.19, 0.16, 0.21), trim)
		rig._p("shin" + n, sh, Vector3(0, -0.41, 0), th)

const FONT := {"C": "111100100100111", "E": "111100111100111", "I": "111010010010111", "K": "101101110101101", "M": "101111111101101", "P": "111101111100100", "R": "111101110101101"}
static func _word(m: Mk, w: String, at: Vector3, px: float, col: Color, turn := Vector3.ZERO) -> void:
	## Letters out of small blocks, three by five, to be read from where +z of the turned word points.
	var b := Basis.from_euler(turn)
	for i in w.length():
		for k in 15: if FONT[w[i]][k] == "1": m.at(at + b * Vector3((i * 4 + k % 3 - (w.length() * 4 - 2) * 0.5) * px, (2 - k / 3) * px, 0), turn); m.box(Vector3.ZERO, Vector3(px, px, 0.012), col)
	m.at()

static func _rod(m: Mk, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	m.xf = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5); m.cyl(Vector3.ZERO, r, r, a.distance_to(b), col, 5); m.at()

static func _or(paint: Color, c: Color) -> Color: return paint if paint.a > 0.0 else c
static func _back_flat(m: Mk, id: int, top: Color, paint: Color, g: Color, deep: float) -> void:
	## deep: how far the outfit sticks out behind. paint goes on the main part of the thing, see BACK_COL.
	match id:
		9:
			var duck := _or(paint, Color("ffd23f")); m.torus(Vector3(0, 0.05, 0), 0.43, 0.13, duck, 16, 7); m.ball(Vector3(0, 0.30, -0.52), Vector3(0.15, 0.16, 0.15), duck, 9, 6); m.box(Vector3(0, 0.27, -0.70), Vector3(0.13, 0.05, 0.12), Color("ff8a3d")); m.at(Vector3(0, 0.17, 0.58), Vector3(0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.0, 0.2, duck, 5); m.at()
			for s in [-1, 1]: m.ball(Vector3(s * 0.085, 0.35, -0.63), Vector3.ONE * 0.032, INK, 6, 4)
		10:
			var t := Vector3(0, 0, 0.09); m.at(Vector3(0, 0.32, deep), t); m.box(Vector3.ZERO, Vector3(0.46, 0.36, 0.02), _or(paint, Color.WHITE)); m.box(Vector3(0, 0.18, 0.008), Vector3(0.14, 0.07, 0.02), Color("f0dca0")); m.at()
			_word(m, "KICK", Vector3(0, 0.39, deep + 0.013), 0.026, Color("d8344a"), t); _word(m, "ME", Vector3(0, 0.235, deep + 0.013), 0.026, Color("d8344a"), t)
		11:
			var pig := _or(paint, Color("ff9ac0")); var z := deep + 0.19; m.ball(Vector3(0, 0.30, z), Vector3(0.27, 0.22, 0.24), pig, 10, 7); m.at(Vector3(0, 0.29, z + 0.24), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.10, 0.09, 0.08, pig.darkened(0.12), 9); m.at()
			for s in [-1, 1]: m.box(Vector3(s * 0.035, 0.29, z + 0.285), Vector3(0.025, 0.045, 0.01), INK); m.ball(Vector3(s * 0.12, 0.38, z + 0.18), Vector3.ONE * 0.03, INK, 6, 4); m.at(Vector3(s * 0.15, 0.49, z + 0.06), Vector3(0.2, 0, -s * 0.4)); m.cyl(Vector3.ZERO, 0.07, 0.0, 0.14, pig.darkened(0.08), 4); m.at(); for q in [-0.1, 0.1]: m.cyl(Vector3(s * 0.13, 0.08, z + q), 0.045, 0.05, 0.12, pig.darkened(0.12), 6)
			m.at(Vector3(0, 0.56, z - 0.03), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.09, 0.03, GOLD, 12); m.at()
		0: m.box(Vector3(0, 0.30, 0.27), Vector3(0.42, 0.5, 0.2), _or(paint, INK), 0.9); m.box(Vector3(0, 0.38, 0.38), Vector3(0.24, 0.14, 0.04), g)
		4:
			var wood := _or(paint, Color("d8792f")); m.at(Vector3(0.02, 0.3, 0.29), Vector3(0, 0, 0.7)); m.cyl(Vector3.ZERO, 0, 0, 0, wood); m.at(Vector3(-0.1, 0.12, 0.29), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.25, 0.25, 0.12, wood, 10); m.at(Vector3(0.06, 0.3, 0.29), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.19, 0.19, 0.12, wood, 10); m.at(Vector3(-0.06, 0.17, 0.35), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.08, 0.03, INK, 9)
			m.at(Vector3(0.28, 0.58, 0.32), Vector3(0, 0, -0.72)); m.box(Vector3.ZERO, Vector3(0.07, 0.72, 0.06), Color("5a3a2a")); m.box(Vector3(0, 0.42, 0), Vector3(0.14, 0.18, 0.05), INK); m.at()
		5:
			for s in [-1, 1]: m.cyl(Vector3(s * 0.14, 0.3, 0.3), 0.12, 0.12, 0.5, _or(paint, STEEL), 9); m.cyl(Vector3(s * 0.14, 0.61, 0.3), 0.12, 0.02, 0.14, top, 9); m.cyl(Vector3(s * 0.14, 0.0, 0.3), 0.12, 0.07, 0.1, INK, 9); m.cyl(Vector3(s * 0.14, -0.09, 0.3), 0.0, 0.08, 0.14, g, 7)
			m.box(Vector3(0, 0.34, 0.27), Vector3(0.14, 0.12, 0.14), INK)
		6:
			m.at(Vector3(0, 0.3, 0.26), Vector3(0, 0, 0.62)); m.box(Vector3(0, -0.24, 0), Vector3(0.2, 1.1, 0.05), _or(paint, STEEL), 1.0); m.box(Vector3(0, -0.24, 0), Vector3(0.05, 1.0, 0.07), _or(paint, STEEL).lightened(0.4)); m.box(Vector3(0, 0.36, 0), Vector3(0.42, 0.08, 0.1), GOLD); m.box(Vector3(0, 0.52, 0), Vector3(0.07, 0.26, 0.07), Color("5a3a2a")); m.ball(Vector3(0, 0.67, 0), Vector3.ONE * 0.06, top, 6, 4); m.at()
		7:
			m.ball(Vector3(0, 0.28, 0.2), Vector3(0.36, 0.42, 0.24), _or(paint, Color("4f8a3c")), 8, 6); m.torus(Vector3(0, 0.28, 0.0), 0.0, 0.0, W, 3, 3); m.at(Vector3(0, 0.28, 0.2), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.4, 0.38, 0.1, Color("e8d9a0"), 10); m.at()
			for q in [[0, 0.3], [0.17, 0.42], [-0.17, 0.42], [0.17, 0.16], [-0.17, 0.16], [0, 0.52], [0, 0.07]]: m.ball(Vector3(q[0], q[1], 0.385 - Vector2(q[0], q[1] - 0.28).length() * 0.36), Vector3(0.075, 0.075, 0.05), paint.lightened(0.3) if paint.a > 0.0 else Color("7ab85a"), 6, 4)

static func _back_moving(rig: Rig, body: Node3D, id: int, top: Color, trim: Color, paint: Color) -> void:
	var main := _or(paint, top)
	match id:
		2:
			var c := Mk.new(); c.box(Vector3(0, -0.26, 0), Vector3(0.56, 0.52, 0.035), main, 0.86); rig._p("cape", c, Vector3(0, 0.60, 0.22), body)
			var d := Mk.new(); d.box(Vector3(0, -0.24, 0), Vector3(0.70, 0.48, 0.035), main.darkened(0.08), 0.8); d.box(Vector3(0, -0.46, 0), Vector3(0.71, 0.05, 0.04), trim); rig._p("cape2", d, Vector3(0, -0.5, 0), rig.parts.cape)
			var k := Mk.new(); k.box(Vector3.ZERO, Vector3(0.5, 0.08, 0.42), GOLD); rig._p("clasp", k, Vector3(0, 0.60, 0.02), body)
		3:
			for s in [-1, 1]:
				var w := Mk.new()
				for i in 5: w.at(Vector3(s * (0.10 + i * 0.13), 0.12 - i * 0.055, 0.02 * i), Vector3(0, 0, s * (0.32 + i * 0.17))); w.box(Vector3(0, -0.12, 0), Vector3(0.15, 0.62 - i * 0.075, 0.04), _or(paint, W) if i % 2 == 0 else paint.lightened(0.35) if paint.a > 0.0 else top.lightened(0.55), 0.7)
				rig._p("feather" + ("l" if s < 0 else "r"), w, Vector3(s * 0.08, 0.42, 0.2), body)
		8:
			var b := Mk.new(); b.box(Vector3(0, 0.75, 0), Vector3(0.018, 1.5, 0.018), W); b.ball(Vector3(0, 1.75, 0), Vector3(0.3, 0.36, 0.3), main, 12, 8); b.cyl(Vector3(0, 1.38, 0), 0.06, 0.0, 0.07, main.darkened(0.2), 6); b.ball(Vector3(-0.12, 1.86, -0.17), Vector3(0.07, 0.1, 0.05), Color.WHITE, 6, 4); rig._p("balloon", b, Vector3(0.12, 0.46, 0.2), body)

static func _hat_moving(rig: Rig, head: Node3D, id: int) -> void:
	match id:
		16: var f := Mk.new(); f.ball(Vector3(0, 0.09, 0), Vector3(0.065, 0.12, 0.065), Color("ff8a3d"), 7, 5); f.ball(Vector3(0, 0.07, -0.03), Vector3(0.04, 0.07, 0.045), Color("ffe45c"), 6, 4); rig._p("flame", f, Vector3(0, 0.84, 0.02), head)
		21:
			var r := Mk.new(); r.ball(Vector3.ZERO, Vector3.ONE * 0.05, GOLD, 6, 4)
			for s in [-1, 1]: r.at(Vector3(s * 0.2, 0, 0), Vector3(s * 0.35, 0, 0)); r.box(Vector3.ZERO, Vector3(0.36, 0.02, 0.11), Color("ff5a5f") if s < 0 else Color("4d9dff"))
			rig._p("rotor", r, Vector3(0, 0.76, 0.01), head)

static func _head(l: Array, top: Color, skin: Color, hair: Color, trim: Color, dino: bool) -> Mk:
	var h := Mk.new(); var g := Rig.G(); var hat: int = l[HAT]; var under := hat in COVERS or dino; var dk := hair.darkened(0.12)
	h.box(Vector3(0, 0.22, 0), Vector3(0.40, 0.42, 0.40), skin, 0.94)
	# hair. "under" keeps only what a hat would leave showing
	var crown := func(hh := 0.16) -> void: h.box(Vector3(0, 0.33 + hh * 0.5, 0.03), Vector3(0.46, hh, 0.46), hair, 0.86)
	var nape := func(low: float, d := 0.1) -> void: h.box(Vector3(0, (0.42 + low) * 0.5, 0.19 + (d - 0.1) * 0.5), Vector3(0.45, 0.42 - low, d), hair)
	match l[HAIR]:
		0:
			nape.call(0.12); if not under or hat == 2: crown.call()
			if not under:
				for q in [[-0.14, 0.52, -0.1, 0.3], [0.05, 0.55, -0.04, -0.2], [0.15, 0.5, 0.1, -0.5], [-0.05, 0.53, 0.14, 0.5]]: h.at(Vector3(q[0], q[1], q[2]), Vector3(-0.5, 0, q[3])); h.cyl(Vector3.ZERO, 0.1, 0.0, 0.26, hair, 4); h.at()
		1: h.box(Vector3(0, 0.39, 0.03), Vector3(0.415, 0.1, 0.40), hair.lerp(skin, 0.3), 0.92); h.box(Vector3(0, 0.3, 0.19), Vector3(0.40, 0.2, 0.04), hair.lerp(skin, 0.3))
		2:
			crown.call(0.13); nape.call(0.02, 0.12); for s in [-1, 1]: h.box(Vector3(s * 0.215, 0.2, 0.05), Vector3(0.07, 0.36, 0.34), hair)
			h.box(Vector3(0, 0.375, -0.2), Vector3(0.42, 0.09, 0.05), dk)
		3:
			crown.call(0.13); h.box(Vector3(0, 0.08, 0.215), Vector3(0.44, 0.72, 0.11), hair, 1.06); for s in [-1, 1]: h.box(Vector3(s * 0.215, 0.12, 0.08), Vector3(0.07, 0.52, 0.26), hair)
			h.box(Vector3(-0.09, 0.38, -0.2), Vector3(0.26, 0.08, 0.05), dk)
		4:
			crown.call(0.13); nape.call(0.2); h.ball(Vector3(0, 0.38, 0.27), Vector3(0.07, 0.07, 0.07), trim, 6, 4); h.at(Vector3(0, 0.17, 0.35), Vector3(-0.25, 0, 0)); h.box(Vector3.ZERO, Vector3(0.15, 0.46, 0.13), hair, 1.3); h.at(); h.box(Vector3(0.08, 0.38, -0.2), Vector3(0.28, 0.08, 0.05), dk)
		5: 
			crown.call(0.12); nape.call(0.2); h.ball(Vector3(0, 0.40 if under else 0.55, 0.27 if under else 0.12), Vector3(0.14, 0.13, 0.14), dk, 8, 5)
		6:
			if under: for s in [-1, 1]: h.ball(Vector3(s * 0.24, 0.24, 0.05), Vector3(0.13, 0.17, 0.2), hair, 7, 5, 0.08)
			else: h.ball(Vector3(0, 0.42, 0.07), Vector3(0.40, 0.34, 0.34), hair, 10, 7, 0.06)
			h.ball(Vector3(0, 0.26, 0.2), Vector3(0.32, 0.25, 0.16), hair, 8, 5, 0.06)
		7:
			h.box(Vector3(0, 0.36, 0.03), Vector3(0.41, 0.1, 0.41), hair.lerp(skin, 0.55), 0.9)
			for i in 6: if not under or i > 3: h.at(Vector3(0, 0.5 - maxf(i - 3, 0) * 0.13, -0.16 + minf(i, 3.6) * 0.1), Vector3(0.1 + maxf(i - 2, 0) * 0.35, 0, 0)); h.box(Vector3.ZERO, Vector3(0.07, 0.26, 0.12), hair if i % 2 == 0 else dk, 0.7); h.at()
		8:
			crown.call(0.13); nape.call(0.2); h.box(Vector3(0, 0.375, -0.2), Vector3(0.40, 0.08, 0.05), dk)
			for s in [-1, 1]: h.ball(Vector3(s * 0.25, 0.34, 0.08), Vector3.ONE * 0.065, trim, 6, 4); h.at(Vector3(s * 0.33, 0.1, 0.1), Vector3(0, 0, s * 0.22)); h.box(Vector3.ZERO, Vector3(0.13, 0.5, 0.13), hair, 1.25); h.at()
		9:
			var spots := [[0.2, 0.3, 0.05], [-0.2, 0.3, 0.05], [0.16, 0.2, 0.18], [-0.16, 0.2, 0.18], [0, 0.26, 0.23], [0, 0.12, 0.2]]
			if not under: spots += [[0.13, 0.46, -0.12], [-0.13, 0.46, -0.12], [0, 0.49, 0.0], [0.17, 0.44, 0.06], [-0.17, 0.44, 0.06], [0, 0.44, 0.17], [0, 0.45, -0.19]]
			for q in spots: h.ball(Vector3(q[0], q[1], q[2]), Vector3.ONE * 0.125, hair if q[0] >= 0.0 else dk, 7, 5)
		10:
			nape.call(0.14); crown.call(0.11); if not under: h.at(Vector3(-0.05, 0.47, -0.05), Vector3(0, 0, 0.16)); h.box(Vector3.ZERO, Vector3(0.40, 0.13, 0.44), hair, 0.8); h.at(); h.box(Vector3(-0.1, 0.40, -0.21), Vector3(0.24, 0.09, 0.06), dk)
	# face
	var face: int = l[FACE]
	if not face in [2, 3]:
		if face != 4: h.box(Vector3(-0.1, 0.22, -0.205), Vector3(0.08, 0.11, 0.02), g)
		h.box(Vector3(0.1, 0.22, -0.205), Vector3(0.08, 0.11, 0.02), g)
	match face:
		1, 9:
			for s in ([-1, 1] if face == 1 else [1]): h.at(Vector3(s * 0.1, 0.22, -0.225), Vector3(PI / 2, 0, 0)); h.torus(Vector3.ZERO, 0.085, 0.014, INK if face == 1 else GOLD, 12, 4); h.at()
			if face == 1: h.box(Vector3(0, 0.23, -0.225), Vector3(0.04, 0.02, 0.02), INK); for s in [-1, 1]: h.box(Vector3(s * 0.2, 0.23, -0.1), Vector3(0.015, 0.025, 0.25), INK)
			else: h.box(Vector3(0.17, 0.08, -0.215), Vector3(0.012, 0.24, 0.012), GOLD)
		2: for s in [-1, 1]: h.box(Vector3(s * 0.1, 0.22, -0.215), Vector3(0.17, 0.11, 0.035), Color("15141a"), 1.0); h.box(Vector3(s * 0.13, 0.25, -0.235), Vector3(0.05, 0.02, 0.01), Color("8d86c8")); h.box(Vector3(s * 0.2, 0.25, -0.08), Vector3(0.02, 0.03, 0.26), Color("15141a"))
		3: h.box(Vector3(0, 0.23, -0.2), Vector3(0.44, 0.16, 0.07), INK); h.box(Vector3(0, 0.23, -0.238), Vector3(0.38, 0.09, 0.02), g)
		4: h.box(Vector3(-0.1, 0.22, -0.215), Vector3(0.14, 0.14, 0.03), Color("15141a")); h.at(Vector3(0, 0.27, 0), Vector3(0, 0, -0.22)); h.box(Vector3.ZERO, Vector3(0.43, 0.03, 0.42), Color("15141a")); h.at()
		5: h.box(Vector3(0, 0.1, -0.02), Vector3(0.43, 0.17, 0.43), W if top.get_luminance() < 0.75 else INK); h.box(Vector3(0, 0.1, -0.24), Vector3(0.2, 0.02, 0.01), Color("c9d1e0"))
		6: for s in [-1, 1]: h.at(Vector3(s * 0.075, 0.115, -0.215), Vector3(0, 0, -s * 0.28)); h.box(Vector3.ZERO, Vector3(0.15, 0.055, 0.04), hair, 0.8); h.at()
		7:
			h.box(Vector3(0, 0.04, -0.1), Vector3(0.44, 0.18, 0.27), hair, 1.0); h.box(Vector3(0, -0.07, -0.13), Vector3(0.30, 0.12, 0.2), hair, 1.25); h.box(Vector3(0, 0.14, -0.215), Vector3(0.22, 0.05, 0.04), dk); for s in [-1, 1]: h.box(Vector3(s * 0.205, 0.2, -0.06), Vector3(0.04, 0.2, 0.12), hair)
		8: h.ball(Vector3(0, 0.15, -0.235), Vector3.ONE * 0.06, Color("ff3b3b"), 8, 6)
		10:
			for s in [-1, 1]: h.at(Vector3(0, 0.14, -0.213), Vector3(0, 0, s * 0.6)); h.box(Vector3.ZERO, Vector3(0.2, 0.06, 0.02 + s * 0.004), Color("f0b080")); h.at()
			h.at(Vector3(-0.12, 0.34, -0.21), Vector3(0, 0, 0.35)); h.box(Vector3.ZERO, Vector3(0.15, 0.055, 0.02), Color("ff9ac0")); h.at(); h.box(Vector3(0, 0.14, -0.222), Vector3(0.05, 0.05, 0.02), Color("fff2dc"))
	# hats
	if dino and hat in [0, 1, 6, 7, 8, 9, 12, 13, 14, 15, 16, 17]:       # the hood of the dinosaur, unless a real hat is on
		h.box(Vector3(0, 0.45, 0.02), Vector3(0.52, 0.16, 0.52), top, 0.85); h.box(Vector3(0, 0.22, 0.2), Vector3(0.50, 0.42, 0.14), top); h.box(Vector3(0, 0.42, -0.28), Vector3(0.40, 0.09, 0.16), top.lightened(0.1))
		for s in [-1, 1]: h.box(Vector3(s * 0.235, 0.22, 0.04), Vector3(0.05, 0.42, 0.36), top); h.ball(Vector3(s * 0.16, 0.54, -0.12), Vector3.ONE * 0.06, W, 6, 4); h.box(Vector3(s * 0.16, 0.55, -0.175), Vector3(0.04, 0.05, 0.02), INK)
		for i in 4: h.box(Vector3(-0.14 + i * 0.093, 0.365, -0.34), Vector3(0.04, 0.05, 0.03), W)
	match hat:
		0:
			for s in [-1, 1]: h.box(Vector3(s * 0.26, 0.22, 0.02), Vector3(0.08, 0.2, 0.2), W); h.box(Vector3(s * 0.305, 0.22, 0.02), Vector3(0.02, 0.1, 0.1), g); h.box(Vector3(s * 0.255, 0.38, 0.02), Vector3(0.05, 0.22, 0.08), W)
			h.box(Vector3(0, 0.51, 0.02), Vector3(0.54, 0.05, 0.1), W)
		2: h.box(Vector3(0, 0.45, 0.02), Vector3(0.47, 0.16, 0.47), top, 0.84); h.box(Vector3(0, 0.40, -0.31), Vector3(0.36, 0.035, 0.24), dkr(top)); h.box(Vector3(0, 0.46, -0.215), Vector3(0.13, 0.09, 0.03), trim); h.box(Vector3(0, 0.54, 0.02), Vector3(0.06, 0.03, 0.06), dkr(top))
		3: h.box(Vector3(0, 0.47, 0.01), Vector3(0.47, 0.22, 0.47), top, 0.7); h.box(Vector3(0, 0.385, 0.01), Vector3(0.485, 0.1, 0.485), top.lightened(0.25)); h.ball(Vector3(0, 0.63, 0.01), Vector3.ONE * 0.09, trim, 7, 5)
		4: h.cyl(Vector3(0, 0.42, 0), 0.46, 0.40, 0.05, Color("f0dca0"), 14); h.cyl(Vector3(0, 0.53, 0), 0.26, 0.20, 0.2, Color("f0dca0"), 12); h.cyl(Vector3(0, 0.465, 0), 0.268, 0.255, 0.07, top, 12)
		5: h.cyl(Vector3(0, 0.42, 0), 0.38, 0.38, 0.04, Color("1d1a28"), 14); h.cyl(Vector3(0, 0.66, 0), 0.24, 0.27, 0.46, Color("1d1a28"), 14); h.cyl(Vector3(0, 0.49, 0), 0.25, 0.25, 0.09, top, 14)
		6:
			h.cyl(Vector3(0, 0.51, 0), 0.25, 0.27, 0.10, GOLD, 10); for i in 5: var a := i * TAU / 5 - PI / 2; h.at(Vector3(cos(a) * 0.235, 0.61, sin(a) * 0.235)); h.cyl(Vector3.ZERO, 0.07, 0.0, 0.15, GOLD, 4); h.ball(Vector3(0, 0.08, 0), Vector3.ONE * 0.03, top, 5, 3)
			h.at(); h.box(Vector3(0, 0.51, -0.26), Vector3(0.07, 0.07, 0.03), g)
		7: for s in [-1, 1]: h.at(Vector3(s * 0.15, 0.53, 0.0), Vector3(-0.1, 0, -s * 0.22)); h.cyl(Vector3.ZERO, 0.11, 0.0, 0.24, hair, 4); h.cyl(Vector3(0, -0.02, -0.045), 0.065, 0.0, 0.15, Color("ff9ac0"), 4); h.at()
		8: h.torus(Vector3(0, 0.74, 0.02), 0.21, 0.03, g, 18, 6)
		9: h.box(Vector3(0, 0.50, 0.02), Vector3(0.44, 0.04, 0.44), Color("e8622a")); h.cyl(Vector3(0, 0.73, 0.02), 0.17, 0.04, 0.44, Color("ff7a33"), 10); h.cyl(Vector3(0, 0.68, 0.02), 0.142, 0.105, 0.11, W, 10)
		10: h.cyl(Vector3(0, 0.46, 0), 0.25, 0.25, 0.14, W, 12); h.ball(Vector3(0, 0.62, 0), Vector3(0.34, 0.16, 0.33), Color.WHITE, 9, 5, 0.05)
		11:
			h.ball(Vector3(0, 0.38, 0.0), Vector3(0.27, 0.24, 0.27), STEEL, 10, 6); h.cyl(Vector3(0, 0.39, 0), 0.275, 0.275, 0.07, GOLD, 10)
			for s in [-1, 1]: h.at(Vector3(s * 0.30, 0.46, 0), Vector3(0, 0, -s * 1.1)); h.cyl(Vector3.ZERO, 0.075, 0.05, 0.16, W, 6); h.at(Vector3(s * 0.40, 0.60, 0), Vector3(0, 0, -s * 0.25)); h.cyl(Vector3.ZERO, 0.055, 0.0, 0.26, W, 6); h.at()
		12: h.at(Vector3(0.05, 0.64, 0.02), Vector3(0, 0, -0.14)); h.cyl(Vector3.ZERO, 0.15, 0.0, 0.36, top, 10); h.ball(Vector3(0, 0.19, 0), Vector3.ONE * 0.06, GOLD, 6, 4); h.cyl(Vector3(0, -0.07, 0), 0.128, 0.10, 0.06, trim, 10); h.at()
		13: for i in 5: var a := i * TAU / 5; h.at(Vector3(0.235, 0.37 + sin(a) * 0.065, -0.09 + cos(a) * 0.065)); h.ball(Vector3.ZERO, Vector3(0.025, 0.05, 0.05), top if top.get_luminance() < 0.8 else Color("ff6fc8"), 6, 4); h.at(); h.ball(Vector3(0.26, 0.37, -0.09), Vector3.ONE * 0.035, GOLD, 6, 4)
		14:
			var st := Color("9aa3b5"); h.ball(Vector3(0, 0.45, 0.03), Vector3(0.27, 0.08, 0.2), Color("6f9a58"), 9, 5); h.box(Vector3(0, 0.70, 0.03), Vector3(0.38, 0.44, 0.12), st); h.at(Vector3(0, 0.92, 0.03), Vector3(PI / 2, 0, 0)); h.cyl(Vector3.ZERO, 0.19, 0.19, 0.12, st, 14); h.at()
			_word(h, "RIP", Vector3(0, 0.80, -0.035), 0.028, INK, Vector3(0, PI, 0)); h.box(Vector3(0, 0.66, -0.033), Vector3(0.24, 0.02, 0.012), INK); h.ball(Vector3(0.17, 0.52, -0.08), Vector3.ONE * 0.04, top, 6, 4)
		15:
			var orange := Color("ff9a2e"); h.ball(Vector3(0, 0.61, 0.06), Vector3(0.18, 0.15, 0.25), W, 9, 6); h.at(Vector3(0, 0.67, 0.31), Vector3(1.0, 0, 0)); h.cyl(Vector3.ZERO, 0.08, 0.0, 0.16, W, 5); h.at(); _rod(h, Vector3(0, 0.66, -0.12), Vector3(0, 0.98, -0.16), 0.055, W); h.ball(Vector3(0, 1.0, -0.18), Vector3(0.085, 0.085, 0.10), W, 8, 5)
			h.at(Vector3(0, 0.985, -0.32), Vector3(-PI / 2, 0, 0)); h.cyl(Vector3.ZERO, 0.05, 0.015, 0.13, orange, 6); h.at()
			for s in [-1, 1]: h.box(Vector3(s * 0.075, 1.02, -0.215), Vector3(0.03, 0.035, 0.035), INK); h.at(Vector3(s * 0.045, 1.065, -0.235), Vector3(0, 0, s * 0.5)); h.box(Vector3.ZERO, Vector3(0.08, 0.02, 0.05), INK); h.at(); h.ball(Vector3(s * 0.17, 0.63, 0.09), Vector3(0.045, 0.10, 0.18), Color("d5dbe8"), 7, 4); h.box(Vector3(s * 0.09, 0.45, -0.02), Vector3(0.09, 0.03, 0.14), orange)
		16:
			var wax := Color("fff2dc"); h.cyl(Vector3(0, 0.44, 0.02), 0.24, 0.27, 0.05, GOLD, 14); h.cyl(Vector3(0, 0.63, 0.02), 0.14, 0.13, 0.36, wax, 10); h.cyl(Vector3(0, 0.83, 0.02), 0.012, 0.012, 0.07, INK, 4)
			for q in [[0.0, 0.12], [1.9, 0.2], [3.6, 0.09], [5.0, 0.16]]: h.box(Vector3(cos(q[0]) * 0.13, 0.80 - q[1] * 0.5, 0.02 + sin(q[0]) * 0.13), Vector3(0.05, q[1], 0.05), wax.lightened(0.3)); h.at()
		17:
			h.box(Vector3(0, 0.45, 0.02), Vector3(0.24, 0.05, 0.24), INK); h.cyl(Vector3(0, 0.78, 0.02), 0.018, 0.018, 0.66, STEEL, 5); h.box(Vector3(0, 1.06, 0.02), Vector3(0.03, 0.03, 0.5), STEEL)
			for i in 5: h.box(Vector3(0, 1.06, -0.2 + i * 0.11), Vector3(0.28 + i * 0.09, 0.025, 0.025), STEEL.lightened(0.15))
			for s in [-1, 1]: _rod(h, Vector3(s * 0.05, 0.72, 0.02), Vector3(s * 0.26, 0.98, 0.08), 0.012, STEEL); h.ball(Vector3(s * 0.26, 0.98, 0.08), Vector3.ONE * 0.03, Color("ff5a5f"), 6, 4)
		18:
			h.ball(Vector3(0, 0.38, 0.01), Vector3(0.28, 0.25, 0.28), top, 10, 6); h.box(Vector3(0, 0.40, -0.29), Vector3(0.36, 0.03, 0.14), dkr(top))
			for s in [-1, 1]: var can := Color("ff4d5e") if s < 0 else Color("4d9dff"); h.cyl(Vector3(s * 0.36, 0.46, 0.0), 0.085, 0.085, 0.24, can, 10); h.cyl(Vector3(s * 0.36, 0.59, 0.0), 0.085, 0.07, 0.02, STEEL, 10); h.cyl(Vector3(s * 0.36, 0.46, 0.0), 0.088, 0.088, 0.05, W, 10); h.box(Vector3(s * 0.28, 0.40, 0.0), Vector3(0.05, 0.08, 0.18), INK); _rod(h, Vector3(s * 0.36, 0.60, -0.03), Vector3(s * 0.30, 0.30, -0.26), 0.014, W); _rod(h, Vector3(s * 0.30, 0.30, -0.26), Vector3(s * 0.04, 0.09, -0.24), 0.014, W)
		19:
			var twig := Color("8a5a30"); h.cyl(Vector3(0, 0.45, 0.02), 0.20, 0.25, 0.08, twig.darkened(0.25), 11)
			for i in 26: var a := i * 2.4; var y := 0.45 + (i % 4) * 0.035; var u := Vector3(cos(a), 0, sin(a)); var o := Vector3(0, y, 0.02) + u * (0.24 + (i % 3) * 0.02); var w := Vector3(-u.z, 0.25 * sin(i * 1.7), u.x) * 0.17; _rod(h, o - w, o + w, 0.017, twig if i % 2 else twig.lightened(0.18))
			for q in [[-0.09, -0.05], [0.0, 0.13]]: h.ball(Vector3(q[0], 0.55, q[1]), Vector3(0.06, 0.08, 0.06), Color("9fe0f0"), 7, 5)
			h.ball(Vector3(0.09, 0.60, -0.04), Vector3(0.09, 0.10, 0.10), GOLD, 8, 6); h.at(Vector3(0.09, 0.61, -0.15), Vector3(-PI / 2, 0, 0)); h.cyl(Vector3.ZERO, 0.03, 0.0, 0.08, Color("ff8a3d"), 4); h.at(); for s in [-1, 1]: h.box(Vector3(0.09 + s * 0.05, 0.64, -0.12), Vector3(0.025, 0.03, 0.03), INK)
		20:
			h.cyl(Vector3(0, 0.60, 0.01), 0.27, 0.31, 0.48, STEEL.darkened(0.12), 14); for y in [0.38, 0.60, 0.83]: h.cyl(Vector3(0, y, 0.01), 0.30 + (y - 0.38) * 0.06, 0.30 + (y - 0.38) * 0.06, 0.04, STEEL.lightened(0.1), 14)
			h.at(Vector3(0.05, 0.92, 0.03), Vector3(0.1, 0, -0.24)); h.cyl(Vector3.ZERO, 0.34, 0.32, 0.05, STEEL, 14); h.cyl(Vector3(0, 0.05, 0), 0.30, 0.12, 0.07, STEEL.lightened(0.12), 14); h.box(Vector3(0, 0.12, 0), Vector3(0.14, 0.05, 0.05), INK); h.at()
			for i in 3: h.at(Vector3(-0.17 + i * 0.06, 0.80 - (i % 2) * 0.03, -0.31), Vector3(0.12, 0, (i - 1) * 0.4)); h.box(Vector3.ZERO, Vector3(0.05, 0.2, 0.025), Color("ffe45c"), 1.4)
			h.at()
		21:
			for i in 8:
				var a := i * TAU / 8.0; var u := Vector3(cos(a), 0, sin(a)); var w := Vector3(cos(a + TAU / 8.0), 0, sin(a + TAU / 8.0)); var col: Color = [top, GOLD, W, dkr(top)][i % 4]; var o := Vector3(0, 0.40, 0.01)
				var ring := [[0.285, 0.0], [0.27, 0.12], [0.17, 0.22], [0.0, 0.26]]
				for k in 3: h.quad(o + u * ring[k][0] + Vector3.UP * ring[k][1], o + w * ring[k][0] + Vector3.UP * ring[k][1], o + w * ring[k + 1][0] + Vector3.UP * ring[k + 1][1], o + u * ring[k + 1][0] + Vector3.UP * ring[k + 1][1], col)
			h.box(Vector3(0, 0.40, -0.31), Vector3(0.34, 0.03, 0.2), GOLD); h.cyl(Vector3(0, 0.71, 0.01), 0.02, 0.02, 0.12, INK, 5)
	return h
static func dkr(c: Color) -> Color: return c.darkened(0.18)
