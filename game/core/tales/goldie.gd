extends Tale
## GOLDIE wished never to run out, and did not say of what. So everything she owns burns and is never gone. She tells everybody about the company. There is
## no company. There was an egg, and nobody gives credit for an egg.


const WHO := {
	"goldie": {"n": "Goldie", "guise": "goldie", "title": "GOLDIE, THE FOUNDER", "sub": "It isn't burning, it's growing", "c": Color("ffb52e"), "pitch": 1.16, "hint": "She is pitching somebody on a road, or in The Crunch, on top of BURN RATE."},
	"goldie_early": {"n": "Goldie", "guise": "goldie:early", "title": "GOLDIE, WITH A PITCH", "sub": "This will only take forty seconds", "c": Color("ffb52e"), "pitch": 1.16},
}
const END := "gb_closed"
const BOSS := {
	"burnrate": {"file": "goldie", "acts": [["flames", "spend", "goldie_deck", "goldie_takeoff", "goldie_elevator", "goldie_dividend"], ["goldie_huddle", "goldie_crash", "goldie_hockey", "goldie_vest", "goldie_must", "goldie_buyback"]]},
	"goldie_early": {"file": "goldie_early", "guest": true, "tune": "burnrate", "acts": [["gearly_cards", "gearly_slide", "gearly_change"], ["gearly_shake", "gearly_seed", "gearly_bubble"]], "ink": [Barrage.PEARL, 1, 2], "info": {"r": 1.6, "h": 2.4, "sp": 15.0}, "counter": {"air": "gearly_cards", "far": "gearly_shake"}, "anger": "GOLDIE has another slide"},
}
const PLACE := {"goldie.door": "When she jumps off the dragon", "goldie.bow": "When she is beaten", "goldie.lost": "When she beats you", "goldie.talk": "After the fight, somewhere with nine square metres", "goldie.update": "An investor update, on the way", "goldie_early.dare": "By the road, with a pitch", "goldie_early.bow": "When she runs away from you", "goldie_early.lost": "When you lose to a pitch"}

