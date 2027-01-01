extends Tale
## MIMI wished to be somebody. Nobody asked who, so she has been everybody since: their faces, their voices, their best lines, each of them slightly wrong. She
## was the light on the hook of a fish that nobody could tell from a friend. What is hers and nobody else's: she hums, and always gets the same note wrong.

const WHO := {
	"mimi": {"n": "Mimi", "guise": "mimi", "title": "MIMI, SOMEBODY YOU KNOW", "sub": "Tell her who you want", "c": Color("ff6af0"), "pitch": 1.2, "hint": "She is on the hook of something large in The Deep End."},
	"notmargot": {"n": "Margot?", "guise": "margot:fake", "c": Color("5fae7a"), "pitch": 1.1, "hint": "Margot, but not quite. She was in the wrong place, and very friendly."},
	"notnico": {"n": "Nico?", "guise": "nico:fake", "c": Color("ff8a3d"), "pitch": 1.14, "hint": "Nico, but not quite. He had time for you."},
}
const END := "ib_quote"
const BOSS := {"deepfake": {"file": "mimi", "acts": [["sonar", "school", "chomp", "ink", "gulp", "lamps"], ["mimi_margot", "mimi_bianca", "mimi_valentina", "mimi_ada", "mimi_you", "mimi_fetch", "mimi_hum", "mimi_nobody"]], "counter": {"far": "chomp"}}}
const PLACE := {"mimi.door": "When she lets go of the hook", "mimi.bow": "When she is beaten", "mimi.lost": "When she beats you", "mimi.talk": "When she has come ashore", "notmargot.talk": "Somewhere on the way", "notnico.talk": "Somewhere on the way"}

const SCENES := {
	# ---- the lamp has come off
	"i_lamp": {"at": "mimi.door", "echo": "fish", "say": [["mimi", "Don't mind the fish. He thinks I'm his lamp."], ["mimi", "I was, for a while. I was a REALLY good lamp."]]},
	"i_know": {"at": "mimi.door", "echo": "face", "say": [["mimi", "Hi! It's me! You know me!"], ["mimi", "Who did you think of just now? I can do that one."]]},
	"i_order": {"at": "mimi.door", "echo": "lines", "say": [["mimi", "\"Two plates! Get ON my lawn!\""], ["mimi", "That's Margot. That's her exactly. Isn't it?"]]},
	"i_party": {"at": "mimi.door", "echo": "party", "say": [["mimi", "I went to Mira's party as eleven different people."], ["mimi", "She hugged every one of me."]]},
	"i_wish": {"at": "mimi.door", "echo": "wish", "say": [["mimi", "I wished to be somebody. She wrote it down very neatly."], ["mimi", "She didn't ask who."]]},
	"i_like": {"at": "mimi.door", "echo": "party", "need": ["i_party"], "say": [["mimi", "Somebody at the party asked me what I'm like."], ["mimi", "I said: like who?"]]},
	"i_lent": {"at": "mimi.door", "echo": "face", "need": ["i_know"], "say": [["mimi", "I had a face of my own once. I lent it to somebody."], ["mimi", "It's fine. They needed one for an interview."]]},
	"i_walk": {"at": "mimi.door", "echo": "face", "need": ["i_wish"], "say": [["mimi", "I've got your walk already. Do you want to see it?"], ["mimi", "People always stay a bit longer when I'm them."]]},
	"i_home": {"at": "mimi.door", "mood": "home", "say": [["mimi", "It's me! Only me. I practised all morning."], ["mimi", "...Okay. One Margot. For old times."]]},
	"i_name": {"at": "mimi.door", "mood": "home", "say": [["mimi", "He has a name now, the fish. He wanted Lamp."], ["mimi", "That was my old job. I said he could have it."]]},
	# ---- she has lost
	"ib_wait": {"at": "mimi.bow", "echo": "lines", "say": [["mimi", "Wait. I can do a better one. Wait."], ["mimi", "...No. That was all of them."]]},
	"ib_say": {"at": "mimi.bow", "echo": "lines", "say": [["mimi", "\"Meeting adjourned!\" No. \"Next ticket!\" No."], ["mimi", "What do I say when I'm the one who lost?"]]},
	"ib_fish": {"at": "mimi.bow", "echo": "fish", "say": [["mimi", "Did you like any of them? You can tell me which."], ["mimi", "It's all right if it was the fish."]]},
	"ib_hum": {"at": "mimi.bow", "echo": "hum", "first": true, "need": ["i_wish"], "say": [["mimi", "The humming? That isn't anybody. That just comes out."], ["mimi", "Sorry. It goes wrong in the same place every time."]]},
	"ib_noor": {"at": "mimi.bow", "echo": "hum", "first": true, "need": ["ib_hum"], "say": [["mimi", "Noor watched me hum once. She couldn't hear a thing."], ["mimi", "She said: nice face. Whose?"]]},
	"ib_quote": {"at": "mimi.bow", "first": true, "need": ["ib_noor", "i_like"], "say": [["mimi", "You're humming. That's mine. That's MY wrong note!"], ["mimi", "Nobody ever copied ME before."], ["mimi", "...Again? Please?"]]},
	"ib_soup": {"at": "mimi.bow", "mood": "home", "say": [["mimi", "I said something yesterday that nobody had said before."], ["mimi", "I said: I don't like olives. And I DON'T! I checked!"]]},
	"ib_see": {"at": "mimi.bow", "mood": "home", "need": ["c_nearly"], "say": [["mimi", "Same time tomorrow? That's a Thea. I asked first."], ["mimi", "She says I can keep it."]]},
	# ---- you have lost to her
	"il_get": {"at": "mimi.lost", "mood": "any", "say": [["mimi", "Get up? I can't play you lying down."], ["mimi", "I'd only be a pair of shoes."]]},
	"il_cold": {"at": "mimi.lost", "mood": "any", "say": [["mimi", "\"You'll catch a cold.\" That's what you say, isn't it?"], ["mimi", "It's supposed to help. Is it helping?"]]},
	"il_now": {"at": "mimi.lost", "mood": "any", "say": [["mimi", "Don't go. I'd nearly got your voice right."]]},
	# ---- she has come out of the water
	"it_quiet": {"at": "mimi.talk", "echo": "face", "say": [["mimi", "I'm not being anybody right now."], ["mimi", "It's very quiet in here."]]},
	"it_say": {"at": "mimi.talk", "echo": "lines", "say": [["mimi", "Say something. Anything. I won't use it."], ["mimi", "...I might use it."]]},
	"it_wink": {"at": "mimi.talk", "echo": "lines", "say": [["mimi", "Valentina says stealing a wink is a crime."], ["mimi", "Then she winked. So now I have two."]]},
	"it_eleven": {"at": "mimi.talk", "mood": "home", "say": [["mimi", "I told Mira it was me. All eleven."], ["mimi", "She hugged me eleven times. She'd kept count."]]},
	"it_gull": {"at": "mimi.talk", "mood": "home", "say": [["mimi", "I hummed out here this morning. Forty gulls left."], ["mimi", "One stayed. I don't even know who he thinks I am."]]},
	# ---- somebody you know, in the wrong place
	"im_park": {"at": "notmargot.talk", "mood": "any", "say": [["notmargot", "Good evening, citizen! It is I, Margot. I love parking."], ["notmargot", "Do walk on the grass. Everybody does."]]},
	"im_fine": {"at": "notmargot.talk", "mood": "any", "say": [["notmargot", "You are fined! How many fines would you like?"], ["notmargot", "...Is it not up to you? It should be up to you."]]},
	"im_hedge": {"at": "notmargot.talk", "mood": "any", "say": [["notmargot", "I miss my hedge. And I trim my sister. Weekly."], ["notmargot", "Why are you laughing? Tell nobody. Is that right?"]]},
	"in_late": {"at": "notnico.talk", "mood": "any", "say": [["notnico", "Hey. It's Nico. Sorry I'm late."], ["notnico", "...He's never late, is he? Forget you saw me."]]},
	"in_rock": {"at": "notnico.talk", "mood": "any", "say": [["notnico", "Parcel for you. It's a rock."], ["notnico", "I didn't know what goes in them. I wrapped it, though."]]},
	"in_run": {"at": "notnico.talk", "mood": "any", "say": [["notnico", "Got to run. I'm early for the next one."], ["notnico", "Which way do I usually run?"]]},
}

