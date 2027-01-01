extends Tale
## ASH cut down trees for the paper mill from the day he was sixteen, and one day wished that he could take it all back. All of them came back, at once,
## and now they follow him around. He cannot put the axe down, and there is one tree he only talks about when he has to.

const WHO := {"ash": {"n": "Ash", "guise": "ash", "title": "ASH, THE LAST LUMBERJACK", "sub": "He is very sorry about this", "c": Color("e08a4a"), "pitch": 0.6, "hint": "He works in The Whisperwood. Ask any tree. They all know him."}}
const END := "ash_ground"
const BOSS := {"oldgrowth": {"file": "ash", "acts": [["ash_round", "ash_timber", "ash_fetch", "ash_pile", "ash_shake", "ash_split"], ["ash_top", "ash_logs", "ash_like", "ash_stumps", "ash_lee", "ash_reach"]], "ink": [Barrage.PETAL, 8, 1],
	"info": {"r": 1.6, "h": 2.4, "sp": 15.0}, "counter": {"air": "ash_branch", "far": "ash_top"}, "anger": ""}}
const PLACE := {"ash.door": "Before he starts", "ash.bow": "When he is beaten", "ash.lost": "When he beats you", "ash.call": "Somewhere between the trees", "ash.talk": "Resting, somewhere on the way", "ash.hedge": "At a hedge in Mellow Springs"}