const SCENES := {
	# ---- she stands by the road
	"ge_forty": {"at": "goldie_early.dare", "say": [["goldie", "Hi! Quick one! Do you have forty seconds and nine million?"], ["goldie", "No? Everybody says no for the first ten minutes."]]},
	"ge_glasses": {"at": "goldie_early.dare", "say": [["goldie", "Invest today and you get sunglasses. I have two hundred pairs."], ["goldie", "One pair. These ones. You're number one on the waiting list!"]]},
	"ge_again": {"at": "goldie_early.dare", "need": ["eb_circle"], "say": [["goldie", "It's you! My favourite no! Take two?"], ["goldie", "There's a new slide. It's a number. The number is eight."]]},
	"ge_lunch": {"at": "goldie_early.dare", "echo": "egg", "need": ["gb_hatched"], "say": [["goldie", "Small round today. Three days of lunch. Four, if he's polite."], ["goldie", "He's never polite. Let's say two."]]},
	"ge_free": {"at": "goldie_early.dare", "mood": "home", "say": [["goldie", "Don't run! I'm selling zero things! It feels amazing!"], ["goldie", "He's asleep for one hour. Do you want to fight? For FREE?"]]},
	# ---- and runs
	"eb_circle": {"at": "goldie_early.bow", "say": [["goldie", "Okay! That's a soft no. I'd say sixty percent no."]]},
	"eb_coins": {"at": "goldie_early.bow", "say": [["goldie", "Keep the coins! That's four and a half lunches! No, don't count them!"]]},
	"eb_hat": {"at": "goldie_early.bow", "need": ["eb_circle"], "say": [["goldie", "Twice! You said no twice! That's basically one yes!"]]},
	"eb_free": {"at": "goldie_early.bow", "mood": "home", "say": [["goldie", "Ha! Two out of three? He's awake, I can hear one chair burning."]]},
	"el_walk": {"at": "goldie_early.lost", "mood": "any", "say": [["goldie", "Oh no. Nine out of ten people get up after that."], ["goldie", "Please be nine."]]},
	"el_card": {"at": "goldie_early.lost", "mood": "any", "say": [["goldie", "I'll leave my card. It has six numbers. One of them works."]]},
	# ---- an update for everybody who never invested
	"gu_one": {"at": "goldie.update", "say": [["goldie", "Investor update one! We grew by two hundred percent!"], ["goldie", "From one chair to three! One of them is on fire! Momentum!"]]},
	"gu_cater": {"at": "goldie.update", "echo": "egg", "need": ["gu_one"], "say": [["goldie", "Update two. Somebody asked where the money goes. Fair."], ["goldie", "Forty sheep a week. It's catering."]]},
	"gu_margot": {"at": "goldie.update", "need": ["gu_geese"], "say": [["goldie", "Update six. Margot brought one casserole to our meeting."], ["goldie", "She watched me eat for seven minutes. I forgot to pitch."]]},
	"gu_geese": {"at": "goldie.update", "echo": "staff", "need": ["gu_cater"], "say": [["goldie", "Update five. Four geese now own thirty percent of the company."], ["goldie", "They stayed until slide six. Nobody else ever got to slide six."]]},
	"gu_last": {"at": "goldie.update", "mood": "home", "say": [["goldie", "Last update ever. Growth: zero. Meetings: zero."], ["goldie", "Best quarter in six and a half years. He learned to sit. Once."]]},
	"gu_lied": {"at": "goldie.update", "mood": "home", "need": ["gu_last"], "say": [["goldie", "Okay, one more update. I said there'd be zero. I lied."], ["goldie", "He rolled over. Both ways! That's it. That's the update."]]},
	# ---- she jumps off the dragon
	"gd_team": {"at": "goldie.door", "echo": "staff", "say": [["goldie", "Meet the team! Four hundred people!"], ["goldie", "They're all... remote. All four hundred. Very remote."]]},
	"gd_pitch": {"at": "goldie.door", "say": [["goldie", "Thirty seconds, that's all I need. Runway, sit."], ["goldie", "Sit. Sit! Okay, ninety seconds."]]},
	"gd_sleep": {"at": "goldie.door", "echo": "egg", "say": [["goldie", "I slept in March. Four minutes. Huge mistake."], ["goldie", "Somebody has to be up at two. He gets hungry at two."]]},
	"gd_no": {"at": "goldie.door", "need": ["eb_circle"], "say": [["goldie", "You! By the road! I've had nine hundred people say no."], ["goldie", "Eight hundred and ninety-nine didn't even stop walking."]]},
	"gd_wish": {"at": "goldie.door", "echo": "wish", "need": ["gd_sleep"], "say": [["goldie", "One wish: never run out. The girl asked me, out of what?"], ["goldie", "I'd been talking for six hours. I said: yes."]]},
	"gd_desk": {"at": "goldie.door", "echo": "wish", "need": ["gd_wish"], "say": [["goldie", "My first desk has been on fire for five years. It's still a desk."], ["goldie", "I put it out twice a day, at first. Now I just warm my hands."]]},
	"gd_pivot": {"at": "goldie.door", "say": [["goldie", "The thermostat? That was a pivot. A sixteen degree pivot."], ["goldie", "Bianca says it was me. She said it with one eyebrow."]]},
	"gd_believe": {"at": "goldie.door", "say": [["goldie", "I believe in you a hundred percent! I say that to everybody."], ["goldie", "And I meant it, all two thousand times. Do you know how tiring that is?"]]},
	"gd_open": {"at": "goldie.door", "mood": "home", "say": [["goldie", "Company's closed! No staff, no shares, one dragon!"], ["goldie", "He saw you from two hills away. He brought you one shoe."]]},
	"gd_hours": {"at": "goldie.door", "mood": "home", "say": [["goldie", "He slept past two! First time! I sat there with one sheep!"], ["goldie", "So I slept too. Eight hours. I'm so sorry about the next ten minutes."]]},
	# ---- she has lost
	"gb_slide": {"at": "goldie.bow", "say": [["goldie", "Great feedback. Really great. Twelve out of ten."], ["goldie", "Be honest. Was it slide two?"]]},
	"gb_five": {"at": "goldie.bow", "say": [["goldie", "Here, two percent. No, five. You earned five."], ["goldie", "Don't thank me. It's five percent of a fire."]]},
	"gb_debt": {"at": "goldie.bow", "say": [["goldie", "I owe Odette six thousand. Or sixty. She won't say which."], ["goldie", "She just smiles at me. My record is four seconds."]]},
	"gb_chairs": {"at": "goldie.bow", "echo": "staff", "need": ["gd_team"], "say": [["goldie", "Okay. There's no team. It's one person and forty chairs."], ["goldie", "I move them around at eight. So it sounds like a morning."]]},
	"gb_hatched": {"at": "goldie.bow", "echo": "egg", "need": ["gd_sleep"], "say": [["goldie", "Six years, and nobody ever asked me what we make."], ["goldie", "One thing. We made one thing. It hatched."]]},
	"gb_egg": {"at": "goldie.bow", "echo": "egg", "need": ["gb_hatched", "gb_chairs"], "say": [["goldie", "I asked thirteen shops. Nobody gives you credit for an egg."], ["goldie", "They do for a company. So that was day one."]]},
	"gb_closed": {"at": "goldie.bow", "first": true, "need": ["gb_egg", "gd_wish"], "say": [["goldie", "All in favour of closing the company? That's one."], ["goldie", "...Runway, put your foot down. Two! Carried!"], ["goldie", "Sell everything. Keep him. A hundred percent of him."]]},
	"gb_walk": {"at": "goldie.bow", "mood": "home", "say": [["goldie", "You win! Look, he's on his back! He only does that for one person."], ["goldie", "It was me. I was the one person. ...Okay. Two people."]]},
	"gb_name": {"at": "goldie.bow", "mood": "home", "say": [["goldie", "Three banks asked me: what is the company worth?"], ["goldie", "I said fourteen metres, with the tail. And he's still growing!"]]},
	# ---- you have lost to her
	"gl_dip": {"at": "goldie.lost", "mood": "any", "say": [["goldie", "Don't sell! You're down ninety percent! You've never been cheaper!"]]},
	"gl_round": {"at": "goldie.lost", "mood": "any", "say": [["goldie", "Hey. I've failed eight hundred times. You're at, what, one?"], ["goldie", "It gets funny around thirty. Get up."]]},
	"gl_lick": {"at": "goldie.lost", "mood": "any", "say": [["goldie", "Runway, no. No licking. ...One lick."]]},
	# ---- she stands around with him afterwards
	"gt_office": {"at": "goldie.talk", "say": [["goldie", "Welcome to the new office! Nine square metres! No walls!"], ["goldie", "He ate the walls. All four. He's very involved."]]},
	"gt_hat": {"at": "goldie.talk", "echo": "staff", "need": ["gb_chairs"], "say": [["goldie", "You could sit down. If you want. I have forty chairs."], ["goldie", "...Nobody has ever sat on number two."]]},
	"gt_job": {"at": "goldie.talk", "mood": "home", "say": [["goldie", "I have one customer now! A real one! He's chewing my sleeve!"], ["goldie", "He's never asked me for a number. Not one. I keep waiting."]]},
	"gt_deck": {"at": "goldie.talk", "mood": "home", "say": [["goldie", "He ate the pitch deck. All sixty slides, one bite."], ["goldie", "Best review it ever got."]]},
}

