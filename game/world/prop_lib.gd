class_name PropLib
## Meshes and physical traits for scattered props.
##  r/h = collision cylinder, hp = toughness (0 = indestructible), far = draw distance
const INFO := {
	"oak": {"r": 0.45, "h": 6.0, "hp": 60, "far": 420.0, "fx": Color("5f9d47")}, "birch": {"r": 0.3, "h": 6.0, "hp": 45, "far": 420.0, "fx": Color("c8d24a")},
	"pine": {"r": 0.45, "h": 9.0, "hp": 60, "far": 460.0, "fx": Color("2f7a4a")}, "snowpine": {"r": 0.45, "h": 9.0, "hp": 60, "far": 460.0, "fx": Color("e8f4ff")},
	"palm": {"r": 0.3, "h": 7.0, "hp": 50, "far": 420.0, "fx": Color("5fc25a")}, "dead": {"r": 0.35, "h": 5.0, "hp": 35, "far": 340.0, "fx": Color("5e4a3a")},
	"cactus": {"r": 0.5, "h": 4.0, "hp": 35, "far": 340.0, "fx": Color("4f9a55")}, "rock": {"r": 1.3, "h": 1.7, "hp": 160, "far": 300.0, "fx": Color("8a8580")},
	"bush": {"r": 0.0, "h": 1.0, "hp": 0, "far": 190.0}, "drybush": {"r": 0.0, "h": 1.0, "hp": 0, "far": 190.0},
	"shroom": {"r": 0.4, "h": 2.4, "hp": 25, "far": 220.0, "fx": Color("c8ff6a")}, "crystal": {"r": 0.8, "h": 3.4, "hp": 60, "far": 340.0, "fx": Color("9fe8ff")},
	"car": {"r": 1.35, "h": 1.5, "hp": 70, "far": 300.0, "boom": 6.0, "bd": 70.0, "fx": Color("888c96")}, "barrel": {"r": 0.5, "h": 1.3, "hp": 12, "far": 220.0, "boom": 5.5, "bd": 60.0, "fx": Color("ff7a2f")},
	"lamp": {"r": 0.18, "h": 6.0, "hp": 40, "far": 260.0, "fx": Color("ffe9a0")}, "bench": {"r": 0.6, "h": 0.8, "hp": 20, "far": 150.0, "fx": Color("a06a40")},
	"vending": {"r": 0.6, "h": 2.2, "hp": 40, "far": 200.0, "fx": Color("ff4d6a"), "loot": true}, "hydrant": {"r": 0.3, "h": 1.0, "hp": 15, "far": 150.0, "fx": Color("4aa8ff"), "water": true},
	"trash": {"r": 0.4, "h": 1.1, "hp": 12, "far": 150.0, "fx": Color("7a8a7a")}, "maple": {"r": 0.45, "h": 6.5, "hp": 60, "far": 420.0, "fx": Color("e8862f")}, "grave": {"r": 0.6, "h": 1.5, "hp": 45, "far": 200.0, "fx": Color("8a8494")},
	"jacko": {"r": 0.6, "h": 1.0, "hp": 12, "far": 220.0, "boom": 5.0, "bd": 60.0, "fx": Color("ff8a2f")}, "cherry": {"r": 0.45, "h": 6.0, "hp": 60, "far": 420.0, "fx": Color("ffb0cf")},
	"bamboo": {"r": 0.8, "h": 7.5, "hp": 35, "far": 340.0, "fx": Color("8cc65a")}, "toro": {"r": 0.6, "h": 2.4, "hp": 60, "far": 260.0, "fx": Color("a8a49a")},
	"basalt": {"r": 1.5, "h": 3.6, "hp": 170, "far": 340.0, "fx": Color("4a3f42")}, "ember": {"r": 0.0, "h": 0.8, "hp": 0, "far": 200.0},
	"glitch": {"r": 1.0, "h": 4.2, "hp": 50, "far": 340.0, "fx": Color("3dd8f5")}, "window": {"r": 0.9, "h": 2.6, "hp": 20, "far": 260.0, "fx": Color("dfe6ff")},
	"server": {"r": 0.8, "h": 2.6, "hp": 50, "far": 260.0, "fx": Color("2a2f5c"), "loot": true},
	"puff": {"r": 0.0, "h": 1.4, "hp": 0, "far": 320.0}, "stalag": {"r": 0.7, "h": 3.0, "hp": 90, "far": 260.0, "fx": Color("6a5a68")}, "gem": {"r": 0.7, "h": 1.8, "hp": 45, "far": 260.0, "fx": Color("d8a0ff")},
	"coral": {"r": 0.6, "h": 2.0, "hp": 30, "far": 260.0, "fx": Color("ff8ab0")}, "kelp": {"r": 0.0, "h": 8.0, "hp": 0, "far": 260.0},
	"tent": {"r": 1.4, "h": 1.8, "hp": 30, "far": 260.0, "fx": Color("ff8a4a")},
}

