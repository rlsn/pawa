extends Tale
## NICO, SAME-DAY. He wished never to be late, so he is always early: he has seen every party being set up and none of them happen. He races along the roads,
## shouts something and is gone. Whoever catches him can have the parcel, if they win it. He knows everybody, and tells you about them in the towns.
## One small parcel he does not hand out. It is addressed to "I wish I could".

const WHO := {"nico": {"n": "Nico", "guise": "nico", "title": "NICO, SAME-DAY", "sub": "Early again", "c": Color("3fe0c0"), "pitch": 0.8, "hint": "He races along the roads. Run after him, he likes that."}}
const END := "nico_deliver"
const PLACE := {"nico.pass": "In passing", "nico.dare": "When you have caught him", "nico.bow": "On his way out", "nico.lost": "When he beats you", "nico.talk": "In town, between two parcels"}
const BOSS := {"nico": {"file": "nico", "guest": true, "tune": "gridlock", "r": 46.0, "ink": [Barrage.PIXEL, 13, 2], "info": {"r": 1.6, "h": 2.4, "sp": 21.0}, "counter": {"air": "nico_airmail", "far": "nico_behind"}, "anger": "",
	"acts": [["nico_drive", "nico_behind", "nico_sign", "nico_fragile", "nico_door", "nico_hold"], ["nico_rounds", "nico_shortcut", "nico_early", "nico_map", "nico_big", "nico_wrap"]]}}

