extends Tale
## ROXY wished it would all just work for once. It does: once, whenever she hits it. At midnight her day is overwritten, so she writes herself notes. One of
## them is about you, and it is much older than today.

const WHO := {
	"roxy": {"n": "Roxy", "guise": "roxy", "title": "ROXY, IT SUPPORT", "sub": "It works if you hit it", "c": Color("ff6fb8"), "pitch": 1.3, "hint": "She drops in on 404 Flats whenever BLUE SCREEN gets going."},
	"bluescreen": {"n": "Blue Screen", "c": Color("4d7dff"), "pitch": 0.55},
}
const END := "rb_clock"
const BOSS := {"bluescreen": {"file": "roxy", "acts": [["roxy_whack", "roxy_gear", "roxy_cable", "roxy_number", "roxy_throw", "roxy_onoff"], ["roxy_update", "roxy_escalate", "roxy_plug", "roxy_undo", "roxy_cans", "roxy_saved"]], "ink": [Barrage.PIXEL, 6, 5], "info": {"r": 1.6, "h": 2.4, "sp": 18.0}, "counter": {"air": "firewall", "far": "roxy_whack", "built": "inspect"}, "anger": "ROXY opens another can"}}
const PLACE := {"roxy.door": "When she drops in", "roxy.bow": "When she is beaten", "roxy.lost": "When she beats you", "roxy.talk": "Later, next to something broken", "roxy.call": "The help desk calls you, on the way"}

## What BLUE SCREEN has to say for itself, and after which letters it is over. It never gets any further, and it slowly begins to suspect something.
const COCKY := [
	["I am eternal. I am inevitable. Nothing in this world can inter", "I am eternal. I am inevitable. Nothing in this world can interrupt me."],
	["At last, a worthy opponent. I wrote a speech. Page one of four hun", "At last, a worthy opponent. I wrote a speech. Page one of four hundred."],
	["Kneel! I have crashed banks, trains and two wed", "Kneel! I have crashed banks, trains and two weddings, and tonight I crash you."],
	["Do you know who I am? I am the last thing anybody ever se", "Do you know who I am? I am the last thing anybody ever sees."],
	["Behold my true form! It is loading. It is at ninety-nine per", "Behold my true form! It is loading. It is at ninety-nine percent."],
	["Before I destroy you, please rate your experience from one to fi", "Before I destroy you, please rate your experience from one to five."],
	["There is no escape key. I ate it. I also ate the spa", "There is no escape key. I ate it. I also ate the space bar."],
	["I have waited a thousand years for this, and I will not be rush", "I have waited a thousand years for this, and I will not be rushed."],
	["Funny. I feel as if I had said all of this be", "Funny. I feel as if I had said all of this before."],
	["I have no weakness. None. Except, perhaps, a very large ham", "I have no weakness. None. Except, perhaps, a very large hammer."],
	["This time I checked the sky first. It is clear. Nobody is com", "This time I checked the sky first. It is clear. Nobody is coming."],
	["I will be brief. Fear me. There! I fini", "I will be brief. Fear me. There! I finished!"],
	["Please. Only once. Let me get to the end of one sen", "Please. Only once. Let me get to the end of one sentence."],
	["Do not look up. Why are you looking up? What is up the", "Do not look up. Why are you looking up? What is up there?"],
]
const FIXED := "Fixed it. Next ticket."

