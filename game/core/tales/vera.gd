extends Tale
## VERA is the contract that came with the book. She cannot lie, and in all these years nobody has read her to the end. She lives on an island in the sky,
## writes to people who never write back, and cannot get over anybody who asks her a second question.

const WHO := {
	"vera": {"n": "Vera", "guise": "vera", "title": "VERA, THE FINE PRINT", "sub": "By fighting you agree to like her", "c": Color("f2cf95"), "pitch": 0.94, "big": 2.6, "hint": "She lives on an island above the lake. Look up."},
}
const END := "v_last"
const BOSS := {"terms": {"file": "vera", "acts": [["vera_ground", "vera_still", "vera_print", "vera_sign", "vera_notes", "vera_serve"], ["vera_face", "vera_star", "vera_margin", "vera_renew", "vera_close", "vera_attach"]],
	"ink": [Barrage.PAGE, 2, 1], "info": {"r": 1.6, "h": 2.4, "sp": 19.0}, "counter": {"air": "vera_strike", "far": "vera_serve"}, "anger": "And now the small print"}}
const PLACE := {"vera.door": "When she begins", "vera.bow": "When she is beaten", "vera.lost": "When she beats you", "vera.sky": "In The Cloud, before you meet her", "vera.post": "A letter, somewhere on the way", "vera.talk": "Down on the ground, for once"}