const SCENES := {
	# ---- shouted, on the run
	"ni_p_left": {"at": "nico.pass", "say": [["nico", "On your left! In about a minute! I'm early!"]]},
	"ni_p_party": {"at": "nico.pass", "say": [["nico", "Great party back there! It starts tomorrow!"]]},
	"ni_p_drop": {"at": "nico.pass", "say": [["nico", "You dropped something! Not yet! But you will!"]]},
	"ni_p_catch": {"at": "nico.pass", "say": [["nico", "Catch me and the parcel's yours! I won't run fast! I will!"]]},
	"ni_p_home": {"at": "nico.pass", "mood": "home", "say": [["nico", "Can't stop! ...Actually, I can. I just like this bit!"]]},
	# ---- you have caught him
	"ni_two": {"at": "nico.dare", "echo": "early", "say": [["nico", "Two minutes. I'm early for the next one."], ["nico", "You win, you keep the parcel. I win, you carry it."]]},
	"ni_ran": {"at": "nico.dare", "first": true, "echo": "alone", "say": [["nico", "Huh. People wait for me. Nobody ever ran."], ["nico", "Okay. You've got my attention until ten past."]]},
	"ni_small": {"at": "nico.dare", "echo": "parcel", "say": [["nico", "The big parcel, sure. We can fight about the big one."], ["nico", "Not the small one. Don't look at the small one."]]},
	"ni_cool": {"at": "nico.dare", "echo": "alone", "say": [["nico", "Say something cool. We've got time. I always have time."], ["nico", "...That's the problem, actually. Go."]]},
	"ni_h_route": {"at": "nico.dare", "mood": "home", "say": [["nico", "There you are. I put you on my route."], ["nico", "Every day, this corner. On time. I've been practising."]]},
	# ---- on his way out
	"ni_label": {"at": "nico.bow", "first": true, "echo": "parcel", "say": [["nico", "Take the big one. The small one stays with me."], ["nico", "It's for \"I wish I could\". No street. You try finding that door."]]},
	"ni_first": {"at": "nico.bow", "first": true, "echo": "parcel", "need": ["ni_label"], "say": [["nico", "I've had it since the first day. I was early, obviously."], ["nico", "I rang every bell there was. Nobody by that name had moved in yet."]]},
	"ni_word": {"at": "nico.bow", "mood": "any", "echo": "parcel", "need": ["ni_first"], "say": [["nico", "The small one weighs nothing. I shook it. It sounded like a word."], ["nico", "Don't tell Vera I shook it."]]},
	"nico_deliver": {"at": "nico.bow", "first": true, "need": ["ni_first", "lu_yours"], "say": [["nico", "Lucia says your line stops at \"I wish I could\". ...Hold on. That's YOU?"], ["nico", "I've run past you every single day. Early. Every time."], ["nico", "The label says: at the end. I'll be there exactly when you are."]]},
	"ni_chairs": {"at": "nico.bow", "echo": "early", "say": [["nico", "I wished never to be late. Good wish, right?"], ["nico", "I've seen every party in the world. The chairs, mostly."]]},
	"ni_lace": {"at": "nico.bow", "echo": "alone", "say": [["nico", "My lace was open. That's the official version."], ["nico", "See you tomorrow? I'll be here yesterday."]]},
	"ni_h_dinner": {"at": "nico.bow", "mood": "home", "say": [["nico", "Good one. I have to go, I've got dinner at Margot's. At six."], ["nico", "I'm going to walk around the block until it IS six."]]},
	"ni_h_warm": {"at": "nico.bow", "mood": "home", "say": [["nico", "Yours is still in my jacket. It got warm lately."], ["nico", "I think it knows you're close."]]},
	# ---- you are on the floor
	"ni_l_up": {"at": "nico.lost", "mood": "any", "say": [["nico", "Hey. Up. You're on my schedule and I don't do blanks."], ["nico", "...Come on. I waited for you. I never wait."]]},
	"ni_l_before": {"at": "nico.lost", "mood": "any", "say": [["nico", "I get everywhere before it happens."], ["nico", "I'd really have liked to be early for this one."]]},
	"ni_l_seat": {"at": "nico.lost", "mood": "any", "say": [["nico", "See you on the next page. I'll be there first."], ["nico", "I'll keep you a seat. I'm good at empty seats."]]},
	# ---- in town. He has been everywhere, and just before you
	"ni_g_margot": {"at": "nico.talk", "mood": "any", "echo": "margot", "say": [["nico", "Margot said dinner at six. I was there at five."], ["nico", "Two plates on the table. She asked me to sit on the other side."]]},
	"ni_g_mira": {"at": "nico.talk", "mood": "any", "echo": "sisters", "say": [["nico", "Balloons for Mira again. She hugged me for nine minutes."], ["nico", "One place at that party has a name card. She won't let anybody sit there."]]},
	"ni_g_noor": {"at": "nico.talk", "mood": "any", "echo": "sisters", "say": [["nico", "Noor always looks at my mouth when I talk. I thought she liked me."], ["nico", "Then I said goodbye from behind her. Not even a blink."]]},
	"ni_g_ash": {"at": "nico.talk", "mood": "any", "echo": "ash", "say": [["nico", "Plant food for Ash. Well, for Doug. Doug signed for it."], ["nico", "There were forty trees behind him. He said they're just shy."]]},
	"ni_g_odette": {"at": "nico.talk", "mood": "any", "echo": "odette", "say": [["nico", "Odette interviewed me while I looked for a pen."], ["nico", "I'm \"a pleasure\" and \"unreachable\". I had that printed on a cup."]]},
	"ni_g_petra": {"at": "nico.talk", "mood": "any", "echo": "petra", "say": [["nico", "Petra makes me put her post down ten metres away. Regulations."], ["nico", "I waved. She waved with both arms. Best customer I have."]]},
	"ni_g_bianca": {"at": "nico.talk", "mood": "any", "echo": "bianca", "say": [["nico", "Bianca told me she never touched the thermostat."], ["nico", "I'd only said good morning."]]},
	"ni_g_goldie": {"at": "nico.talk", "mood": "any", "echo": "goldie", "say": [["nico", "Goldie pays me in shares. I own nine percent. Or ninety."], ["nico", "I've never seen a customer. But every week, half a ton of meat."]]},
	"ni_g_roxy": {"at": "nico.talk", "mood": "any", "echo": "roxy", "say": [["nico", "Roxy introduces herself every morning. I say \"nice to meet you\"."], ["nico", "I've met her four hundred times. It IS nice."]]},
	"ni_g_valentina": {"at": "nico.talk", "mood": "any", "echo": "valentina", "say": [["nico", "Somebody famous ordered shoes with very high heels. No name, a heart."], ["nico", "I didn't see anything. I don't think anybody ever does."]]},
	"ni_g_lucia": {"at": "nico.talk", "mood": "any", "echo": "lucia", "say": [["nico", "Lucia's leaving party was meant to be at noon. I brought the cake."], ["nico", "She's still filing. I ate the cake."]]},
	"ni_g_vera": {"at": "nico.talk", "mood": "any", "echo": "vera", "say": [["nico", "Vera read me the back of my own delivery slip. Out loud."], ["nico", "I asked what line nine means. She went completely pink."]]},
	"ni_g_ada": {"at": "nico.talk", "mood": "any", "echo": "ada", "say": [["nico", "One letter a week goes under the ground. Always the same sender."], ["nico", "The girl down there never writes back. She's kept the envelopes, though."]]},
	"ni_g_mimi": {"at": "nico.talk", "mood": "any", "echo": "mimi", "say": [["nico", "Three people say I delivered to them yesterday. I didn't."], ["nico", "Whoever it was got everything right. Except they stayed for tea."]]},
	"ni_g_lady": {"at": "nico.talk", "mood": "any", "echo": "lady", "say": [["nico", "The lady at the very end always asks if there's post for her."], ["nico", "A hundred thousand wishes out. Not one thank-you back. I checked."]]},
	# ---- and what has become of them since, see can()
	"ni_a_margot": {"at": "nico.talk", "mood": "any", "echo": "margot", "say": [["nico", "Margot sets three plates now. She counts them out loud."], ["nico", "I was only ten minutes early. I'm improving."]]},
	"ni_a_noor": {"at": "nico.talk", "mood": "any", "echo": "sisters", "say": [["nico", "Ear plugs for Noor. An hour later she gave me one back. One."], ["nico", "She said the left ear is for Mira."]]},
	"ni_a_petra": {"at": "nico.talk", "mood": "any", "echo": "petra", "say": [["nico", "Petra let me put her post down at eight metres today."], ["nico", "I've worked it out. I can hand it to her in spring."]]},
	"ni_a_bianca": {"at": "nico.talk", "mood": "any", "echo": "bianca", "say": [["nico", "Bianca held the door open for me. The DOOR."], ["nico", "I said, you're letting the cold out. She said, I know."]]},
	"ni_a_goldie": {"at": "nico.talk", "mood": "any", "echo": "goldie", "say": [["nico", "Goldie paid me today. Real coins. Nine. She'd counted twice."], ["nico", "Then her dragon ate the receipt."]]},
	"ni_a_roxy": {"at": "nico.talk", "mood": "any", "echo": "roxy", "say": [["nico", "Roxy said \"morning, Nico\" today. She knew my name."], ["nico", "First time in four hundred mornings. I was nearly late."]]},
	"ni_a_valentina": {"at": "nico.talk", "mood": "any", "echo": "valentina", "say": [["nico", "Valentina opened the door herself. In socks. No music."], ["nico", "I looked up this time. It took her a while to say something."]]},
	"ni_a_lucia": {"at": "nico.talk", "mood": "any", "echo": "lucia", "say": [["nico", "Lucia was just leaving. At five. With her coat on."], ["nico", "We went the same way for a bit. I've never walked that slowly."]]},
	"ni_a_ada": {"at": "nico.talk", "mood": "any", "echo": "ada", "say": [["nico", "The girl under the ground gave me a letter. One page."], ["nico", "I've never run that carefully."]]},
	"ni_a_lady": {"at": "nico.talk", "mood": "any", "echo": "lady", "say": [["nico", "The lady at the very end said no to me. I'd only asked for a pen."], ["nico", "She was so happy. She had three pens on her."]]},
	"ni_t_lights": {"at": "nico.talk", "mood": "home", "say": [["nico", "I stayed until the end of a party. Did you know they turn the lights on?"], ["nico", "Everybody looks terrible. It was the best part."]]},
	"ni_t_five": {"at": "nico.talk", "mood": "home", "say": [["nico", "I was four minutes late today. On purpose."], ["nico", "Somebody said \"finally\". I've been thinking about it all day."]]},
}