const SCENES := {
	# ---- she has just landed
	"rd_queue": {"at": "roxy.door", "say": [["roxy", "Four hundred open tickets, and then you! 401! Hi, 401!"], ["roxy", "What's broken? Don't say \"nothing\". Everybody says nothing."]]},
	"rd_cans": {"at": "roxy.door", "say": [["roxy", "Nine cans of the green stuff. I can hear the colour of your shoes."], ["roxy", "Hold still, 401. This won't hurt me at all. HA!"]]},
	"rd_note": {"at": "roxy.door", "echo": "note", "say": [["roxy", "Wait, wait. New ticket has a note. \"Be nice to this one.\""], ["roxy", "That's my handwriting. I've never seen you in my life."]]},
	"rd_wish": {"at": "roxy.door", "echo": "wish", "say": [["roxy", "I wished it would all just work for once."], ["roxy", "It does! Once! Then I have to hit it again."]]},
	"rd_poster": {"at": "roxy.door", "echo": "ada", "say": [["roxy", "Somebody built everything under the floor in ONE weekend. Ada!"], ["roxy", "I have a poster. It's a photo of a cable. HER cable."]]},
	"rd_twice": {"at": "roxy.door", "echo": "note", "need": ["rd_note", "rb_tape"], "say": [["roxy", "Second note. \"They come back. Every time. Let them win.\""], ["roxy", "Past me has gone soft. Today me has a HAMMER."]]},
	"rd_you": {"at": "roxy.door", "mood": "home", "say": [["roxy", "It's YOU! I know you! I know your whole FACE!"], ["roxy", "I've been saving that up since yesterday! I HAVE a yesterday!"]]},
	"rd_none": {"at": "roxy.door", "mood": "home", "say": [["roxy", "You don't have a ticket. I checked. You're not broken."], ["roxy", "I just like this bit. Ready? HA!"]]},
	# ---- she has lost
	"rb_ow": {"at": "roxy.bow", "say": [["roxy", "Ticket closed. Reason: ow. Solution: ow."], ["roxy", "You hit things until they work! We should get JACKETS!"]]},
	"rb_name": {"at": "roxy.bow", "echo": "note", "say": [["roxy", "What's your name? I'll write it down, for tomorrow."], ["roxy", "...Oh. It's already here. Three times."]]},
	"rb_hi": {"at": "roxy.bow", "echo": "ada", "say": [["roxy", "If you ever meet Ada, don't say I said hi."], ["roxy", "Say it was somebody normal. Say they were very calm."]]},
	"rb_tape": {"at": "roxy.bow", "echo": "note", "need": ["rd_note"], "say": [["roxy", "The note about you. Look, the tape's gone yellow."], ["roxy", "How long have I known you?"]]},
	"rb_thanks": {"at": "roxy.bow", "echo": "midnight", "need": ["rt_midnight"], "say": [["roxy", "Margot hugged me today. She said, \"after everything you did\"."], ["roxy", "I said \"any time\". What did I do? What did I DO?"]]},
	"rb_clock": {"at": "roxy.bow", "first": true, "need": ["rb_tape", "rb_thanks"], "say": [["roxy", "Huh. My clock's stuck. One minute to midnight."], ["roxy", "Easy. One tap. ...One tap and I'm new again."], ["roxy", "You know what? Leave it. I like it broken."]]},
	"rb_late": {"at": "roxy.bow", "mood": "home", "say": [["roxy", "Good one! Come back tomorrow? I'll KNOW if you didn't!"]]},
	"rb_grudge": {"at": "roxy.bow", "mood": "home", "say": [["roxy", "OW! That's the same knee as last time!"], ["roxy", "I remember the KNEE! This is the best day ever!"]]},
	# ---- you have lost to her
	"rl_try": {"at": "roxy.lost", "mood": "any", "say": [["roxy", "Have you tried lying down and getting up again?"], ["roxy", "You're halfway! You've done the first half!"]]},
	"rl_great": {"at": "roxy.lost", "say": [["roxy", "Don't be embarrassed. I won't remember a thing."], ["roxy", "I'll write down that you were great. Tomorrow I'll believe it."]]},
	"rl_warranty": {"at": "roxy.lost", "mood": "any", "say": [["roxy", "Oh, come on, it was ONE tap! Where's your button? Is it this one?"]]},
	"rl_keep": {"at": "roxy.lost", "mood": "home", "say": [["roxy", "I'll remember this one! ...Do you want me to remember this one?"]]},
	# ---- somewhere else. She has never seen you before
	"rt_soup": {"at": "roxy.talk", "say": [["roxy", "Hi! First time here? I fixed the drinks machine! It does soup now."], ["roxy", "Nobody asked for soup. Hey, have we met? No? Shame!"]]},
	"rt_midnight": {"at": "roxy.talk", "echo": "midnight", "need": ["rb_name"], "say": [["roxy", "Midnight wipes my day. All of it. So: notes!"], ["roxy", "Lunch is always a surprise. So is everybody's name."]]},
	"rt_petra": {"at": "roxy.talk", "say": [["roxy", "Petra wrote me up for hitting a ladder. The ladder was ASKING."], ["roxy", "It passed inspection after. You're welcome, Petra."]]},
	"rt_thermo": {"at": "roxy.talk", "say": [["roxy", "I did NOT touch the thermostat. I'd have a note."], ["roxy", "...I have a note. It says \"don't mention the thermostat\"."]]},
	"rt_lunch": {"at": "roxy.talk", "mood": "home", "say": [["roxy", "Ask me what I had for lunch YESTERDAY. Go on! Ask!"], ["roxy", "Soup! It was awful! I remember ALL of it!"]]},
	"rt_wall": {"at": "roxy.talk", "mood": "home", "say": [["roxy", "I took my notes down. There's a wall under there! It's green!"], ["roxy", "I kept yours. Don't make a face. It's holding the wall up."]]},
	# ---- the help desk calls you
	"rc_noise": {"at": "roxy.call", "say": [["roxy", "Help desk! Somebody reported a noise. It's you. You're the noise."], ["roxy", "Can you turn it off? No? On again, then. Closing ticket!"]]},
	"rc_cable": {"at": "roxy.call", "say": [["roxy", "Help desk! Is your world plugged in? Follow the cable."], ["roxy", "Further. Further. ...Is it breathing? Okay, let go of it."]]},
	"rc_dial": {"at": "roxy.call", "echo": "midnight", "need": ["rt_midnight"], "say": [["roxy", "Help desk! First call of the day! Who's this?"], ["roxy", "...Why are you number one on my speed dial?"]]},
	"rc_nothing": {"at": "roxy.call", "mood": "home", "say": [["roxy", "Help desk! Nothing's broken! I'm just calling!"], ["roxy", "Is this what people do? This is GREAT. Bye!"]]},
}