const SCENES := {
	# ---- before he starts
	"ash_sorry": {"at": "ash.door", "echo": "sorry", "say": [["ash", "Oh. Hello. Sorry. I'm about to hit you."], ["ash", "I say it first. Afterwards people don't listen."]]},
	"ash_weather": {"at": "ash.door", "echo": "axe", "say": [["ash", "Nice weather."], ["ash", "...That was all I had. Sorry. Shall we?"]]},
	"ash_this": {"at": "ash.door", "echo": "doug", "say": [["ash", "This is Doug. He goes over there. He bruises."], ["ash", "Please don't walk near him. I get quick."]]},
	"ash_hand": {"at": "ash.door", "echo": "axe", "need": ["ash_weather"], "say": [["ash", "I'd put the axe down, but my hand won't."], ["ash", "I've slept with it. I've eaten soup with it."]]},
	"ash_back": {"at": "ash.door", "echo": "mill", "need": ["ash_sorry"], "say": [["ash", "Eight years of trees, all back in one morning."], ["ash", "They landed on the mill. They were so happy to see me."]]},
	"ash_young": {"at": "ash.door", "echo": "mill", "need": ["ash_back"], "say": [["ash", "I was sixteen. They gave me an axe and a sandwich."], ["ash", "I was good at it. That's the bit I don't like."]]},
	"ash_her": {"at": "ash.door", "echo": "hill", "need": ["ash_weather"], "say": [["ash", "There was one on the hill. I ate my lunch under her."], ["ash", "One day she was on my list. I finished my sandwich first."]]},
	"ash_paper": {"at": "ash.door", "echo": "hill", "need": ["ash_her"], "say": [["ash", "A girl wrote my wish into a big book. Neat hands."], ["ash", "I knew the paper. I'd know her anywhere."]]},
	"ash_free": {"at": "ash.door", "mood": "home", "say": [["ash", "I can put it down now. Look. Down. Up. Down."], ["ash", "...Up. Sorry in advance."]]},
	"ash_fence": {"at": "ash.door", "mood": "home", "say": [["ash", "Doug's got a fence now, so I can really swing."], ["ash", "You've got no fence. Sorry. I did think about it."]]},
	# ---- he has lost
	"ash_judge": {"at": "ash.bow", "echo": "doug", "say": [["ash", "Is Doug all right? Are you all right?"], ["ash", "In that order. Sorry. He's smaller."]]},
	"ash_storm": {"at": "ash.bow", "echo": "sorry", "say": [["ash", "You hit like a storm. I mean that kindly."], ["ash", "Storms take the weak ones and never make a list."]]},
	"ash_margot": {"at": "ash.bow", "echo": "hedge", "say": [["ash", "I do Margot's hedge on Thursdays. I cry a bit."], ["ash", "She says it's pollen. Then she brings casserole."]]},
	"ash_names": {"at": "ash.bow", "echo": "mill", "need": ["ash_back"], "say": [["ash", "They've all got names. I gave them names."], ["ash", "After. I only ever thought of it after."]]},
	"ash_finger": {"at": "ash.bow", "echo": "axe", "need": ["ash_hand"], "say": [["ash", "Did you see that? One finger let go."], ["ash", "...No. It's back. Hello, finger."]]},
	"ash_nut": {"at": "ash.bow", "echo": "hill", "need": ["ash_her"], "say": [["ash", "She'd dropped a nut in my lunch box. I found it at home."], ["ash", "I put it in a pot. I called him Doug."]]},
	"ash_type": {"at": "ash.bow", "echo": "doug", "need": ["ash_nut"], "say": [["ash", "He wants to be in the ground. He's too big for the pot."], ["ash", "But then somebody could come with an axe. I know the type."]]},
	"ash_ground": {"at": "ash.bow", "first": true, "need": ["ash_paper", "ash_type"], "say": [["ash", "Hold this axe for me? Both hands. ...Thanks."], ["ash", "In you go, Doug. Mind your toes."], ["ash", "Oh. Look at that. My hands are empty."]]},
	"ash_clap": {"at": "ash.bow", "mood": "home", "say": [["ash", "Good one! Doug clapped. It was wind, but still."]]},
	"ash_again": {"at": "ash.bow", "mood": "home", "say": [["ash", "You always come back."], ["ash", "That's my favourite thing about trees, too."]]},
	# ---- you have lost to him
	"ash_moss": {"at": "ash.lost", "mood": "any", "say": [["ash", "Oh no. Oh no, no. Sorry. I'll put you on the moss."], ["ash", "Everybody gets up again on the moss."]]},
	"ash_win": {"at": "ash.lost", "mood": "any", "say": [["ash", "I never know what to say when I win."], ["ash", "...Nice weather?"]]},
	"ash_eyes": {"at": "ash.lost", "mood": "any", "say": [["ash", "Doug, don't look."], ["ash", "I'll sit here till you wake up. I'm good at sitting."]]},
	# ---- somewhere between the trees, before you have seen him
	"ash_with": {"at": "ash.call", "echo": "sorry", "say": [["ash", "Hello? If the trees are moving, they're with me. Sorry!"], ["ash", "If one follows you home, just walk it back."]]},
	"ash_lunch": {"at": "ash.call", "echo": "hill", "say": [["ash", "Is somebody there? I've got half a sandwich over."], ["ash", "I'll leave it on the stump. I won't come closer."]]},
	"ash_count": {"at": "ash.call", "echo": "mill", "need": ["ash_back"], "say": [["ash", "Forty-one, forty-two... Linda, stand still."], ["ash", "...One, two, three..."]]},
	"ash_leaf": {"at": "ash.call", "mood": "home", "say": [["ash", "Morning! Doug's got a leaf! A NEW one!"], ["ash", "That's all. Carry on."]]},
	# ---- later that day, somewhere else
	"ash_sleep": {"at": "ash.talk", "echo": "mill", "say": [["ash", "Shh. They've all fallen asleep. Listen."], ["ash", "I used to think a quiet forest meant I was finished."]]},
	"ash_talk": {"at": "ash.talk", "echo": "sorry", "say": [["ash", "I practised this. How are you. Fine. And you."], ["ash", "...I never got further than that. How are you?"]]},
	"ash_five": {"at": "ash.talk", "echo": "axe", "say": [["ash", "Odette asked where I see myself in five years."], ["ash", "I said, with my hands free."]]},
	"ash_petra": {"at": "ash.talk", "echo": "doug", "say": [["ash", "Petra measured my trees. Twenty-six are standing illegally."], ["ash", "I told them. They didn't sit down."]]},
	"ash_key": {"at": "ash.talk", "echo": "mill", "need": ["ash_young"], "say": [["ash", "I've still got the key to the mill. There's no door."], ["ash", "There's a birch in the canteen. She looks well."]]},
	"ash_ankle": {"at": "ash.talk", "mood": "home", "say": [["ash", "I eat my lunch under him. He shades my left foot."], ["ash", "Give him a hundred years. I'm not busy."]]},
	"ash_photos": {"at": "ash.talk", "mood": "home", "say": [["ash", "Want to see photos of Doug? I've got ninety."], ["ash", "He's got three leaves. So that's thirty each."]]},
	"ash_left": {"at": "ash.hedge", "mood": "any", "echo": "hedge", "say": [["ash", "A bit off the left. Sorry. A bit off the left. Sorry."]]},
	"ash_order": {"at": "ash.hedge", "mood": "any", "echo": "hedge", "say": [["ash", "Margot says there's casserole and I'm to sit down."], ["ash", "Nobody's ever told me to stop before."]]},
}