const BARKS := {
	"nico": {
		"pass": ["Early! Coming through! Early!", "Can't stop! Love the shoes!", "You're going the right way! Mostly!", "Tell Margot six! SIX!", "If anybody asks, I was here at noon!", "Careful round here! Or later! One of the two!"],
		"again": ["You again. I made time."],
		# ---- once he knows whose parcel it is, see Story.bark
		"h_pass": ["On time! Coming through! On time!", "Can't stop! I could! I won't!", "Is this what NOW looks like? Nice!", "I stopped for a sandwich! Me!"], "h_again": ["There you are. And I didn't have to wait."], "h_door": ["Take your time. I've got some now.", "Two minutes? Make it five."],
		"h_bow": ["Good one. I'll stay a second. ...That was it."], "h_busy": ["I've got an empty hour. Want half?", "Go on ahead. I'm watching a cloud. It's late."],
		"door": ["Okay. Clock's running. It's always running.", "Try to keep up. I'll go slow. I won't."], "grave": ["You looked bad last time. I'd already called for help. An hour before."],
		"turn": ["You're good. I'm going to have to be on time.", "Okay, jacket off. ...No, jacket on. Cooler."],
		"last": ["Two minutes are up. This is overtime.", "Last delivery of the day. All of it."],
		"bow": ["Gotta go. Keep the box.", "You won. Tell everybody. I'll tell them first."],
		"air": ["Air mail? That's extra.", "Come down. I don't do roofs."], "pale": ["You're slowing down. I notice that kind of thing.", "Hey. Breathe. Then dodge."],
		"down": ["Somebody get them up. I'm early, so there's time."], "many": ["A group order. Nice."], "dance": ["Okay. That's good. That's actually good."], "taunt": ["You'd have to catch me to say that."], "laugh": ["What? Is it the hat?"],
		"wave": ["Yeah, hi. Behind you."], "bow_to": ["Don't. I'll blush and drop something."], "plain": ["Nothing on the label, huh? Fresh off the line."],
		"cap": ["Nice cap. Finger on the front. There you go."], "jet": ["A jetpack. That's cheating. Where did you get it?"], "shell": ["A shell. Bold choice, for running."], "guitar": ["I've heard your encore. It's going to be great."], "cone": ["I jumped over that cone this morning."],
		"fell_hoa": ["You fought Margot? And she let you leave without a scarf?"], "fell_hermit": ["Mira says you left her party early. I'm so proud."], "fell_oldgrowth": ["Ash sends his regards. And a stick. I lost the stick."], "fell_headhunter": ["Odette asked me where you live. I said \"ahead\"."], "fell_burnrate": ["Goldie says you owe her. Everybody owes everybody. Relax."], "fell_bluescreen": ["Roxy's got a note about you. She read it to me. Twice."],
		"behind": ["Behind you.", "Other side.", "Nope. Here."], "sign": ["Sign here, please. No, HERE."], "signed": ["Thank you. Have a nice day.", "See? Easy."], "unsigned": ["Nobody home? I'll just leave it."], "fragile": ["This side up! ...Whoops."], "early": ["It got here before I threw it. Don't think about it."], "short": ["Short cut. Trust me."],
		"bell": ["Ding dong. I'll let myself in.", "Which door? The one that rings."], "hold": ["Hold this for me? Great. Bye.", "Don't put it down here. Anywhere but here."], "big": ["Oversize. Two people should carry this. I kick it.", "It fits through any door. Once."], "wrap": ["It's a gift! It's you!", "I always leave one side open. I'm not a monster."],
		"won": ["Catch me next time. I'll be back around."], "busy": ["That's all I've got. Ask me in the next town.", "Gotta run. ...In a minute. I'm early."],
	},
}
const WEAR := {"nico": [[Look.HAT, 2, "cap"], [Look.HAT, 9, "cone"], [Look.BACK, 5, "jet"], [Look.BACK, 7, "shell"], [Look.BACK, 4, "guitar"]]}