static func build(t: String) -> ArrayMesh:
	var m := Mk.new()
	var L := func(c: Color, w := 0.75) -> Color: return Color(c.r, c.g, c.b, w)     # leafy: sways
	var E := func(c: Color) -> Color: return Color(c.r, c.g, c.b, 0.0)              # emissive
	match t:
		"oak":
			m.cyl(Vector3(0, 1.6, 0), 0.42, 0.26, 3.4, Color("6b4a35"), 6)
			m.ball(Vector3(0, 4.6, 0), Vector3(2.5, 2.0, 2.5), L.call(Color("5aa544")), 7, 5, 0.09)
			m.ball(Vector3(1.4, 3.9, 0.6), Vector3(1.5, 1.2, 1.5), L.call(Color("4c9440")), 6, 4, 0.1)
			m.ball(Vector3(-1.1, 5.6, -0.6), Vector3(1.6, 1.3, 1.6), L.call(Color("74bb4e")), 6, 4, 0.1)
		"birch":
			m.cyl(Vector3(0, 2.4, 0), 0.24, 0.14, 5.0, Color("e9e6da"), 6)
			m.box(Vector3(0.05, 1.5, 0.2), Vector3(0.3, 0.12, 0.1), Color("3a3a3a")); m.box(Vector3(-0.1, 2.6, 0.17), Vector3(0.2, 0.1, 0.1), Color("3a3a3a"))
			m.ball(Vector3(0, 5.2, 0), Vector3(1.6, 2.2, 1.6), L.call(Color("e8b53a")), 7, 5, 0.1)
			m.ball(Vector3(0.7, 4.0, 0.5), Vector3(1.0, 0.9, 1.0), L.call(Color("f0cd52")), 6, 4, 0.1)
		"pine", "snowpine":
			var s := t == "snowpine"
			m.cyl(Vector3(0, 1.0, 0), 0.4, 0.3, 2.4, Color("5a3f2e"), 6)
			for k in 4:
				var r := 2.5 - k * 0.52
				var col := Color("2c6e49").lightened(k * 0.05)
				m.cyl(Vector3(0, 2.9 + k * 1.75, 0), r, 0.1 if k == 3 else r * 0.32, 2.4, L.call(col, 0.92 - k * 0.07), 7)
				if s: m.cyl(Vector3(0, 3.35 + k * 1.75, 0), r * 0.74, 0.06 if k == 3 else r * 0.28, 1.65, L.call(Color("f3f9ff"), 0.92 - k * 0.07), 7)
		"palm":
			var p := Vector3.ZERO
			for k in 6:
				m.at(p, Vector3(0, 0, -0.05 * k)); m.cyl(Vector3(0, 0.6, 0), 0.26 - k * 0.018, 0.2 - k * 0.016, 1.3, Color("a07a50") if k % 2 else Color("8d6a45"), 6)
				p = m.xf * Vector3(0, 1.15, 0)
			for k in 8:
				var a := k * TAU / 8
				m.at(p, Vector3(0, a, 0))
				var c: Color = L.call(Color("4fb050") if k % 2 else Color("6cc85a"), 0.7)
				m.tri(Vector3(0, 0.1, 0), Vector3(1.5, 0.7, -0.42), Vector3(1.5, 0.7, 0.42), c); m.tri(Vector3(1.5, 0.7, -0.42), Vector3(3.1, -0.35, 0), Vector3(1.5, 0.7, 0.42), c)
				m.tri(Vector3(0, 0.1, 0), Vector3(1.5, 0.7, 0.42), Vector3(1.5, 0.7, -0.42), c.darkened(0.2)); m.tri(Vector3(1.5, 0.7, -0.42), Vector3(1.5, 0.7, 0.42), Vector3(3.1, -0.35, 0), c.darkened(0.2))
			m.at(p); m.ball(Vector3(0.25, -0.1, 0.1), Vector3.ONE * 0.24, Color("6a4326"), 5, 3); m.ball(Vector3(-0.2, -0.12, 0.15), Vector3.ONE * 0.24, Color("6a4326"), 5, 3)
		"dead":
			m.cyl(Vector3(0, 1.8, 0), 0.36, 0.16, 3.8, Color("4d3d33"), 5)
			for k in 4:
				m.at(Vector3(0, 2.0 + k * 0.55, 0), Vector3(0, k * 1.9, 0.95)); m.cyl(Vector3(0, 0.8, 0), 0.13, 0.03, 1.8, Color("5a483c"), 4)
		"cactus":
			var g := Color("4a9150")
			m.cyl(Vector3(0, 1.8, 0), 0.5, 0.42, 3.8, g, 8); m.ball(Vector3(0, 3.7, 0), Vector3(0.42, 0.35, 0.42), g, 8, 4)
			m.box(Vector3(0.85, 1.8, 0), Vector3(1.0, 0.45, 0.45), g.lightened(0.05)); m.cyl(Vector3(1.25, 2.4, 0), 0.25, 0.22, 1.5, g.lightened(0.05), 6)
			m.box(Vector3(-0.75, 2.5, 0), Vector3(0.8, 0.4, 0.4), g.darkened(0.08)); m.cyl(Vector3(-1.05, 2.95, 0), 0.22, 0.2, 1.2, g.darkened(0.08), 6)
			m.ball(Vector3(0, 4.05, 0), Vector3.ONE * 0.2, Color("ff6fa8"), 5, 3)
		"rock":
			m.ball(Vector3(0, 0.55, 0), Vector3(1.5, 1.25, 1.35), Color("8a8580"), 6, 4, 0.16)
			m.ball(Vector3(1.1, 0.2, 0.7), Vector3(0.7, 0.6, 0.7), Color("78736f"), 5, 3, 0.15)
		"bush":
			m.ball(Vector3(0, 0.45, 0), Vector3(1.0, 0.75, 1.0), L.call(Color("4f9c45"), 0.9), 6, 4, 0.12); m.ball(Vector3(0.7, 0.35, 0.3), Vector3(0.65, 0.5, 0.65), L.call(Color("66b350"), 0.9), 6, 3, 0.12)
			for k in 4: m.ball(Vector3(cos(k * 1.9) * 0.8, 0.75 + 0.1 * (k % 2), sin(k * 1.9) * 0.8), Vector3.ONE * 0.12, Color("ff7ab8") if k % 2 else Color("fff0a0"), 4, 3)
		"drybush":
			for k in 7:
				m.at(Vector3.ZERO, Vector3(0, k * 0.9, 0.7)); m.cyl(Vector3(0, 0.5, 0), 0.05, 0.01, 1.1, L.call(Color("a8854f"), 0.9), 3)
		"shroom":
			m.cyl(Vector3(0, 0.9, 0), 0.32, 0.22, 2.0, Color("e8e2c8"), 7)
			m.cyl(Vector3(0, 2.05, 0), 1.25, 0.35, 0.8, Color("8a3fa0"), 9); m.cyl(Vector3(0, 1.62, 0), 0.9, 1.2, 0.1, E.call(Color("b8ff4a")), 9)
			m.cyl(Vector3(0.9, 0.4, 0.4), 0.14, 0.1, 0.9, Color("e8e2c8"), 6); m.cyl(Vector3(0.9, 0.95, 0.4), 0.55, 0.12, 0.4, Color("a550bd"), 8)
		"crystal":
			for k in 5:
				m.at(Vector3(cos(k * 1.3) * 0.45, 0, sin(k * 1.3) * 0.45), Vector3(sin(k * 1.3) * 0.35, 0, -cos(k * 1.3) * 0.35))
				var h := 3.4 - k * 0.45
				m.cyl(Vector3(0, h * 0.4, 0), 0.34, 0.42, h * 0.8, E.call(Color("7fd4ff").lightened(k * 0.08)), 5); m.cyl(Vector3(0, h * 0.95, 0), 0.42, 0.0, h * 0.3, E.call(Color("c8f2ff")), 5)
		"car": return car(Color("f2f2f2"))
		"barrel":
			m.cyl(Vector3(0, 0.65, 0), 0.45, 0.45, 1.3, Color("e0522d"), 10); m.cyl(Vector3(0, 0.95, 0), 0.48, 0.48, 0.12, Color("ffd23f"), 10); m.cyl(Vector3(0, 0.4, 0), 0.48, 0.48, 0.12, Color("ffd23f"), 10)
		"lamp":
			m.cyl(Vector3(0, 2.9, 0), 0.12, 0.08, 6.0, Color("3a4152"), 6); m.box(Vector3(0, 5.9, 0.8), Vector3(0.14, 0.14, 1.8), Color("3a4152")); m.box(Vector3(0, 5.8, 1.6), Vector3(0.4, 0.14, 0.8), E.call(Color("ffe3a0")))
			m.cyl(Vector3(0, 0.2, 0), 0.26, 0.2, 0.5, Color("2c3140"), 6)
		"bench":
			m.box(Vector3(0, 0.45, 0), Vector3(1.8, 0.1, 0.5), Color("a06a40")); m.box(Vector3(0, 0.8, -0.25), Vector3(1.8, 0.45, 0.08), Color("b57a4b"))
			for s in [-0.7, 0.7]: m.box(Vector3(s, 0.22, 0), Vector3(0.1, 0.45, 0.45), Color("3a4152"))
		"vending":
			m.box(Vector3(0, 1.1, 0), Vector3(1.1, 2.2, 0.9), Color("e23b57")); m.box(Vector3(-0.12, 1.35, 0.46), Vector3(0.7, 1.3, 0.05), E.call(Color("bff4ff"))); m.box(Vector3(0, 0.35, 0.46), Vector3(0.8, 0.25, 0.05), Color("2a2a35"))
			for y in 3:
				for x in 3: m.box(Vector3(-0.34 + x * 0.21, 0.95 + y * 0.4, 0.5), Vector3(0.12, 0.26, 0.05), [Color("ff7a2f"), Color("4dff9a"), Color("ffd23f"), Color("b06bff")][(x + y * 2) % 4])
		"hydrant":
			m.cyl(Vector3(0, 0.45, 0), 0.22, 0.2, 0.9, Color("e8463a"), 8); m.ball(Vector3(0, 0.92, 0), Vector3(0.22, 0.16, 0.22), Color("e8463a"), 8, 4); m.box(Vector3(0, 0.6, 0), Vector3(0.65, 0.18, 0.18), Color("f2c14e"))
		"trash":
			m.cyl(Vector3(0, 0.5, 0), 0.34, 0.4, 1.0, Color("56705e"), 8); m.cyl(Vector3(0, 1.05, 0), 0.44, 0.3, 0.16, Color("3d5145"), 8)
		"maple":
			m.cyl(Vector3(0, 1.7, 0), 0.4, 0.24, 3.6, Color("4d3a36"), 6)
			m.ball(Vector3(0, 4.7, 0), Vector3(2.5, 1.9, 2.5), L.call(Color("d9682b")), 7, 5, 0.1); m.ball(Vector3(1.5, 3.9, 0.5), Vector3(1.5, 1.2, 1.5), L.call(Color("b8402b")), 6, 4, 0.1); m.ball(Vector3(-1.2, 5.7, -0.5), Vector3(1.6, 1.3, 1.6), L.call(Color("eda035")), 6, 4, 0.1)
		"cherry":
			m.at(Vector3.ZERO, Vector3(0, 0, 0.12)); m.cyl(Vector3(0, 1.5, 0), 0.42, 0.26, 3.2, Color("5a3a3a"), 6)
			m.at(Vector3(-0.4, 3.0, 0), Vector3(0, 0, -0.7)); m.cyl(Vector3(0, 0.7, 0), 0.2, 0.1, 1.8, Color("5a3a3a"), 5); m.at()
			m.ball(Vector3(-0.6, 4.7, 0), Vector3(2.7, 1.5, 2.4), L.call(Color("ff9ec4")), 7, 5, 0.1); m.ball(Vector3(1.4, 4.2, 0.5), Vector3(1.7, 1.1, 1.6), L.call(Color("ffc4da")), 6, 4, 0.1); m.ball(Vector3(-1.3, 5.7, -0.6), Vector3(1.5, 1.0, 1.5), L.call(Color("ffd9e6")), 6, 4, 0.1)
		"bamboo":
			for k in 7:
				var a := k * 2.4; var r := 0.25 + k * 0.13; var h := 6.2 + fmod(k * 1.7, 2.6); var g := Color("7fb24a").lightened(0.03 * k)
				m.at(Vector3(cos(a) * r, 0, sin(a) * r), Vector3(sin(a) * 0.07, 0, -cos(a) * 0.07)); m.cyl(Vector3(0, h * 0.5, 0), 0.1, 0.07, h, Color(g.r, g.g, g.b, 0.96), 5)
				for q in 3: m.box(Vector3(0, h * (0.3 + q * 0.2), 0), Vector3(0.23, 0.05, 0.23), g.darkened(0.25))
				for q in 3: m.ball(Vector3(cos(q * 2.1) * 0.35, h - 0.3 - q * 0.8, sin(q * 2.1) * 0.35), Vector3(0.5, 0.12, 0.3), L.call(g.lightened(0.12), 0.8), 5, 3)
		"toro":
			var s := Color("a8a49a"); m.cyl(Vector3(0, 0.15, 0), 0.6, 0.5, 0.3, s, 6); m.cyl(Vector3(0, 0.8, 0), 0.22, 0.2, 1.1, s, 6); m.cyl(Vector3(0, 1.4, 0), 0.4, 0.55, 0.16, s, 6); m.box(Vector3(0, 1.72, 0), Vector3(0.46, 0.46, 0.46), E.call(Color("ffd98a"))); for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]: m.box(Vector3(q[0] * 0.27, 1.72, q[1] * 0.27), Vector3(0.12, 0.5, 0.12), s)
			m.cyl(Vector3(0, 2.1, 0), 0.8, 0.14, 0.36, s.darkened(0.15), 6); m.ball(Vector3(0, 2.36, 0), Vector3.ONE * 0.14, s, 5, 4)
		"grave":
			var s := Color("8a8494"); m.box(Vector3(0, 0.6, 0), Vector3(0.95, 1.2, 0.24), s); m.at(Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.475, 0.475, 0.24, s, 12); m.at()
			m.box(Vector3(0, 0.06, 0.55), Vector3(1.1, 0.16, 1.3), Color("5c4a3e")); m.box(Vector3(0, 0.95, -0.13), Vector3(0.12, 0.46, 0.02), s.darkened(0.4)); m.box(Vector3(0, 1.03, -0.13), Vector3(0.36, 0.1, 0.02), s.darkened(0.4)); m.box(Vector3(0, 0.45, -0.13), Vector3(0.6, 0.06, 0.02), s.darkened(0.35))
		"jacko":
			for k in 6: m.ball(Vector3(cos(k * TAU / 6) * 0.26, 0.45, sin(k * TAU / 6) * 0.26), Vector3(0.36, 0.44, 0.36), Color("f07f26") if k % 2 else Color("e06f1c"), 6, 5)
			m.cyl(Vector3(0, 0.95, 0), 0.08, 0.05, 0.28, Color("5a7a3a"), 5)
			for s in [-1, 1]: m.at(Vector3(s * 0.2, 0.58, -0.58), Vector3(0, 0, PI / 4)); m.box(Vector3.ZERO, Vector3(0.15, 0.15, 0.1), E.call(Color("ffd75a")))
			m.at(); m.box(Vector3(0, 0.33, -0.58), Vector3(0.46, 0.1, 0.1), E.call(Color("ffd75a")))
		"basalt":
			for k in 7:
				var a := k * TAU / 6; var r := 0.0 if k == 6 else 0.92; var h := 3.6 if k == 6 else 1.4 + fmod(k * 1.31, 1.9); var c := Color("4a3f42").lightened(fmod(k * 0.37, 0.1))
				m.cyl(Vector3(cos(a) * r, h * 0.5, sin(a) * r), 0.54, 0.52, h, c, 6)
			for k in 3: m.box(Vector3(cos(k * 2.1) * 0.95, 0.12, sin(k * 2.1) * 0.95), Vector3(0.9, 0.16, 0.9), E.call(Color("ff7a2f")))
		"ember":
			for k in 5: m.ball(Vector3(cos(k * 1.3) * 0.5, 0.12, sin(k * 1.3) * 0.5), Vector3(0.36, 0.24, 0.36), Color("2e2628"), 5, 3, 0.15)
			m.ball(Vector3(0, 0.1, 0), Vector3(0.5, 0.18, 0.5), E.call(Color("ff8a2f")), 6, 3)
			for k in 3: m.cyl(Vector3(cos(k * 2.1) * 0.2, 0.5, sin(k * 2.1) * 0.2), 0.13, 0.0, 0.8 - k * 0.15, E.call(Color("ffb84a")), 4)
		"glitch":
			for k in 6:
				var s := [1.5, 0.9, 1.1, 0.55, 0.7, 0.35][k] as float; var y := [0.7, 1.7, 2.6, 3.3, 3.9, 4.5][k] as float; var c: Color = [Color("1c2148"), E.call(Color("3dd8f5")), Color("2a2f6c"), E.call(Color("ff3d9a")), Color("1c2148"), E.call(Color("3dd8f5"))][k]
				m.box(Vector3(sin(k * 2.7) * 0.35, y, cos(k * 1.9) * 0.35), Vector3.ONE * s, c)
		"window":
			m.at(Vector3(0, 1.5, 0), Vector3(-0.12, 0, 0.05)); m.box(Vector3.ZERO, Vector3(2.6, 1.7, 0.14), Color("dfe6ff")); m.box(Vector3(0, 0.72, -0.01), Vector3(2.6, 0.28, 0.17), E.call(Color("3d7bff"))); m.box(Vector3(1.1, 0.72, -0.02), Vector3(0.2, 0.18, 0.18), E.call(Color("ff4d5a")))
			m.box(Vector3(-0.8, 0.08, -0.08), Vector3(0.44, 0.44, 0.05), E.call(Color("ff4d5a"))); m.box(Vector3(0.4, 0.2, -0.08), Vector3(1.3, 0.1, 0.03), Color("3a3f5e")); m.box(Vector3(0.25, 0.0, -0.08), Vector3(1.0, 0.1, 0.03), Color("3a3f5e")); m.box(Vector3(0.7, -0.52, -0.08), Vector3(0.8, 0.28, 0.05), Color("a8b4e0"))
			m.at(); m.box(Vector3(0, 0.35, 0.05), Vector3(0.1, 0.7, 0.1), Color("3a3f5e"))
		"server":
			m.box(Vector3(0, 1.3, 0), Vector3(1.2, 2.6, 1.0), Color("20254a"))
			for k in 6: m.box(Vector3(0, 0.35 + k * 0.4, -0.51), Vector3(1.0, 0.28, 0.04), Color("11152e")); m.box(Vector3(-0.32 + (k % 3) * 0.12, 0.35 + k * 0.4, -0.54), Vector3(0.1, 0.08, 0.03), E.call(Color("4dffb8") if k % 2 else Color("ffc93d"))); m.box(Vector3(0.25, 0.35 + k * 0.4, -0.54), Vector3(0.4, 0.05, 0.03), E.call(Color("3dd8f5")))
		"puff":
			for q in [[0, 0.5, 0, 1.5], [1.3, 0.3, 0.3, 1.0], [-1.2, 0.35, -0.2, 1.1], [0.3, 0.3, 1.1, 0.9]]: m.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.7, q[3]), Color("fbfcff"), 8, 5, 0.04)
		"stalag":
			m.cyl(Vector3(0, 1.4, 0), 0.75, 0.08, 3.0, Color("6a5a68"), 6); m.cyl(Vector3(0.7, 0.7, 0.3), 0.42, 0.04, 1.6, Color("5c4d5c"), 5); m.cyl(Vector3(-0.5, 0.5, -0.5), 0.38, 0.04, 1.2, Color("75636e"), 5)
		"gem":
			m.ball(Vector3(0, 0.15, 0), Vector3(0.9, 0.35, 0.9), Color("4a3f4e"), 6, 4, 0.15)
			for k in 5: m.at(Vector3(cos(k * 1.3) * 0.35, 0.1, sin(k * 1.3) * 0.35), Vector3(sin(k * 1.3) * 0.5, 0, -cos(k * 1.3) * 0.5)); m.cyl(Vector3(0, 0.6, 0), 0.16, 0.2, 1.1 - k * 0.12, E.call([Color("d8a0ff"), Color("ffc46b")][k % 2]), 5); m.cyl(Vector3(0, 1.28 - k * 0.12, 0), 0.2, 0.0, 0.3, E.call(Color("f4e0ff")), 5)
		"coral":
			var c1 := [Color("ff7aa8"), Color("ffa05a"), Color("b98aff")]
			for k in 6: var a := k * 1.1; var h := 1.0 + fmod(k * 0.7, 1.1); m.at(Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), Vector3(sin(a) * 0.45, 0, -cos(a) * 0.45)); m.cyl(Vector3(0, h * 0.5, 0), 0.17, 0.12, h, c1[k % 3], 6); m.ball(Vector3(0, h, 0), Vector3.ONE * 0.2, E.call(c1[k % 3].lightened(0.35)), 6, 4)
			m.at(); m.ball(Vector3(0, 0.2, 0), Vector3(0.7, 0.4, 0.7), Color("c86a8a"), 7, 5, 0.1)
		"kelp":
			for q in 3:
				var o := Vector3(cos(q * 2.1) * 0.5, 0, sin(q * 2.1) * 0.5); var n := 7 - q
				for k in n: m.at(o + Vector3(sin(k * 0.8 + q) * 0.25, k * 1.05, cos(k * 0.7 + q) * 0.25), Vector3(0, k * 1.2 + q, 0.12 if k % 2 else -0.12)); m.box(Vector3(0, 0.55, 0), Vector3(0.5, 1.2, 0.07), L.call(Color("3f8a5a").lightened(k * 0.035), 1.0 - k * 0.1), 0.7)
		"tent":
			var c1 := Color("ff8a4a"); var c2 := Color("f4e3c0")
			m.quad(Vector3(-1.5, 0, -1.6), Vector3(0, 1.9, -1.6), Vector3(0, 1.9, 1.6), Vector3(-1.5, 0, 1.6), c1); m.quad(Vector3(1.5, 0, 1.6), Vector3(0, 1.9, 1.6), Vector3(0, 1.9, -1.6), Vector3(1.5, 0, -1.6), c1.darkened(0.1))
			m.tri(Vector3(1.5, 0, -1.6), Vector3(0, 1.9, -1.6), Vector3(-1.5, 0, -1.6), c2); m.tri(Vector3(0, 1.9, 1.6), Vector3(-0.3, 0, 1.6), Vector3(-1.5, 0, 1.6), c2)
	return m.mesh()