const BARKS := {"ash": {
	"again": ["Oh, it's you! Sorry. Same as last time."], "grave": ["You're up! I put you on moss. Did it help?", "Last time was too hard. I felt awful. Doug didn't eat."],
	"door": ["Sorry. Really. Right, here goes.", "Doug, eyes shut."],
	"turn": ["Oh no. They've woken up. ALL of them.", "Sorry! They get like this when I'm losing!"],
	"last": ["Everybody? Now? ...Everybody, then. Sorry!"], "bow": ["Good. That's good. I'll sit down.", "Well done. Sorry about the holes."],
	"air": ["Come down? Please? I get dizzy for you.", "Birds go up there. You've got no feathers."], "pale": ["You're bleeding. There's moss for that.", "Do you want a minute? You can have a minute."],
	"down": ["Oh no. Somebody help them. My hands are full."], "h_down": ["Somebody help them! Wait. I can. I've got hands!"], "many": ["Oh, a group. I'm bad at groups.", "Doug, look, people! Don't be shy."],
	"dance": ["Oh! Is that... can I? No. Axe.", "The trees like that one. Look at Linda."], "h_dance": ["Can I? I can. I CAN. Linda, watch!"], "taunt": ["That's fair.", "The beeches say worse when it rains."], "laugh": ["Ha. What is it? I like jokes. After."],
	"wave": ["Hello! Oh, not with the axe hand. Sorry!"], "h_wave": ["Hello! Look, both hands!"], "bow_to": ["No, no, get up. You'll get grass on you."],
	"plain": ["Good plain boots. You'll last."], "nest": ["Somebody lives on you! Congratulations."], "flower": ["Is that one still alive? Does it have water?"], "straw": ["Nice hat. Used to be grass, that."],
	"lumber": ["Good overalls. Check the pockets. There's usually a sandwich."], "sword": ["That's a big sword. Can you put yours down?"], "h_sword": ["That's a big sword. Try putting it down. It's lovely."], "chef": ["Do you cook? I've only got a sandwich."],
	"fell_hoa": ["You beat Margot? I'd better do the hedge. That cheers her up."], "fell_hermit": ["Mira hugged me once. She got sap on her dress. She cried."], "fell_headhunter": ["Odette says I'm overqualified. I hit trees."], "fell_abszero": ["Bianca says I touched the thermostat. I've got no thermostat. I've got trees."],
	"doug": ["Not Doug! Sorry! Not DOUG!", "Mind his leaves! PLEASE!", "He's only little!"], "h_doug": ["That fence is for YOU!", "Mind his leaves! PLEASE!", "He's only just got settled!"], "dizzy": ["Whoo. Hang on. Two of you. Hang on.", "Everything's still going round. Sorry."], "open": ["It's meant to come back. It never does."], "knot": ["Ah. Knot. Step aside!"],
	"s_round": ["They just follow me! I never asked!", "Sorry. Don't let them fence you in."], "s_timber": ["Sorry, Linda. TIMBER!", "Mind the... mind the... TIMBER!"], "s_fetch": ["It'll come back. Probably. Duck when it does.", "I'll just throw this and get it. Stay there."],
	"s_pile": ["Sorry! That's for the winter!", "Mind your head. Both ways."], "s_shake": ["They're ticklish! Jump over it, they like that!"], "s_split": ["Hold still. It's easier if you hold still."],
	"s_top": ["I can't stop once I... WHOA!"], "s_logs": ["Rolling! Hop, hop, hop! You're good at this!"], "s_like": ["Oh. They like YOU now. Sorry.", "Keep walking! They only want to be near you!"], "s_stumps": ["Excuse me. I need to get up high.", "Hup! Sorry! Hup! Sorry!"],
	"s_lee": ["Get behind her! She always kept the wind off me."], "s_reach": ["Come closer! No, closer! It's a long axe!"], "s_branch": ["That branch won't hold you! It told me!"], "s_all": ["Sorry! Sorry! SORRY!"],
	"busy": ["Doug says hello. I also say hello.", "Nice weather. Still.", "Sorry, I've run out of talking."],
}}
const WEAR := {"ash": [[Look.HAT, 19, "nest"], [Look.HAT, 13, "flower"], [Look.HAT, 4, "straw"], [Look.HAT, 10, "chef"], [Look.BACK, 6, "sword"], [Look.OUTFIT, 3, "lumber"]]}