# ------------------------------------------------------------------ on the road
const FAST := 13.0             # metres a second. Whoever sprints is a little faster in the end
const LEG := 84.0              # so far he runs before he looks at his watch
const LOOKS := 1.7             # for so long
const NEAR := 5.5              # caught

class Runner extends Node3D:
	## Everybody gets the way he takes, once, and lets him run down it. Where he is follows from the time, so he is at the same place for all.
	var way: PackedVector2Array; var t := 0.0; var long := 0.0; var rig: Rig; var said := false; var step_t := 0.0; var was := Vector3.ZERO
	func _ready() -> void:
		var w: Dictionary = Story.WHO.nico; rig = Guise.of("nico"); rig.scale = Vector3.ONE * 1.12; add_child(rig); for i in way.size() - 1: long += way[i].distance_to(way[i + 1])
		var m := Mk.new(); box(m); var b := MeshInstance3D.new(); b.mesh = m.mesh(); b.material_override = rig.mat; b.position = Vector3(0, 0.23, 0.35); rig.parts.body.add_child(b)
		var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t(w.n); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.008; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.9; l.modulate = (w.c as Color).lightened(0.3); l.visibility_range_end = 90.0; add_child(l)
		_put(); was = position
	static func box(m: Mk) -> void: load("res://actors/guise/nico.gd").parcel(m, Vector3.ZERO, Vector3(0.52, 0.42, 0.28))
	func resting() -> bool: return fmod(t, LEG / FAST + LOOKS) > LEG / FAST
	func _put() -> void:
		var one := LEG / FAST + LOOKS; var far := floorf(t / one) * LEG + minf(fmod(t, one), LEG / FAST) * FAST; if far >= long: far = long
		for i in way.size() - 1:
			var d := way[i].distance_to(way[i + 1]); if far > d and i < way.size() - 2: far -= d; continue
			var p := way[i].lerp(way[i + 1], clampf(far / maxf(d, 0.01), 0.0, 1.0)); position = Vector3(p.x, World.I.height(p.x, p.y), p.y); return
	func _process(dt: float) -> void:
		var rest := resting(); t += dt; _put(); var o := position - was; was = position; var pl := Game.player; if o.length() > 0.01: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-o.x, -o.z), 1.0 - exp(-dt * 9.0))
		var d := pl.global_position.distance_to(global_position) if pl else 999.0; visible = d < 260.0; if not visible: return
		rig.animate(dt, 0.0 if rest else FAST); if rest: rig.arm.l = 0.8
		step_t -= dt; if step_t <= 0.0 and not rest: step_t = 0.06; Fx.p(position + Vector3(randf_range(-0.3, 0.3), 0.15, randf_range(-0.3, 0.3)), Vector3.UP * 0.6, Color("3fe0c0"), 0.9, 0.34, 0.05)
		if d < 110.0 and fmod(t, 1.6) < dt: Fx.shell(position + Vector3.UP * 0.2, 2.6, Color("3fe0c0", 0.7), 0.9, true)
		if d < 26.0 and not said: said = true; Sfx.at("swing", position, 2.0, 0.8); Story.bark("nico", "pass")