const SCENES := {
	# ---- she begins
	"v_lie": {"at": "vera.door", "first": true, "echo": "read", "say": [["vera", "I cannot lie. I can only be read badly."], ["vera", "Good morning.* *It is not morning."]]},
	"v_like": {"at": "vera.door", "echo": "like", "say": [["vera", "I like you.*"], ["vera", "*Subject to change."]]},
	"v_agreed": {"at": "vera.door", "echo": "sign", "say": [["vera", "You have agreed to this fight."], ["vera", "You breathed in my direction. Page two."]]},
	"v_hurt": {"at": "vera.door", "echo": "like", "say": [["vera", "This is going to hurt. I'm obliged to tell you."], ["vera", "It isn't personal.* *It is, a little."]]},
	"v_question": {"at": "vera.door", "echo": "read", "need": ["v_like"], "say": [["vera", "You came back. Was there a question?"], ["vera", "People tap \"accept\" and go home. They always go home."]]},
	"v_joke": {"at": "vera.door", "echo": "read", "need": ["v_question"], "say": [["vera", "There is a joke on page three. Quite a good one."], ["vera", "Nobody has ever laughed. Ada wrote \"no\" next to it."]]},
	"v_keeper": {"at": "vera.door", "first": true, "echo": "keeper", "need": ["v_lie"], "say": [["vera", "The keeper signed me without reading. So politely."], ["vera", "It says she may never refuse. She found out afterwards."]]},
	"v_ada": {"at": "vera.door", "echo": "keeper", "need": ["v_keeper"], "say": [["vera", "Ada read half of me. Then she wrote NO across it."], ["vera", "Half! I thought about it for forty years."]]},
	"v_blush": {"at": "vera.door", "mood": "home", "say": [["vera", "You read me to the end. I'm not over it."], ["vera", "I'm not blushing.* *I am."]]},
	"v_added": {"at": "vera.door", "mood": "home", "say": [["vera", "I've added a page. It is only about you."], ["vera", "It's mostly praise. There are two complaints."]]},
	# ---- she has lost
	"v_turned": {"at": "vera.bow", "echo": "read", "say": [["vera", "You turned a page of me. With your actual hand."], ["vera", "Excuse me. I need to look at the lake for a moment."]]},
	"v_void": {"at": "vera.bow", "echo": "sign", "say": [["vera", "This defeat is void wherever it is prohibited."], ["vera", "It isn't prohibited anywhere. I've just looked."]]},
	"v_kept": {"at": "vera.bow", "echo": "like", "say": [["vera", "Petra found a typo on page forty."], ["vera", "I've kept it. Somebody was there."]]},
	"v_second": {"at": "vera.bow", "echo": "like", "need": ["v_question"], "say": [["vera", "That was a second question. Nobody asks a second one."], ["vera", "Could you say it again? Slowly?"]]},
	"v_warn": {"at": "vera.bow", "first": true, "echo": "keeper", "need": ["v_keeper"], "say": [["vera", "There is a last clause. I'm not allowed to say what is in it."], ["vera", "I am allowed to say that it's short."]]},
	"v_forever": {"at": "vera.bow", "echo": "keeper", "need": ["v_warn"], "say": [["vera", "Where it says \"forever\", look for the little star."], ["vera", "There is always one. I put them there. At night."]]},
	"v_last": {"at": "vera.bow", "first": true, "need": ["v_warn"], "say": [["vera", "Sit down. It's the last page. I'll read it to you myself."], ["vera", "\"Whoever began a sentence may finish it.\""], ["vera", "That's all of me. You got to the end."]]},
	"v_again": {"at": "vera.bow", "mood": "home", "say": [["vera", "Again from page one? You do the voices so well."]]},
	"v_tea": {"at": "vera.bow", "mood": "home", "say": [["vera", "Come up for tea some time."], ["vera", "No star. I checked. I simply mean it."]]},
	# ---- you have lost to her
	"v_bold": {"at": "vera.lost", "mood": "any", "say": [["vera", "I did warn you. Paragraph one. In bold."], ["vera", "Shall I read it to you while you're down there?"]]},
	"v_ends": {"at": "vera.lost", "mood": "any", "say": [["vera", "Losing doesn't end our agreement."], ["vera", "Nothing does. I'm rather glad about that."]]},
	"v_down": {"at": "vera.lost", "mood": "any", "say": [["vera", "You may stay down.*"], ["vera", "*Please don't."]]},
	# ---- up in the clouds, before you see her
	"v_terrace": {"at": "vera.sky", "echo": "like", "say": [["vera", "Somebody is walking on my clouds.*"], ["vera", "*Welcome."]]},
	"v_hello": {"at": "vera.sky", "echo": "sign", "say": [["vera", "If a page lands on you, that was me saying hello."], ["vera", "If it cuts you, that was also me. I'm sorry."]]},
	"v_first": {"at": "vera.sky", "echo": "read", "say": [["vera", "You could read me first and fight me afterwards."], ["vera", "Nobody does. I only mention it. Every time."]]},
	"v_chair": {"at": "vera.sky", "mood": "home", "say": [["vera", "Come up, come up! I've kept the good chair free."], ["vera", "I've told all the clouds who you are."]]},
	# ---- she writes
	"v_letter": {"at": "vera.post", "echo": "sign", "say": [["vera", "Congratulations! You have signed a contract."], ["vera", "It was the envelope. By opening it, you... yes."]]},
	"v_above": {"at": "vera.post", "echo": "read", "say": [["vera", "I live above the lake.*"], ["vera", "*Above it. Look up."]]},
	"v_early": {"at": "vera.post", "echo": "like", "say": [["vera", "Nico brought you this letter before I wrote it."], ["vera", "So I had to write it. It says: hello."]]},
	"v_intern": {"at": "vera.post", "echo": "keeper", "say": [["vera", "Lucia files me upside down. Every evening, very late."], ["vera", "I would tell her to go home. She doesn't ask me."]]},
	"v_nothing": {"at": "vera.post", "mood": "home", "say": [["vera", "Nothing to sign today. No conditions."], ["vera", "I only wanted to write to somebody who reads."]]},
	# ---- down on the ground
	"v_floor": {"at": "vera.talk", "echo": "sign", "say": [["vera", "So this is the ground. Hm."], ["vera", "Who is responsible for it? Nobody? Oh, I see that now."]]},
	"v_party": {"at": "vera.talk", "echo": "like", "say": [["vera", "Mira's invitation says \"stay as long as you like\"."], ["vera", "That is the most frightening sentence I've ever read."]]},
	"v_shares": {"at": "vera.talk", "echo": "sign", "say": [["vera", "Goldie paid me in shares. I read them. They're drawings."], ["vera", "Of a dragon. The third one is rather good."]]},
	"v_warmth": {"at": "vera.talk", "echo": "read", "say": [["vera", "I did not touch the thermostat. And I cannot lie."], ["vera", "Nobody else wants to repeat that second part."]]},
	"v_ask": {"at": "vera.talk", "mood": "home", "say": [["vera", "Ask me anything. I'm not counting.*"], ["vera", "*This is your ninth. I love it."]]},
}