# ------------------------------------------------------------------ where he turns up
const FAR := 130.0             # from his clearing, before he turns up again
const GONE := 260.0            # and from you, before he moves on
var fenced := false; var shown := false

static func doug(planted := false) -> ArrayMesh:
	## The sapling, in his pot. Or in the ground, with a fence and his scarf. How he looks is in actors/guise/ash.gd.
	var m := Mk.new(); load("res://actors/guise/ash.gd").doug(m, not planted); if not planted: return m.mesh()
	m.cyl(Vector3(0, 0.03, 0), 0.62, 0.5, 0.1, Color("5a4030"), 9); m.ball(Vector3(0, 0.05, 0), Vector3(0.3, 0.1, 0.3), Color("6a4a34"), 8, 5); m.cyl(Vector3(0, 0.34, 0.0), 0.06, 0.055, 0.09, Color("3f9ccf"), 7); m.at(Vector3(0.05, 0.27, -0.055), Vector3(0, 0, 0.2)); m.box(Vector3.ZERO, Vector3(0.06, 0.14, 0.03), Color("3f9ccf")); m.at()
	for i in 10:
		var a := i * TAU / 10.0 + 0.3; m.at(Vector3(sin(a) * 0.9, 0.0, cos(a) * 0.9), Vector3(0, a, 0)); m.box(Vector3(0, 0.22, 0), Vector3(0.13, 0.5, 0.05), Color("f4e8d4")); m.box(Vector3(0, 0.51, 0), Vector3(0.13, 0.09, 0.05), Color("f4e8d4"), 0.1); var z := a + TAU / 20.0; m.at(Vector3(sin(z) * 0.855, 0.26, cos(z) * 0.855), Vector3(0, z, 0)); m.box(Vector3.ZERO, Vector3(0.58, 0.07, 0.03), Color("d9c4a0"))
	m.at(Vector3(0, 0.3, -0.96), Vector3(0.05, 0, 0.06)); m.box(Vector3.ZERO, Vector3(0.62, 0.24, 0.05), Color("a06a3c")); Guise.word(m, "DOUG", Vector3(0, 0.3, -0.995), 0.034, Color("fff0d0")); return m.mesh()

