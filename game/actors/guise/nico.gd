extends Guise
## NICO, SAME-DAY. Somebody who has never once been still: his hair is still arriving from the last place, and his scarf from the one before. On his belt hangs
## the only parcel he has never delivered.

const HAIR := Color("2a3552"); const TEAL := Color("1fb89c"); const NIGHT := Color("34406a"); const SLATE := Color("5b6994"); const BONE := Color("ecdcc4"); const ORANGE := Color("ff7a38"); const CARD := Color("b98350")

func wear() -> void:
	eye = Color("12907e"); glow = Color("3fe0c0"); skin = Color("f6cda8"); high = 2.5; skull(); eyes({"tall": 0.09, "tilt": 0.14}); brows(HAIR, -0.15); hair(HAIR, {"low": 0.14, "fringe": [[0.07, 0.28]]}); var h: Mk = m.head
	for i in 3: spike(h, Vector3((i - 1) * 0.14, 0.44, 0.1), Vector3(1.15, (1 - i) * 0.25, 0), 0.1, 0.36, HAIR); spike(h, Vector3((i - 1) * 0.13, 0.26, 0.2), Vector3(1.35, (1 - i) * 0.25, 0), 0.085, 0.28, TEAL)
	h.box(Vector3(0, 0.44, 0.02), Vector3(0.475, 0.05, 0.475), SLATE); for s in [-1.0, 1.0]: h.box(Vector3(s * 0.11, 0.44, -0.235), Vector3(0.15, 0.1, 0.05), ORANGE)
	torso(NIGHT, SLATE); var b: Mk = m.body; b.box(Vector3(0, 0.3, -0.175), Vector3(0.05, 0.58, 0.02), BONE); b.at(Vector3(0, 0.3, 0), Vector3(0, 0, -0.7)); b.box(Vector3.ZERO, Vector3(0.08, 0.66, 0.385), ORANGE); b.at(); b.box(Vector3(0, 0.62, 0), Vector3(0.5, 0.15, 0.46), TEAL)
	for s in [-1.0, 1.0]: var t := Mk.new(); t.box(Vector3(0, -0.22, 0), Vector3(0.14, 0.44, 0.04), TEAL); t.box(Vector3(0, -0.48, 0), Vector3(0.14, 0.1, 0.04), BONE); hang("scarf" + ("l" if s < 0 else "r"), t, Vector3(s * 0.1, 0.62, 0.24), "body", {"lift": 1.5, "free": 0.14, "turn": Vector3(-0.25, 0, s * 0.18)})
	arms(NIGHT, NIGHT.darkened(0.1), TEAL, BONE, 1.05); legs(SLATE, SLATE.darkened(0.12), TEAL, BONE)
	for s in ["l", "r"]: var x := -1.0 if s == "l" else 1.0; for i in 2: spike(m["shin" + s], Vector3(x * 0.1, -0.36 + i * 0.07, 0.06), Vector3(1.0 - i * 0.35, 0, -x * 0.5), 0.05, 0.2, BONE)
	var p := Mk.new(); parcel(p, Vector3(0, -0.12, 0), Vector3(0.2, 0.17, 0.13)); hang("parcel", p, Vector3(0.28, 0.04, 0.12), "body")
	# "nico:road" is only for the picture service: as he comes past in core/tales/nico.gd, which ties the big one on itself
	if form == "road": var k := Mk.new(); parcel(k, Vector3.ZERO, Vector3(0.52, 0.42, 0.28)); add("big", k, Vector3(0, 0.23, 0.35), "body")

static func parcel(k: Mk, p: Vector3, s: Vector3, tape := Color("1fae94")) -> void:
	## Cardboard, tape, and where it goes.
	k.box(p, s, CARD); k.box(p, Vector3(s.x * 0.19, s.y * 1.03, s.z * 1.03), tape); for z: float in [-1.0, 1.0]: k.box(p + Vector3(-z * s.x * 0.29, s.y * 0.14, z * s.z * 0.51), Vector3(s.x * 0.3, s.y * 0.36, s.z * 0.02), BONE)