const BARKS := {
	"goldie": {
		"house": ["Welcome to the top floor! It has one seat! It's this one!", "Up here! Two minutes! Bring a pen!", "Don't mind the smoke! That's forty percent marketing!"],
		"again": ["You came back! One hundred percent of you! That's my best number!", "Twice makes you a regular! You get a chair! It has three legs!", "Round two! Or twelve! I love rounds!"],
		"grave": ["You died last time! Once is plenty! That one does NOT have to grow!", "I told them you'd be back! Three of them! Two were chairs!"],
		"door": ["The meeting has moved! Ground floor! Starts in one second!", "Okay, plan B! There are twenty-six of these!"],
		"noted": ["You said no on the road! He heard about it. Twice.", "From the road! You owe me forty seconds!"],
		"last": ["One more thing! There's always one more thing!"],
		"bow": ["That's a wrap! Ten out of ten! Ow!", "Good meeting! Two people, one fire! Can somebody find my other shoe?"],
		"air": ["You're up! You're up two hundred percent! Sell! SELL!", "Hey, that's his airspace! He has one airspace!"],
		"pale": ["You look how I feel, and I've been up for six years! Drink something!", "You're running at ten percent! I do that every day!"],
		"down": ["No, no, get up! You're a hundred percent of my audience!", "Up! You've done eighty percent! I made that up! Get UP!"],
		"many": ["A whole board! Four chairs, quick!", "You brought friends! That's five percent each!"],
		"dance": ["Yes! That's our Friday! We have one Friday!"], "taunt": ["I'll put that on slide three!"], "laugh": ["Laugh! They laughed at the first egg! ...At the first office!"], "wave": ["Hi! Hi! Two hands! Great energy!"], "bow_to": ["Stand up, please! We're all equal here! There's one of me!"],
		"plain": ["No logo? I can fix that. Six percent."], "crown": ["Is that crown real? How many sheep is that? Twelve? Fifteen?"], "shades": ["Nice sunglasses! That's two of us! That's a brand!"], "suit": ["A suit! Are you a bank? Blink two times for bank!"], "piggy": ["We have the same piggy! Mine's got four coins in it!"], "dino": ["Don't move. He thinks you're a cousin. One of thirty."], "propeller": ["That hat is going places! At four hundred turns a minute!"],
		"busy": ["Can't talk, he found a fence. One fence so far.", "Two seconds! He's chewing something and I had five keys!"],
		"fell_headhunter": ["You beat Odette? I owe her forty! Do I still owe her forty?"], "fell_abszero": ["You met Bianca! Did she say it was me? It was one button!"], "fell_hoa": ["Margot fined me for him. Per foot! He has four!"], "fell_meltdown": ["Petra gave us zero stars. Zero! She wouldn't even hold his foot!"], "fell_hermit": ["Were you at Mira's party? He ate one buffet. The whole one."], "fell_innerpeace": ["Noor LOVED my pitch! One hour! She closed her eyes, that's how much!"],
		# nothing to sell any more
		"h_house": ["Up here! No pitch! He just likes the view! That's two of us!", "Free rides! Zero percent! Hold on to me, he's ticklish!"],
		"h_again": ["It's you! He kept you half a sheep! HALF! He never does that!", "You're back! He's been watching that road for three days!"],
		"h_door": ["My turn! I've slept! You should be ten percent more scared!", "He gets a break! It's in his contract! It has one line: LUNCH!"],
		"h_noted": ["Road, then here! I said two out of three! I think! I stopped counting!"],
		"h_last": ["One more thing! And then lunch! He's looked at me four times!"],
		"h_bow": ["Good fight! You get one lick! That's the maximum!"],
		"h_pale": ["You look how I used to feel! Go to bed! Eight hours! It's free!"],
		"h_many": ["You brought friends! Can anybody hold one dragon? For one minute?"],
		"h_dance": ["Look, he's copying you! Left foot! Other left! Four lefts!"], "h_taunt": ["I used to put those on slide three! Now I just enjoy them!"], "h_laugh": ["Yes! He's doing it too! That's two of you! That's smoke! Duck!"], "h_bow_to": ["Stand up! He thinks you found food! You have three seconds!"],
		"h_plain": ["No logo! Me neither! Mine took four days to wash out!"], "h_suit": ["A suit! I'm closed! I have one dragon and he's not for sale! Shoo!"],
		"h_busy": ["Shh. He's asleep. One hour and four minutes. It's a record.", "Can't talk, he's learning to sit. We're at forty percent sit."],
	},
	"goldie_early": {
		"door": ["Forty seconds! Clock's running!", "Great! A live demo! My first one!"], "again": ["You again! That's two meetings! That's a relationship!", "Same road, new slide! Slide four!"], "grave": ["You're alive! My numbers had you at zero!"],
		"turn": ["Okay, okay, forget slides one to fifty!", "Can I be real for ten seconds?"], "last": ["Final offer! And after that, one more!"], "bow": ["Let's circle back!"],
		"air": ["People walk away! Nobody's ever gone UP before! You're number one!"], "pale": ["You look eighty percent dead! Keep the other twenty!"], "down": ["Oh no. No no no. I've never had one go THIS badly!"], "many": ["You brought your whole board! Hi! Hi! Hi, number three!"],
		"dance": ["Is that a yes? It looks like seventy percent yes!"], "taunt": ["Love the honesty! You're in the top two percent of rude!"], "laugh": ["Funny, right? It gets sad on slide six."], "wave": ["Hi! See, we're friends! Friends get two percent!"], "bow_to": ["Up! Get up! I'm twenty-four!"],
		"plain": ["First job? Mine too. For six years."], "crown": ["Royal money! Finally! What are you, one kingdom? Two?"], "shades": ["Nice sunglasses! That's two of us! That's a brand!"], "suit": ["You're from a bank. I can smell four kinds of paper."], "piggy": ["Is that piggy taken? Can I talk to it for one minute?"],
		"busy": ["In three minutes! I'm in a meeting! With a tree!"],
		"h_door": ["No pitch! Look! Two empty hands! Okay, one megaphone!"], "h_again": ["It's you! I don't need money! I need ONE good fight!"], "h_turn": ["That was me tired! This is me with eight hours of SLEEP!"], "h_last": ["Last round! The other kind of round I gave up! In one day!"], "h_bow": ["He's awake! It's two o'clock! Bye!"],
		"h_air": ["He's scared of heights! Don't tell anybody! He's fourteen metres long!"], "h_many": ["All of you, one of me, and he's asleep! This is almost fair!"], "h_dance": ["I know this one! It has four steps! I know two!"], "h_laugh": ["Right? I haven't laughed like this in six years! It hurts HERE!"], "h_wave": ["Hi! See, we're friends! Zero percent! Just friends!"],
		"h_plain": ["First job? I just quit mine! Ten out of ten! Try it!"], "h_crown": ["Royal money! Look at me not wanting it! ...How much, though?"], "h_suit": ["A bank! You're too late! It's all gone! Look, two empty pockets!"], "h_piggy": ["Is that piggy taken? I don't want the coins. Just one hug."], "h_busy": ["Shh. He's asleep. Behind that hill. Behind both hills."],
	},
}
const WEAR := {
	"goldie": [[Look.HAT, 6, "crown"], [Look.HAT, 21, "propeller"], [Look.OUTFIT, 10, "dino"], [Look.BACK, 11, "piggy"], [Look.FACE, 2, "shades"], [Look.OUTFIT, 2, "suit"]],
	"goldie_early": [[Look.HAT, 6, "crown"], [Look.BACK, 11, "piggy"], [Look.FACE, 2, "shades"], [Look.OUTFIT, 2, "suit"]],
}

