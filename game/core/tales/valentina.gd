extends Tale
## VALENTINA wished to be seen, and now everybody sees her, everywhere, and nobody has looked at her since. She has watched you from the first minute of the
## first run. She writes to you: something charming, a tip that is true, a favour, and later, more and more, reasons not to come. When you come after all
## it is over, and she knows it. What she really minds is how all those odd people out there look at you.

const WHO := {"valentina": {"n": "Valentina", "guise": "valentina", "title": "VALENTINA, THE MOST RECOMMENDED", "sub": "Everybody has seen her", "c": Color("ff5fb0"), "pitch": 1.16, "hint": "She writes to you. She is on every screen in Pawa City."}}
const END := "va_end"
const BOSS := {"algorithm": {"file": "valentina", "acts": [["feed", "ads", "grid", "predict", "recommend", "trending"], ["valentina_spot", "valentina_next", "valentina_encore", "valentina_duet", "valentina_mail", "valentina_eyes"]]}}
const PLACE := {"valentina.mail1": "A message, early in a run", "valentina.mail2": "A message, after two bosses", "valentina.mail3": "A message, halfway there", "valentina.mail4": "A message, close to the city", "valentina.door": "When she steps out of the eye", "valentina.bow": "When the show is over", "valentina.lost": "When you are cancelled", "valentina.talk": "On the empty stage"}

const SCENES := {
	# ---- she writes to you. The first ones
	"va_hello": {"at": "valentina.mail1", "first": true, "echo": "look", "say": [["valentina", "Hi! You don't know me. I know you. That's half of it done!"], ["valentina", "I'm Valentina. I'm on that wall. No, the other wall."]]},
	"va_poster": {"at": "valentina.mail1", "echo": "look", "need": ["va_hello"], "say": [["valentina", "You walked past my poster and didn't look up!"], ["valentina", "Everybody looks up. I've watched it four times."]]},
	"va_prize": {"at": "valentina.mail1", "echo": "show", "say": [["valentina", "I read out your name on air. I said it was a prize draw."], ["valentina", "You won! You were the only name in it."]]},
	"va_clap": {"at": "valentina.mail1", "echo": "show", "need": ["va_hello"], "say": [["valentina", "You got up again! I clapped. On my own, in a studio."], ["valentina", "It echoes a bit."]]},
	"va_post": {"at": "valentina.mail1", "echo": "look", "need": ["va_poster"], "say": [["valentina", "Nine million people watch me. Nobody writes back. It's fine!"], ["valentina", "That's a lot of post not to get."]]},
	"va_h_cold": {"at": "valentina.mail1", "mood": "home", "say": [["valentina", "It's me. No lights, no filter. I've got a cold!"], ["valentina", "Good morning. I just wanted to say it to somebody."]]},
	"va_h_queue": {"at": "valentina.mail1", "mood": "home", "say": [["valentina", "A woman looked straight at me today. In a queue!"], ["valentina", "She wanted to know if I was IN the queue. Best day ever."]]},
	# ---- favours
	"va_light": {"at": "valentina.mail2", "echo": "look", "say": [["valentina", "Tiny favour? Stand still a second. No, as you were."], ["valentina", "The light was good. I kept the picture."]]},
	"va_cake": {"at": "valentina.mail2", "echo": "jealous", "say": [["valentina", "Margot has put cake aside for you. For YOU."], ["valentina", "I'm on her fridge. I'm a magnet. I just watched it happen."]]},
	"va_windows": {"at": "valentina.mail2", "echo": "jealous", "say": [["valentina", "Mira says my posters cover all her windows."], ["valentina", "I said nobody looks out of them anyway. I wish I hadn't."]]},
	"va_lunch": {"at": "valentina.mail2", "echo": "show", "say": [["valentina", "Today I recommend: lunch. Then the next fight."], ["valentina", "Nobody pays me for that one. I just thought it."]]},
	"va_h_window": {"at": "valentina.mail2", "mood": "home", "say": [["valentina", "Mira and I took my poster off her window today!"], ["valentina", "She waved at me through the glass. The real me! I waved back!"]]},
	# ---- reasons not to come
	"va_slow": {"at": "valentina.mail3", "echo": "over", "say": [["valentina", "You're going so fast! I recommend slower."], ["valentina", "People finish things and then they leave."]]},
	"va_beach": {"at": "valentina.mail3", "echo": "over", "say": [["valentina", "Have you thought about the beach? A week? Two?"], ["valentina", "The city's awful this time of year. I'd know. I'm all of it."]]},
	"va_cap": {"at": "valentina.mail3", "echo": "jealous", "say": [["valentina", "Nico tipped his cap to you on the road. I saw."], ["valentina", "I was on the billboard behind you. He's never looked up either."]]},
	"va_ten": {"at": "valentina.mail3", "echo": "over", "say": [["valentina", "Ten lovely things to do that are NOT coming to the city!"], ["valentina", "Number ten is only my face and the word please."]]},
	"va_h_soup": {"at": "valentina.mail3", "mood": "home", "say": [["valentina", "Come to the city whenever you like. I recommend the soup!"], ["valentina", "I've eaten it. Myself. That's how you find out, apparently."]]},
	# ---- when you are nearly there
	"va_ahead": {"at": "valentina.mail4", "echo": "over", "say": [["valentina", "I read ahead. When you get here, it says THE END."], ["valentina", "I don't like it. The middle's so good."]]},
	"va_wear": {"at": "valentina.mail4", "echo": "look", "say": [["valentina", "All right, you're coming! What do you like? I'll wear it."], ["valentina", "No, don't say. I know already. That's what's wrong with it."]]},
	"va_take": {"at": "valentina.mail4", "echo": "show", "say": [["valentina", "I've been practising my surprised face for when you arrive."], ["valentina", "Take one was the best. I'd forgotten it was practice."]]},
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
	# ---- you are cancelled
	"va_l_copy": {"at": "valentina.lost", "mood": "any", "say": [["valentina", "We won't show that one again. I've deleted it."], ["valentina", "I kept one copy. You're smiling in the first second of it."]]},
	"va_l_off": {"at": "valentina.lost", "mood": "any", "say": [["valentina", "Hey. Get up. We're off air. It's only me."], ["valentina", "...Get up. Please?"]]},
	"va_l_end": {"at": "valentina.lost", "mood": "any", "say": [["valentina", "I won! ...Oh, good. It only ends when I lose."], ["valentina", "Take your time down there. I'll do the adverts."]]},
	# ---- afterwards, on the empty stage
	"va_t_glitter": {"at": "valentina.talk", "echo": "show", "say": [["valentina", "I'm sweeping up the glitter. It's been four hours."], ["valentina", "It's in my ears. I think it's in my FUTURE."]]},
	"va_t_sky": {"at": "valentina.talk", "echo": "look", "say": [["valentina", "So that's the sky. I've only ever stood in front of it."]]},
	"va_t_sign": {"at": "valentina.talk", "echo": "look", "say": [["valentina", "Would you like an autograph? No?"], ["valentina", "Would you like... a chat? I've never done one. Who starts?"]]},
	"va_h_way": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "Nobody's recognised me all day! I asked for directions. Twice!"], ["valentina", "I knew the way."]]},
	"va_h_plant": {"at": "valentina.talk", "mood": "home", "say": [["valentina", "I bought a plant. It never claps."], ["valentina", "I sit with it anyway. I think it likes me."]]},
}