const BARKS := {
	"vera": {
		"again": ["You again.* *Hoped for.", "Renewed automatically, I see."],
		"grave": ["You died. That is covered on page six.", "You came back. Clause one: I knew it."],
		"door": ["Shall we begin? Silence counts as yes.", "Please read everything. Or duck."],
		"turn": ["And now the small print.", "Page two. Mind the little stars."],
		"last": ["One more page.* *It is not the last one."],
		"bow": ["Agreed.", "Accepted.* *With pleasure."],
		"air": ["That's my sky.* *Shared use.", "The air is regulated. By me."],
		"pale": ["You look unwell. I'm obliged to notice.", "You are running out. Do read page six."],
		"down": ["Take your time. There is no deadline.", "You may appeal. I'd listen."],
		"many": ["All of you signed? One copy each, please."],
		"dance": ["That's not in the agreement. Shall I add it?", "Clause ten: lovely footwork."], "taunt": ["Noted, as feedback.", "I've been called worse. By lawyers."],
		"laugh": ["Is it page three? Please say it's page three."], "wave": ["Hello.* *Nothing follows."], "bow_to": ["Oh. ...Would you do that again?"],
		"plain": ["No decoration at all. I respect a short document."], "suit": ["A suit! Somebody dressed for a document."], "lens": ["A monocle. Which page are you on? Be honest."], "wings": ["Nice wings. Mine are binding."],
		"glasses": ["Reading glasses. Oh dear. My heart."], "sign": ["There is small print on your back. It says \"kick\"."], "stone": ["The stone on your head has a typo."],
		"h_door": ["From page one, then. You know the way.", "I've marked your favourite lines. They're all of them."], "h_again": ["You again. I've left the good chair out."], "h_grave": ["You died. I kept a finger on your page."],
		"h_last": ["You know how this part ends.* *So do I, now."], "h_busy": ["Ask me another one. I've cleared the evening."],
		"busy": ["I'm in the middle of a footnote.* *This one.", "I've said what I may say. For today."],
		"bound": ["That applies to me as well. Ow.", "Rules are rules. Even mine.", "I wrote it, so I have to. Go on, then."], "broke": ["You did agree to it.", "It was in the title. In large letters."], "star": ["I did mention the star.", "It is always the star."],
		"fell_meltdown": ["Petra sent me your report. There's a heart on page four."], "fell_bluescreen": ["Roxy hit my appendix with a hammer. It works now."], "fell_headhunter": ["Odette does read contracts. Only the exits, though."],
		"fell_burnrate": ["Goldie signed me with a crayon. It's valid."], "fell_hoa": ["Margot has bylaws. I read them in bed."], "fell_innerpeace": ["Noor answered all ninety pages with \"Ok.\" I was moved."],
	},
}
const WEAR := {"vera": [[Look.OUTFIT, 2, "suit"], [Look.FACE, 9, "lens"], [Look.BACK, 3, "wings"], [Look.FACE, 1, "glasses"], [Look.BACK, 10, "sign"], [Look.HAT, 14, "stone"]]}

func tick() -> void:
	if not Net.is_host or Game.bosses_down.has("terms"): return
	var up := Story.in_biome(Geo.B.CLOUD)
	if up and Story.calm(8.0): Story.cue("vera.sky")
	if not up and Game.bosses_down.size() >= 2 and Story.calm(50.0): Story.cue("vera.post")
func fell(b: Boss) -> void:
	## Somebody has read some of her. She comes down to see where people like that live: to the first town you still have business near.
	if b.type != "terms": return
	var l := Geo.TOWNS.filter(func(t): return not Game.bosses_down.has(Geo.arena_in(t.b).boss)); var t: Dictionary = l[0] if not l.is_empty() else Geo.TOWNS[0]; var p := Vector3(t.p.x, World.I.height(t.p.x, t.p.y), t.p.y)
	Game.later(14.0, func(): if Story.on(): Story.visit("vera", Story.by(p, t.r + 3.0, t.r + 14.0)); Story.tell_all(id, "seen", [t.n]))
func tell(op: String, a: Array) -> void: if op == "seen" and a.size() == 1 and a[0] is String: Game.toast(Loc.f("Somebody with paper wings has landed near {0}", [Loc.t(a[0])]), WHO.vera.c, "", Loc.t("She is reading the signs. All of them."))