var run: Runner
var next := 210.0              # host: seconds until he comes past
var fight := false             # host: he is fighting you right now
var _ways := {}                # host: edge -> the road along it, on this map
var _map := -1

const HOME := {"margot": "street", "lady": "claude"}      # what it is about -> whose story that is, where they have different names
var lax := false               # for a test that has to find everything
func waits(f: String) -> bool: return SCENES.keys().any(func(k): return k.begins_with("ni_g_") and not Story.got.has(k) and HOME.get(SCENES[k].echo, SCENES[k].echo) == f)
func can(k: String) -> bool:
	## He knows who has changed. VERA and MIMI are as they were.
	if lax or not (k.begins_with("ni_g_") or k.begins_with("ni_a_")): return true
	var e: String = SCENES[k].echo; if e in ["vera", "mimi"]: return true
	return Story.home(HOME.get(e, e)) == k.begins_with("ni_a_")

static func trace(p: Vector2, q: Vector2) -> PackedVector2Array:
	## The road between two places. It winds to both sides of the straight line, and the map only knows how far from a road somewhere is, so this looks for
	## the best way through that.
	const W := 24; var n := maxi(int(p.distance_to(q) / 12.0), 3); var s := (q - p).orthogonal().normalized(); var cost := []; var from := []; var D := World.I.data
	for i in n + 1:
		var row := PackedFloat32Array(); var back := PackedInt32Array(); row.resize(2 * W + 1); back.resize(2 * W + 1)
		for k in 2 * W + 1:
			if i in [0, n]: row[k] = 0.0 if k == W else 1e9
			else: var x := p.lerp(q, float(i) / n) + s * (k - W) * 4.0; row[k] = pow(D.road(x.x, x.y), 2.0)
			if i == 0: continue
			var best := 1e18; for j in range(maxi(k - 3, 0), mini(k + 4, 2 * W + 1)): var c: float = cost[i - 1][j] + (k - j) * (k - j) * 1.5; if c < best: best = c; back[k] = j
			row[k] += best
		cost.append(row); from.append(back)
	var out := PackedVector2Array(); out.resize(n + 1); var k := W
	for i in range(n, -1, -1): out[i] = p.lerp(q, float(i) / n) + s * (k - W) * 4.0; k = from[i][k]
	return out if cost[n][W] < 60.0 * n else PackedVector2Array()