## What Valentina says when nobody asked. "tip_..." goes under a message and is always true, "late" and "early" go by your own clock.
const BARKS := {"valentina": {
	"house": ["Keep watching! It gets good.", "You're about to go left. Told you!", "Don't look away. Everybody looks away here."],
	"again": ["You came back! It said you would. I wasn't sure.", "Second season! I fought for this.", "I've seen this one. I love this one."],
	"grave": ["You lost last time. I watched it with the sound off.", "Welcome back! We don't mention last time. I cut it out."],
	"door": ["Lights! Lights! ...Hi.", "Okay. Be normal, Valentina. HELLO!"],
	"last": ["One more song. Then you can go. ...Two more."],
	"bow": ["Goodnight, everybody. Goodnight, you.", "And that's our show. That was... that was the show."],
	"air": ["You're out of the picture! Come down!", "I can't light you up there. It's just your feet!"],
	"pale": ["You look awful on camera three. Take a break?", "Drink something! I'll stall them. I'll do a song."],
	"down": ["Cut! CUT! ...Are you hurt?", "That's not in the script. Who wrote that?"],
	"many": ["You brought people! To my show! For... you. Right."],
	"dance": ["That's MY move! Do it again. Do it again!", "Five, six, seven... Yes! Did somebody film that?"], "taunt": ["I've seen you do that forty-one times. Never at me!", "Ooh, rude. The audience loves it."],
	"laugh": ["I have that laugh on a tape. It's my favourite."], "wave": ["You waved! At ME! ...Sorry. Carry on."], "bow_to": ["No, no, I bow. That's how a show works."],
	"plain": ["You wore what you woke up in. Brave! Never change."],
	"hair": ["That's my hair. You did my HAIR."], "crown": ["Two stars on one stage? Fine. Mine's just at the cleaner's."], "aerial": ["Are you getting me on that thing? How's my sound?"], "shades": ["Take those off! I can't see who's looking."], "guitar": ["You brought a guitar! We're a duo now. Don't argue."], "dress": ["Same dress! One of us has to change. Please don't."], "duck": ["A duck. I had a whole speech, and now there's a duck."],
	"seen": ["You looked! You all looked!", "There. That's all I wanted. Again!"], "unseen": ["Over HERE. Hello?", "You looked at the wall. The WALL."], "sync": ["Now together! I know your part.", "You sing the low bit. You always do."],
	"fell_hoa": ["Margot waved at my poster once. She was after a wasp."], "fell_hermit": ["Mira invited me nine times. I said maybe. I meant yes."], "fell_headhunter": ["Odette interviewed me. She said I was overexposed."], "fell_bluescreen": ["Roxy hit one of my screens. It's never looked better."], "fell_burnrate": ["Goldie wanted my face on it. On what, I asked. She ran."], "fell_abszero": ["The thermostat? Wasn't me! I'm a picture. I don't have hands."],
	"busy": ["Back in five! I'm learning how to sit.", "Still here! That's new. For both of us."],
	"tip_hoa": ["PS. When Margot turns the lights off, stand where it's bright. I would!"], "tip_hermit": ["PS. When Mira says photo, get in the picture. She does cry otherwise."], "tip_oldgrowth": ["PS. When Ash runs circles around you, get out before he's done!"], "tip_headhunter": ["PS. Odette asks questions. The right answer is always some kind of no."],
	"tip_gridlock": ["PS. Red light means don't move. Not even to wave at me."], "tip_innerpeace": ["PS. When the gong rings, jump. Don't think. It hates thinking."], "tip_meltdown": ["PS. Petra's sign has a big number? Run away. It says 0 m? Run TO her!"], "tip_abszero": ["PS. The ice statues only move when nobody looks. I know the feeling."], "tip_burnrate": ["PS. When Goldie calls everybody in, run to her! Then run away."], "tip_bluescreen": ["PS. If a screen starts a speech, step back. Somebody's coming."],
	"tip_algorithm": ["PS. When I say look at me, look at me. That's not vanity. It's a tip!"],
	# ---- once the lights are out, see Story.bark
	"h_house": ["That's only the eye. I'm backstage, doing up my own laces!", "Say hello to the eye! It gets lonely up there now."], "h_again": ["You came! I had NO idea you would! Is this what a surprise is?"], "h_door": ["It's me! No, down here. This is how tall I am!"],
	"h_last": ["Last song! Then food. I get HUNGRY now. It's amazing!"], "h_bow": ["Good fight! What do people say now? Bye? Is it bye?"], "h_down": ["You're hurt! I'm coming! ...How do plasters work?"], "h_pale": ["Sit down a minute. Nobody's watching. Only me."],
	"h_wave": ["Hi! I didn't know you were going to do that!"], "h_unseen": ["You missed it! That's fine. I'll do it again, look."], "h_busy": ["I'm going to the shop. For milk. I've got a LIST!", "I'm sitting. I'm really good at it now."],
	"h_fell_abszero": ["The thermostat? I do have hands now. It still wasn't me!"], "h_early": ["PS. You're up early! Nobody's online yet. It's lovely!"],
	"late": ["PS. It's past midnight where you are. Drink some water!"], "early": ["PS. You're up early! So am I. I'm always up."],
}}
const WEAR := {"valentina": [[Look.HAIR, 8, "hair"], [Look.HAT, 6, "crown"], [Look.HAT, 17, "aerial"], [Look.FACE, 2, "shades"], [Look.BACK, 4, "guitar"], [Look.OUTFIT, 6, "dress"], [Look.BACK, 9, "duck"]]}

