extends Tale
## VALENTINA wished to be seen, and now everybody sees her, everywhere, and nobody has looked at her since. She has watched you from the first minute of the
## first run. She writes to you: something charming, a tip that is true, a favour, and later, more and more, reasons not to come. When you come after all
## it is over, and she knows it. What she really minds is how all those odd people out there look at you.

const WHO := {"valentina": {"n": "Valentina", "guise": "valentina", "title": "VALENTINA, THE MOST RECOMMENDED", "sub": "Everybody has seen her", "c": Color("ff5fb0"), "pitch": 1.16, "hint": "She writes to you. She is on every screen in Pawa City, and behind THE ALGORITHM."}}
const END := "va_end"
const BOSS := {"algorithm": {"file": "valentina"},
	"valentina": {"file": "valentina", "guest": true, "tune": "algorithm", "ink": [Barrage.HEART, 6, 2], "counter": {"air": "nofly", "far": "valentina_next"}, "anger": "VALENTINA sings the other side of the record",
		"acts": [["valentina_spot", "valentina_next", "valentina_encore", "valentina_duet", "valentina_mail", "valentina_eyes"], ["valentina_steps", "valentina_lasers", "valentina_requests", "valentina_roses", "valentina_curtain", "valentina_autograph"]]}}
const PLACE := {"valentina.door": "In the arena, before the fight", "valentina.bow": "When the show is over", "valentina.talk": "On the empty stage"}