const BARKS := {
	"roxy": {
		"again": ["Ticket reopened! Hi, whoever you are!", "Next! Oh, you look like a repeat."], "grave": ["The system says you're dead. I'll just hit the system.", "You're marked as deleted! HA! Undo!"],
		"door": ["Next ticket! What did you spill on it?", "Hi! Did you try hitting it? Watch this!"], "turn": ["Can number TEN! I can see the BACK of my HEAD!", "Turbo button! I FOUND the TURBO BUTTON!"],
		"last": ["Okay! Have you tried EVERYTHING, off and on again?"], "bow": ["Ticket closed. Ow. OW. Closed.", "You broke me! Write that down! No, really, write it down."],
		"air": ["Come down! The help desk is on the GROUND floor!", "Who gave you admin rights to the SKY?"], "pale": ["You're making the red light noise. That's a bad noise.", "Your battery's at three! Who lets it get to THREE?"],
		"down": ["Is it plugged in? 401? Are you plugged in?", "I barely TAPPED that!"], "many": ["One ticket per person! ONE! Form a line!"], "dance": ["Oh, that's the dance the printer does!"], "taunt": ["HA! That's going in the ticket! Word for word!"],
		"laugh": ["HA! ...What are we laughing at? I love it!"], "wave": ["Hi! Hi! Have we met? Hi!"], "bow_to": ["Get up, the floor's not fixed yet!"],
		"plain": ["Factory settings! You're wearing FACTORY SETTINGS!"], "aerial": ["Your hat gets four channels. I can hear the weather."], "sign": ["You've got a note on your back too! Same tape!"], "plaster": ["PLASTERS! Which wall did you fix?"], "helmet": ["Where did you get a hat with DRINKS on it? Answer me!"], "space": ["Did you come from the server room? It IS cold in there."], "cone": ["A cone! So YOU'RE the outage!"],
		"busy": ["One sec, it's nearly working. It's making the good smoke.", "Shh. If I walk away slowly, it stays fixed."],
		# after her clock has stopped: she knows you
		"h_again": ["It's YOU again! AGAIN! I finally know what AGAIN is!", "Ticket 401! No, wait! You have a NAME! I KNOW it!"], "h_grave": ["You died last time! I REMEMBER! It was HORRIBLE! Hi!"],
		"h_door": ["No ticket! No note! I just KNOW you! HA!", "Mind the knee! It's still sore from LAST time!"], "h_bow": ["Ow! I'm going to remember that! I really AM!"], "h_down": ["Come on, up! I'd have to REMEMBER this one!"],
		"h_laugh": ["HA! That's the one from yesterday! It's even funnier TWICE!"], "h_wave": ["Hi! Hi! We've met! We have SO met!"], "h_sign": ["I took all my notes down, and you're still wearing yours!"], "h_plaster": ["PLASTERS! You had those yesterday! I REMEMBER your PLASTERS!"],
		"h_busy": ["One sec. It broke yesterday too. Same place! I LOVE that!", "Shh. If I walk away slowly, it stays fixed."],
		"h_fell_abszero": ["Bianca says thanks for the printer. I REMEMBER the printer!"], "h_fell_hoa": ["Margot's doorbell? That was ME! I was THERE when I did it!"],
		"fell_meltdown": ["You beat Petra? Did she HIT anything? Please say yes!"], "fell_burnrate": ["You met the dragon! I fixed his hiccups! With a door!"], "fell_abszero": ["Bianca says thanks for the lodge printer. What printer?"], "fell_legacy": ["You were DOWN there? Did you touch anything? Did SHE touch anything?"], "fell_oldgrowth": ["Ash apologised to my hammer. It's still blushing."], "fell_hoa": ["Margot's doorbell? Me! I think! It has my dent in it!"],
	},
}
const WEAR := {"roxy": [[Look.HAT, 18, "helmet"], [Look.HAT, 17, "aerial"], [Look.HAT, 9, "cone"], [Look.BACK, 10, "sign"], [Look.FACE, 10, "plaster"], [Look.OUTFIT, 8, "space"]]}