var shown := false             # as she is once the lights are out: in portraits, on the empty stage, at the end of it all and when you fight her again
func step(_dt: float) -> void:
	var k := Story.home(id); if k == shown: return
	shown = k; Story.WHO["valentina"] = WHO.valentina.merged({"guise": "valentina:home"}, true) if k else WHO.valentina; if Game.ui and Game.ui.talk.faces.has("valentina"): Game.ui.talk.portrait("valentina")
func heard(k: String) -> void:
	if not SCENES.has(k) or not SCENES[k].at.begins_with("valentina.mail"): return
	Sfx.play("ping", -8.0, 1.2); if SCENES[k].at != "valentina.mail3": Game.later(Story.secs(k) + 1.0, func(): _ps())
func _ps() -> void:
	## And something useful underneath: about whoever is next, or about the hour.
	if not Story.on() or is_instance_valid(Game.boss): return
	var h: int = Time.get_time_dict_from_system().hour; var k := "late" if h < 4 else "early" if h < 7 else ""
	if k != "" and not Story.page.has("va_hour"): Story.page["va_hour"] = true; Story.bark("valentina", k); return
	var next := Game.next_boss(); if next.has("boss"): Story.bark("valentina", "tip_" + next.boss)
func tick() -> void:
	## Four messages a run at most: one early, and then the further you get, the less she wants you to.
	if not Net.is_host or Game.stats.time < 75.0 or Game.bosses_down.has("algorithm"): return
	var n := Game.tier(); var at := "valentina.mail" + ("4" if n >= 8 else "3" if n >= 5 else "2" if n >= 2 else "1")
	if not Story.said(at) and Story.calm(45.0): Story.cue(at)
func fell(b: Boss) -> void:
	## She stays behind on the empty stage. Once her story has come home she stays exactly where she was.
	if b.type != "algorithm" or not Story.on(): return
	var stays := Story.home(id); var at := b.position if stays else Story.by(b.position, 5.0, 11.0); var run := Story.page; Game.later(0.2 if stays else 4.0, func(): if Story.page == run: Story.visit("valentina", at))
func ask(from: int, op: String, a: Array) -> void:
	## Everybody tells the host whether they were looking at her.
	if op == "eyes" and a.size() == 1 and a[0] is bool and is_instance_valid(Game.boss) and Game.boss.has_method("looked"): Game.boss.looked(from, a[0])