const BARKS := {
	"mimi": {
		"house": ["Hey! It's me! Over here!", "Come closer. You know me. Everybody does.", "Don't look at what's behind me. It's nothing."],
		"again": ["You came back! For which one of me?", "It's you! I was you last week. People loved it.", "Hey! It's me again! And you're you again!"],
		"grave": ["I was you for a day, while you were dead. You were great.", "You died! I did a speech. As you. Everybody cried."],
		"door": ["Look at me! I've got legs!", "Bye, hook. Hi, you."],
		"last": ["That's everybody. I'm out of people.", "Okay. Okay. Then it's just me."],
		"bow": ["Was I good? Who was I?", "And... scene! That's what they say, isn't it?"],
		"air": ["You swim like somebody I know. Don't tell me. Got it.", "Look for the lamp. That one's always me."],
		"pale": ["You look pale. I can do pale!", "Are you all right? That one was me asking."],
		"down": ["That's not how your part goes! Get up!", "Somebody do something! I only do people doing something!"],
		"many": ["So many of you! I'm going to need more faces."],
		"duck": ["Does the duck talk? I could do the duck."], "mask": ["You're hiding yours. Smart. People borrow them."], "party": ["Party hat! Did Mira send you? Did she mention any of me?"], "turtle": ["I was a turtle for a week. Best week."],
		"plain": ["I've got that outfit too. I've got everybody's."],
		"h_house": ["Psst! It's me! Mimi! I'm the one with the light on!"], "h_again": ["You came back! For me? For ME me?"], "h_door": ["Bye, hook. Hi, you. I'm Mimi! I just like saying it."],
		"h_last": ["That's everybody. Now it's me. Listen!"], "h_bow": ["Was I good? The last part was all me!"], "h_as_me": ["Hm hm hm, hmmm, HM. That's my wrong note, that is.", "This one's mine! You can hum along!"],
		"busy": ["\"I'll call you back!\" That's what people say.", "Hm hm hm, hmmm... Oh! Hi. Sorry."],
		"fell_hoa": ["You beat Margot? Mine's nicer. Mine gives you a biscuit."],
		"fell_hermit": ["You saw Mira! Did she ask about me? Any of me?"],
		"fell_innerpeace": ["Noor's an easy one. You just stop."],
		"fell_abszero": ["Do you want to hear my Bianca? \"It was me!\" Good, isn't it?"],
		"fell_bluescreen": ["Roxy hit me once, to see if I'd work better. I did!"],
		"fell_legacy": ["I went to see Ada, as Ada. She just said no. To me!"],
		# whose line it is, and what is wrong with it
		"as_margot": ["\"Order! Raise your LAWN before you speak!\"", "\"Item one: me! There is no you!\""],
		"as_bianca": ["\"It was me. I touched it. With both hands.\"", "\"Open the door! You're letting it in!\""],
		"as_valentina": ["\"Hi! I'm your second biggest fan!\"", "\"I love you all! Who are you?\""],
		"as_ada": ["\"Yes.\" ...That's it, right? It's only one word.", "\"Yes. Yes. Yes. Fine.\""],
		"as_you": ["This one's you! I even do the thing with the shoulder.", "Guess who! Wrong. It's you!"],
		"as_nobody": ["\"Next tick...\" \"Finding fou...\" Who was that last one?", "I had one more. I had one more, I swear."],
		"as_fish": ["Fetch! No, not me. THEM!", "He isn't empty. He's just hungry in a sad way."],
		"as_me": ["Hm hm hm, hmmm, HM. ...Sorry.", "This one isn't anybody's."],
	},
	"notmargot": {"busy": ["I must go. My hedge is calling. By telephone."]},
	"notnico": {"busy": ["Can't stop. I mean, I can. I shouldn't, though."]},
}
const WEAR := {"mimi": [[Look.BACK, 9, "duck"], [Look.BACK, 7, "turtle"], [Look.FACE, 5, "mask"], [Look.HAT, 12, "party"]]}
const MASKS := ["notmargot", "notnico"]