func _survey() -> void:
	## One road at a time, long before he needs any of them: all at once would be a stop you can feel.
	if _map != Geo.map: _map = Geo.map; _ways.clear()
	var l := WorldGen._edges(); for i in l.size(): if not _ways.has(i): _ways[i] = trace(l[i][0], l[i][1]); return
func roads(near: Vector2, r := 130.0) -> Array:
	## Those that somebody at this place could see him on.
	if _map != Geo.map: _map = Geo.map; _ways.clear()
	var out := []; var l := WorldGen._edges()
	for i in l.size():
		var a: Vector2 = l[i][0]; var b: Vector2 = l[i][1]; if Geometry2D.get_closest_point_to_segment(near, a, b).distance_to(near) > r + 60.0: continue
		if not _ways.has(i): _ways[i] = trace(a, b)
		if Array(_ways[i]).any(func(x): return x.distance_to(near) < r): out.append(_ways[i])
	return out
func route(p: Vector2) -> PackedVector2Array:
	## From somewhere out of sight, past this place and on.
	var l := roads(p); l.shuffle()
	for w: PackedVector2Array in l:
		var k := 0; for i in w.size(): if w[i].distance_to(p) < w[k].distance_to(p): k = i
		var ways := [w.slice(maxi(k - 9, 0), k + 34)]; var r := w.duplicate(); r.reverse(); var j := w.size() - 1 - k; ways.append(r.slice(maxi(j - 9, 0), j + 34)); ways.shuffle()
		for q: PackedVector2Array in ways: if q.size() > 12 and q[0].distance_to(p) > 45.0: return q
	return PackedVector2Array()
func town_spot(t: Dictionary) -> Vector3:
	## A free place where people walk by.
	var y := World.I.height(t.p.x, t.p.y)
	for i in 40:
		var o := Vector2.from_angle(randf() * TAU) * randf_range(9.0, 24.0); var q := Vector2(t.p.x + o.x, t.p.y + o.y); if [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)].any(func(v): return World.I.blocked(q.x + v.x, q.y + v.y)): continue
		var h := World.I.height(q.x, q.y); if absf(h - y) < 4.0 and absf(World.I.ground_ray(Vector3(q.x, h, q.y), 9.0) - h) < 0.6: return Vector3(q.x, h, q.y)
	return Vector3.INF