func tick() -> void:
	_beside(); if not Net.is_host: return
	var p := Game.player
	if Game.bosses_down.has("bluescreen") and not Story.page.get("near", {}).has("roxy") and not Story.x("roxy_about", 0) and Story.calm(35.0) and p.global_position.distance_to(_flats()) > 90.0: Story.put("roxy_about", 1); Story.visit("roxy", Story.by(p.global_position, 14.0, 26.0))
	if Game.tier() >= 3 and (not Game.bosses_down.has("bluescreen") or Story.home(id)) and Story.calm(50.0): Story.cue("roxy.call")
func _flats() -> Vector3: var a := Geo.arena("bluescreen"); return Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y)

var machine: MeshInstance3D    # what she is fixing when you meet her again
func _beside() -> void:
	var v = Story.here.get("roxy"); if not is_instance_valid(v): machine = null; return
	if is_instance_valid(machine): return
	machine = MeshInstance3D.new(); machine.mesh = load("res://actors/cast/roxy.gd").shape(1); machine.material_override = v.rig.mat; v.add_child(machine); machine.position = Vector3(1.7, 0, 0.5); var o: Vector3 = Game.player.global_position - v.position; machine.rotation = Vector3(0, atan2(-o.x, -o.z), 0.09); machine.scale = Vector3.ONE * 0.8
func step(_dt: float) -> void: if is_instance_valid(machine) and randf() < 0.05 and machine.global_position.distance_to(Game.player.global_position) < 50.0: Fx.sparks(machine.global_position + Vector3.UP * 1.6, Color("ffe45c"), 3, 4.0); machine.rotation.z = 0.09 + randf_range(-0.03, 0.03)
func clear() -> void: machine = null