var beast: Boss                # RUNWAY, small and well behaved, next to her
func can(k: String) -> bool: return k != "gu_last" or not Story.knows(k)      # "last update ever" is only true once. After that she cannot help it
func tick() -> void:
	_with_him(); if not Net.is_host: return
	var p := Game.player; var near: Dictionary = Story.page.get("near", {})
	if near.has("goldie_early"):      # whoever just walks on meets her again further down the road. Twice, and then she takes the hint
		if is_instance_valid(Game.boss) and Game.boss.type == "burnrate" or Game.bosses_down.has("burnrate"): Story.leave("goldie_early")
		elif Vector3(near.goldie_early[0], near.goldie_early[1], near.goldie_early[2]).distance_to(p.global_position) > 260.0 and int(Story.x("goldie_met")) < 3: Story.leave("goldie_early")
	elif Game.tier() >= 1 and not Game.bosses_down.has("burnrate") and not Story.x("goldie_no", 0) and int(Story.x("goldie_met")) < 3 and World.I.on_road(p.global_position.x, p.global_position.z) and Story.calm(45.0):
		var v := Vector3(p.velocity.x, 0, p.velocity.z); var d := v.normalized() if v.length() > 2.0 else Vector3(-sin(p.yaw), 0, -cos(p.yaw)); var q := Vector3.INF
		for i in 14: var w := Story.by(p.global_position + d.rotated(Vector3.UP, randf_range(-0.2, 0.2) * i) * 30.0, 0.0, 6.0); if World.I.on_road(w.x, w.z): q = w; break
		if q.is_finite(): Story.put("goldie_met", int(Story.x("goldie_met")) + 1); Story.visit("goldie_early", q, "goldie_early")
	if Game.bosses_down.has("burnrate") and not near.has("goldie") and not Story.x("goldie_about", 0) and Story.calm(35.0) and p.global_position.distance_to(_lair()) > 90.0: Story.put("goldie_about", 1); Story.visit("goldie", Story.by(p.global_position, 14.0, 26.0))
	if Game.tier() >= 2 and (not Game.bosses_down.has("burnrate") or Story.home(id)) and Story.calm(50.0): Story.cue("goldie.update")