func beaten() -> bool: return Story.x("nico_beat") > 0 or Story.home(id)
func tick() -> void:
	if is_instance_valid(run) and (not Story.on() or run.t * FAST > run.long * (1.0 + LOOKS * FAST / LEG)): _off()
	if not Net.is_host: return
	var b := Game.boss; if is_instance_valid(b): fight = b.type == "nico"; return
	if not Story.on() or Game.player.down: return
	if fight: fight = false; next = 150.0; Story.bark("nico", "won")      # he has won, and he does not wait
	var at = Story.page.get("near", {}).get("nico"); var l := Game.players().filter(func(p): return Geo.where(p.global_position) == 0)
	if at is Array:
		var q := Vector3(at[0], at[1], at[2]); if str(at[3]) == "" and not l.any(func(p): return p.global_position.distance_to(q) < 170.0): Story.leave("nico")
	elif beaten() and not is_instance_valid(run): for p in l: for t in Geo.TOWNS: if t.p.distance_to(Vector2(p.global_position.x, p.global_position.z)) < t.r + 45.0:
		var q := town_spot(t); if q.is_finite(): Story.visit("nico", q); return
	next -= 0.5; if next > 0.0: _survey()
	if next > 0.0 or at is Array or l.is_empty() or is_instance_valid(run) or not Story.calm(12.0): return
	next = 20.0; var who: Node3D = l.pick_random(); var w := route(Vector2(who.global_position.x, who.global_position.z)); if w.is_empty(): return
	next = randf_range(230.0, 380.0) if beaten() else randf_range(140.0, 220.0); Story.tell_all(id, "run", [w]); Game.later(4.5, func(): if is_instance_valid(run): Story.cue("nico.pass"))
func fell(b: Boss) -> void: if b.type == "nico": fight = false; Story.put("nico_beat", int(Story.x("nico_beat")) + 1); next = 420.0
func heard(k: String) -> void: if k == END: Game.later(Story.secs(k) + 2.6, func(): Game.toast(Loc.t("There is a parcel with your name on it"), WHO.nico.c, "door", Loc.t("Nico will bring it. At the very end, and not a minute early.")))
func clear() -> void: _off(); fight = false; next = 210.0
func _off() -> void:
	if is_instance_valid(run): run.queue_free()
	run = null

func offer(p: Player, d: float, near: Dictionary) -> Dictionary:
	if not is_instance_valid(run) or is_instance_valid(Game.boss) or run.global_position.distance_to(p.global_position) > minf(NEAR, d + 2.0): return near
	return {"nico": true, "text": Loc.t("Catch Nico")}
func use(near: Dictionary) -> bool:
	if not near.has("nico"): return false
	Story.ask(id, "catch"); return true
func ask(from: int, op: String, _a: Array) -> void:
	var p := Game.peer_node(from); if op != "catch" or p == null or not is_instance_valid(run) or is_instance_valid(Game.boss) or run.global_position.distance_to(p.global_position) > 16.0: return
	var q := run.global_position; Story.tell_all(id, "stop"); var duel := int(Story.x("nico_beat")) == 0; Story.visit("nico", q, "nico" if duel else ""); if duel: Story._dare("nico")
func tell(op: String, a: Array) -> void:
	_off(); if op != "run" or a.is_empty() or not a[0] is PackedVector2Array or a[0].size() < 2 or a[0].size() > 200: return
	run = Runner.new(); run.way = a[0]; World.I.get_parent().add_child(run)
func talk(who: String) -> void:
	## Something new in every town.
	var at := str(Story.page.get("near", {}).get(who)); if Story.page.get("nico_at", "") != at: Story.page["nico_at"] = at; Story.page.erase("chat_" + who)
	Story.chat(who)