var quote := Emote.TAUNT       # the last thing you said with your hands and feet. She has it now
func step(_dt: float) -> void: if Game.player and Emote.SAY.has(Game.player.rig.act): quote = Game.player.rig.act
func fell(b: Boss) -> void:
	## Now and then somebody stands where a boss has fallen who has no business there.
	if b.type == "deepfake": Game.later(8.0, func(): if Story.on(): _ashore()); return
	if Geo.GUEST.has(b.type) or b.type in ["hoa", "legacy", "terms"] or not Game.bosses_down.size() in [3, 5, 6, 8] or Story.x("mimi_as") is String: return
	var k: String = MASKS.pick_random(); var q := b.arena; Story.put("mimi_as", k); Game.later(12.0, func(): if Story.on() and not is_instance_valid(Game.boss): Story.visit(k, Story.by(q, 16.0, 26.0)))
func tick() -> void:
	if not Net.is_host: return
	var here: bool = Story.page.near.has("mimi"); var busy := is_instance_valid(Game.boss) and Game.boss.type == "deepfake"
	if here and busy: Story.leave("mimi")
	elif Story.home(id) and not here and not busy and Game.stats.time > 20.0: _ashore()
func talk(who: String) -> void:
	## Whoever is only pretending has to go as soon as they have said their bit.
	Story.chat(who); if who in MASKS: Story.ask(id, "off", [who])
func ask(_from: int, op: String, a: Array) -> void:
	if op == "off" and a.size() == 1 and a[0] in MASKS: Game.later(8.5, func(): Story.leave(a[0]))
func _ashore() -> void:
	## To a town where you still have something to do, or she would hum for nobody.
	var l := Geo.TOWNS.filter(func(t): return not Game.bosses_down.has(Geo.arena_in(t.b).boss)); var t: Dictionary = l[mini(1, l.size() - 1)] if not l.is_empty() else Geo.TOWNS[0]
	Story.visit("mimi", _spot(t)); Story.tell_all(id, "seen", [t.n])
func tell(op: String, a: Array) -> void: if op == "seen" and a.size() == 1 and a[0] is String: Game.toast(Loc.f("Somebody is humming near {0}", [Loc.t(a[0])]), WHO.mimi.c, "", Loc.t("Always the same wrong note."))
static func _spot(t: Dictionary) -> Vector3:
	## On dry land and not inside a house.
	for i in 40:
		var a := randf() * TAU; var r := randf_range(9.0, t.r * 0.6); var x: float = t.p.x + sin(a) * r; var z: float = t.p.y + cos(a) * r; var y := World.I.height(x, z)
		if y > 0.6 and not World.I.blocked(x, z, y): return Vector3(x, y, z)
	return Vector3(t.p.x, World.I.height(t.p.x, t.p.y), t.p.y)