const SCENES := {
	# ---- she writes to you. The first ones
	"va_hello": {"at": "valentina.talk", "first": true, "echo": "look", "say": [["valentina", "Hi! You don't know me. I know you. That's half of it done!"], ["valentina", "I'm Valentina. I'm on that wall. No, the other wall."]]},
	"va_poster": {"at": "valentina.talk", "echo": "look", "need": ["va_hello"], "say": [["valentina", "You walked past my poster and didn't look up!"], ["valentina", "Everybody looks up. I've watched it four times."]]},
	"va_prize": {"at": "valentina.talk", "echo": "show", "say": [["valentina", "I read out your name on air. I said it was a prize draw."], ["valentina", "You won! You were the only name in it."]]},
	"va_clap": {"at": "valentina.talk", "echo": "show", "need": ["va_hello"], "say": [["valentina", "You got up again! I clapped. On my own, in a studio."], ["valentina", "It echoes a bit."]]},
	"va_post": {"at": "valentina.talk", "echo": "look", "need": ["va_poster"], "say": [["valentina", "Nine million people watch me. Nobody writes back. It's fine!"], ["valentina", "That's a lot of post not to get."]]},
	"va_h_cold": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "It's me. No lights, no filter. I've got a cold!"], ["valentina", "Good morning. I just wanted to say it to somebody."]]},
	"va_h_queue": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "A woman looked straight at me today. In a queue!"], ["valentina", "She wanted to know if I was IN the queue. Best day ever."]]},
	# ---- favours
	"va_light": {"at": "valentina.talk", "echo": "look", "say": [["valentina", "Tiny favour? Stand still a second. No, as you were."], ["valentina", "The light was good. I kept the picture."]]},
	"va_cake": {"at": "valentina.talk", "echo": "jealous", "say": [["valentina", "Margot has put cake aside for you. For YOU."], ["valentina", "I'm on her fridge. I'm a magnet. I just watched it happen."]]},
	"va_windows": {"at": "valentina.talk", "echo": "jealous", "say": [["valentina", "Mira says my posters cover all her windows."], ["valentina", "I said nobody looks out of them anyway. I wish I hadn't."]]},
	"va_lunch": {"at": "valentina.talk", "echo": "show", "say": [["valentina", "Today I recommend: lunch. Then the next fight."], ["valentina", "Nobody pays me for that one. I just thought it."]]},
	"va_h_window": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "Mira and I took my poster off her window today!"], ["valentina", "She waved at me through the glass. The real me! I waved back!"]]},
	"va_cap": {"at": "valentina.talk", "echo": "jealous", "say": [["valentina", "Nico tipped his cap to you on the road. I saw."], ["valentina", "I was on the billboard behind you. He's never looked up either."]]},
	"va_h_soup": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "Come to the city whenever you like. I recommend the soup!"], ["valentina", "I've eaten it. Myself. That's how you find out, apparently."]]},
	# ---- when you are nearly there
	# ---- she steps out of the eye
	"va_live": {"at": "valentina.door", "echo": "show", "say": [["valentina", "And we're live! In three, two... You came."], ["valentina", "You actually came. I mean: of course you did! Applause!"]]},
	"va_shoe": {"at": "valentina.door", "echo": "look", "say": [["valentina", "New hair? No. You tied your left shoe differently."], ["valentina", "I notice things. It's what I have instead of friends!"]]},
	"va_blink": {"at": "valentina.door", "echo": "look", "say": [["valentina", "That was only the eye. It has never blinked."], ["valentina", "Neither have I! Look. ...Not that closely."]]},
	"va_tape": {"at": "valentina.door", "echo": "show", "say": [["valentina", "The applause is on a tape. The other side is rain."], ["valentina", "On bad days I play the rain and take a bow anyway."]]},
	"va_wish": {"at": "valentina.door", "echo": "wish", "say": [["valentina", "I wished to be seen. By lunch I was on every wall there is!"], ["valentina", "It turns out everybody walks past a wall."]]},
	"va_colour": {"at": "valentina.door", "echo": "jealous", "first": true, "need": ["va_post", "va_cake"], "say": [["valentina", "Margot saved you cake. Mira hugged you. Roxy kept a note about you."], ["valentina", "Nine million people watch me. What colour are my eyes?"]]},
	"va_h_stairs": {"at": "valentina.door", "mood": "home", "say": [["valentina", "No big entrance today. I took the stairs. SO many stairs."], ["valentina", "I've no idea what you'll do next. I LOVE it. Go!"]]},
	"va_h_hi": {"at": "valentina.door", "mood": "home", "say": [["valentina", "The eye does the first half now. It missed the work."], ["valentina", "I only came down to see you. Hi!"]]},
	# ---- the show is over
	"va_thanks": {"at": "valentina.bow", "echo": "show", "first": true, "say": [["valentina", "Thank you! You were a wonderful audience. All one of you."], ["valentina", "Don't clap. I'd only think it was the tape."], ["valentina", "...That was the end, you know. You can stay a bit. If you like."]]},
	"va_door": {"at": "valentina.bow", "echo": "over", "say": [["valentina", "That's the show! The exit's on your left. Mind the step."], ["valentina", "The door sticks. It can take a while. I hope it takes a while."]]},
	"va_dark": {"at": "valentina.bow", "echo": "look", "say": [["valentina", "Could somebody get the lights? ...Right. That's me as well."], ["valentina", "Good fight. I'd recommend you to anybody. I won't, though."]]},
	"va_her": {"at": "valentina.bow", "echo": "wish", "need": ["va_wish"], "say": [["valentina", "You'll go up and see her now. The lady with the book."], ["valentina", "Be nice! She really thinks she did me a favour."]]},
	"va_last": {"at": "valentina.bow", "echo": "wish", "say": [["valentina", "I knew every move you'd make. Except the last one!"], ["valentina", "Don't tell me how. It's the first surprise I've had in years."]]},
	"va_end": {"at": "valentina.bow", "first": true, "need": ["va_colour", "va_thanks"], "say": [["valentina", "Oh. You switched me off. ...It's so quiet."], ["valentina", "Hi. I'm shorter than the posters."], ["valentina", "They're brown, by the way."]]},
	"va_h_lost": {"at": "valentina.bow", "mood": "home", "say": [["valentina", "I lost! In front of everybody! Well. In front of you."], ["valentina", "Come on. The soup place closes at nine."]]},
	"va_h_pen": {"at": "valentina.bow", "mood": "home", "say": [["valentina", "You did something I've never seen. Twice!"], ["valentina", "I wrote it down. With a pen! My hand hurts. It's great."]]},
	# ---- afterwards, on the empty stage
	"va_t_glitter": {"at": "valentina.talk", "echo": "show", "say": [["valentina", "I'm sweeping up the glitter. It's been four hours."], ["valentina", "It's in my ears. I think it's in my FUTURE."]]},
	"va_t_sky": {"at": "valentina.talk", "echo": "look", "say": [["valentina", "So that's the sky. I've only ever stood in front of it."]]},
	"va_t_sign": {"at": "valentina.talk", "echo": "look", "say": [["valentina", "Would you like an autograph? No?"], ["valentina", "Would you like... a chat? I've never done one. Who starts?"]]},
	"va_h_way": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "Nobody's recognised me all day! I asked for directions. Twice!"], ["valentina", "I knew the way."]]},
	"va_h_plant": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "I bought a plant. It never claps."], ["valentina", "I sit with it anyway. I think it likes me."]]},
}