static func car(col: Color) -> ArrayMesh:
	var m := Mk.new()
	m.box(Vector3(0, 0.62, 0), Vector3(1.9, 0.62, 4.3), col); m.box(Vector3(0, 1.18, -0.2), Vector3(1.7, 0.62, 2.3), Color("20283a"), 0.78); m.box(Vector3(0, 1.5, -0.2), Vector3(1.3, 0.08, 1.7), col.darkened(0.1))
	for s in [-1, 1]:
		for z in [-1.35, 1.35]:
			m.at(Vector3(s * 0.92, 0.36, z), Vector3(0, 0, PI * 0.5)); m.cyl(Vector3.ZERO, 0.38, 0.38, 0.28, Color("1b1b22"), 9); m.cyl(Vector3.ZERO, 0.2, 0.2, 0.3, Color("b8bcc6"), 7)
		m.at(); m.box(Vector3(s * 0.65, 0.7, 2.16), Vector3(0.36, 0.2, 0.06), Color(1, 0.95, 0.7, 0)); m.box(Vector3(s * 0.65, 0.7, -2.16), Vector3(0.36, 0.18, 0.06), Color(1, 0.15, 0.15, 0))
	m.box(Vector3(0, 0.42, 2.14), Vector3(1.8, 0.2, 0.1), Color("9aa0ad")); m.box(Vector3(0, 0.42, -2.14), Vector3(1.8, 0.2, 0.1), Color("9aa0ad"))
	return m.mesh()