func _lair() -> Vector3: var a := Geo.arena("burnrate"); return Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y)
func fell(b: Boss) -> void: if b.type == "goldie_early": Story.put("goldie_no", 1)
func heard(k: String) -> void:
	if k == END and is_instance_valid(Game.boss) and Game.boss.has_method("raise_foot"): var b := Game.boss; Game.later(1.0 + Story.time_of(Loc.t(SCENES[k].say[0][1])) + 1.9, func(): if is_instance_valid(b): b.raise_foot())
func _with_him() -> void:
	var v = Story.here.get("goldie"); if not is_instance_valid(v): beast = null; return
	if is_instance_valid(beast): return
	beast = Boss.new(); v.add_child(beast); beast.exhibit("burnrate"); beast.set_process(false); beast.scale = Vector3.ONE * 0.34; beast.position = Vector3(2.9, 0, 1.4); beast.position.y = World.I.height(v.position.x + 2.9, v.position.z + 1.4, v.position.y) - v.position.y
func step(dt: float) -> void:
	if not is_instance_valid(beast): return
	var p := Game.player; var d := p.global_position - beast.global_position; if d.length() > 70.0: return
	beast.visuals(dt); beast.rotation.y = lerp_angle(beast.rotation.y, atan2(-d.x, -d.z), dt * 2.0); beast.position.x = 2.9 + sin(beast.bt * 0.7) * 0.2
	if randf() < dt * 0.6: Fx.smoke(beast.global_position + Vector3.UP * 3.0, Color(0.6, 0.55, 0.5), 2, 0.7)
func clear() -> void: beast = null