## What Valentina says when nobody asked. "tip_..." goes under a message and is always true, "late" and "early" go by your own clock.
const BARKS := {"valentina": {
	"grave": ["You lost last time. I watched it with the sound off.", "Welcome back! We don't mention last time. I cut it out."],
	"door": ["Lights! Lights! ...Hi.", "Okay. Be normal, Valentina. HELLO!"],
	"turn": ["That was the single. This is the album!", "You're still watching! Okay. Okay! Side B!"],
	"many": ["You brought people! To my show! For... you. Right."],
	"plain": ["You wore what you woke up in. Brave! Never change."],
	"hair": ["That's my hair. You did my HAIR."], "crown": ["Two stars on one stage? Fine. Mine's just at the cleaner's."], "aerial": ["Are you getting me on that thing? How's my sound?"], "shades": ["Take those off! I can't see who's looking."], "guitar": ["You brought a guitar! We're a duo now. Don't argue."], "dress": ["Same dress! One of us has to change. Please don't."], "duck": ["A duck. I had a whole speech, and now there's a duck."],
	"fell_hoa": ["Margot waved at my poster once. She was after a wasp."], "fell_hermit": ["Mira invited me nine times. I said maybe. I meant yes."], "fell_headhunter": ["Odette interviewed me. She said I was overexposed."], "fell_bluescreen": ["Roxy hit one of my screens. It's never looked better."], "fell_burnrate": ["Goldie wanted my face on it. On what, I asked. She ran."], "fell_abszero": ["The thermostat? Wasn't me! I'm a picture. I don't have hands."],
	"busy": ["Back in five! I'm learning how to sit.", "Still here! That's new. For both of us."],
	"tip_hoa": ["PS. When Margot turns the lights off, stand where it's bright. I would!"], "tip_hermit": ["PS. When Mira says photo, get in the picture. She does cry otherwise."], "tip_oldgrowth": ["PS. When Ash runs circles around you, get out before he's done!"], "tip_headhunter": ["PS. Odette asks questions. The right answer is always some kind of no."],
	"tip_gridlock": ["PS. Red light means don't move. Not even to wave at me."], "tip_innerpeace": ["PS. When the gong rings, jump. Don't think. It hates thinking."], "tip_meltdown": ["PS. Petra's sign has a big number? Run away. It says 0 m? Run TO her!"], "tip_abszero": ["PS. The ice statues only move when nobody looks. I know the feeling."], "tip_burnrate": ["PS. When Goldie calls everybody in, run to her! Then run away."], "tip_bluescreen": ["PS. If a screen starts a speech, step back. Somebody's coming."],
	"tip_algorithm": ["PS. When I say look at me, look at me. That's not vanity. It's a tip!"],
	# ---- once the lights are out, see Story.bark
	"h_door": ["It's me! No, down here. This is how tall I am!"],
	"h_busy": ["I'm going to the shop. For milk. I've got a LIST!", "I'm sitting. I'm really good at it now."],
	"h_fell_abszero": ["The thermostat? I do have hands now. It still wasn't me!"],
}}
const WEAR := {"valentina": [[Look.HAIR, 8, "hair"], [Look.HAT, 6, "crown"], [Look.HAT, 17, "aerial"], [Look.FACE, 2, "shades"], [Look.BACK, 4, "guitar"], [Look.OUTFIT, 6, "dress"], [Look.BACK, 9, "duck"]]}

var shown := false             # as she is once the lights are out: in portraits, on the empty stage, at the end of it all and when you fight her again
func step(_dt: float) -> void:
	var k := Story.home(id); if k == shown: return
	shown = k; Story.WHO["valentina"] = WHO.valentina.merged({"guise": "valentina:home"}, true) if k else WHO.valentina; if Game.ui and Game.ui.talk.faces.has("valentina"): Game.ui.talk.portrait("valentina")
func ask(from: int, op: String, a: Array) -> void:
	## Everybody tells the host whether they were looking at her.
	if op == "eyes" and a.size() == 1 and a[0] is bool and is_instance_valid(Game.boss) and Game.boss.has_method("looked"): Game.boss.looked(from, a[0])