func fell(b: Boss) -> void: if b.type == "oldgrowth": Story.put("ash_n", 0)
func heard(k: String) -> void:
	if k == END: Game.later(Story.secs(k) + 1.6, func(): Game.toast(Loc.t("Doug is in the ground"), WHO.ash.c, "heartwood", Loc.t("Three leaves and a very good view.")))
var since := 99.0              # seconds they have been out of sight
func step(_dt: float) -> void:      # once Doug is in the ground there is a watering can on his back, wherever you see him
	var k := Story.home(id); if k == shown: return
	shown = k; Story.WHO["ash"] = WHO.ash.merged({"guise": "ash:home"}, true) if k else WHO.ash; if Game.ui and Game.ui.talk.faces.has("ash"): Game.ui.talk.portrait("ash")
func tick() -> void:
	_doug(); if not Net.is_host or not Story.on(): return
	var there = Story.page.near.get("ash"); var beaten: bool = Game.bosses_down.has("oldgrowth")
	if is_instance_valid(Game.boss):
		if there is Array and Game.boss.type == "oldgrowth": Story.leave("ash")      # there is only one of him
		return
	since += 0.5; var p := Game.player.global_position; var n: int = Story.x("ash_n"); var a := Geo.arena("hoa"); var mid := Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y)
	if there is Array:
		if Vector3(there[0], there[1], there[2]).distance_to(p) > GONE: Story.leave("ash"); since = 0.0
	elif Game.bosses_down.has("hoa") and Story.n.get("ash", 0) > 0 and int(Story.x("ash_hedge")) == 0 and p.distance_to(mid) < 120.0 and _idle(): Story.put("ash_hedge", 1); Story.visit("ash", Story.by(mid, 12.0, 22.0))      # as soon as she has fallen, if you know him: you may never come back here
	elif beaten and n < 3 and Geo.where(p) == 0 and p.distance_to(World.I.stand(Geo.arena("oldgrowth"))) > FAR and since > 60.0 and _idle(): Story.put("ash_n", n + 1); Story.visit("ash", Story.by(p + Vector3(Game.player.velocity.x, 0, Game.player.velocity.z).limit_length(1.0) * 26.0, 5.0, 14.0))
	if not beaten and Story.in_biome(Geo.B.FOREST) and Story.calm(30.0): Story.cue("ash.call")
func _doug() -> void:
	## He has Doug on his back. Once Doug is planted, Doug is in the ground next to him, wherever that is.
	var v = Story.here.get("ash"); if not is_instance_valid(v): return
	var home := Story.home(id); if v.has_meta("doug") and fenced == home: return
	if v.has_meta("doug"): v.get_meta("doug").queue_free()
	for q in v.get_children(): if q is Label3D: q.position.y = 3.0      # over the leaves
	if v.rig.parts.has("doug"): v.rig.parts.doug.visible = not home
	fenced = home; var n := MeshInstance3D.new(); v.add_child(n); v.set_meta("doug", n); if home: n.mesh = doug(true); n.material_override = ShaderMaterial.new(); n.material_override.shader = load("res://shaders/actor.gdshader"); n.position = Vector3(1.7, 0, 0.3); n.scale = Vector3.ONE * 1.4
func _idle() -> bool: var p := Game.player; return not p.down and p.fire_t > 5.0 and p.hurt_t > 5.0      # he does not walk into the middle of something. Others may well be talking
func talk(who: String) -> void:
	## One thing to tell for every place he turns up in.
	var k := "%s %s" % [Story.x("ash_n"), Story.x("ash_hedge")]; if Story.page.get("ash_told", "") != k: Story.page["ash_told"] = k; Story.page.erase("chat_ash")
	var a := Geo.arena("hoa"); var hedge: bool = Story.here[who].position.distance_to(Vector3(a.p.x, Story.here[who].position.y, a.p.y)) < 40.0
	if hedge and not Story.page.has("chat_ash"): var q := Story.pick("ash.hedge", [Story.got]); if q != "": Story.page["chat_ash"] = true; Story.play(q); return
	Story.chat(who)
