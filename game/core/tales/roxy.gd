extends Tale
## ROXY wished it would all just work for once. It does: once, whenever she hits it. At midnight her day is overwritten, so she writes herself notes. One of
## them is about you, and it is much older than today.

const WHO := {
	"roxy": {"n": "Roxy", "guise": "roxy", "title": "ROXY, IT SUPPORT", "sub": "It works if you hit it", "c": Color("ff6fb8"), "pitch": 1.3, "hint": "She drops in on 404 Flats whenever BLUE SCREEN gets going."},
}
const END := "rb_clock"
const BOSS := {"roxy": {"file": "roxy", "guest": true, "tune": "bluescreen", "acts": [["roxy_whack", "roxy_gear", "roxy_cable", "roxy_number", "roxy_throw", "roxy_onoff"], ["roxy_update", "roxy_escalate", "roxy_plug", "roxy_undo", "roxy_cans", "roxy_saved"]], "ink": [Barrage.PIXEL, 6, 5], "info": {"r": 1.6, "h": 2.4, "sp": 18.0}, "counter": {"air": "firewall", "far": "roxy_whack", "built": "inspect"}, "anger": "ROXY opens another can"}}
const PLACE := {"roxy.door": "When she drops in", "roxy.bow": "When she is beaten", "roxy.talk": "When she has a minute"}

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
	# ---- somewhere else. She has never seen you before
	"rt_soup": {"at": "roxy.talk", "say": [["roxy", "Hi! First time here? I fixed the drinks machine! It does soup now."], ["roxy", "Nobody asked for soup. Hey, have we met? No? Shame!"]]},
	"rt_midnight": {"at": "roxy.talk", "echo": "midnight", "need": ["rb_name"], "say": [["roxy", "Midnight wipes my day. All of it. So: notes!"], ["roxy", "Lunch is always a surprise. So is everybody's name."]]},
	"rt_petra": {"at": "roxy.talk", "say": [["roxy", "Petra wrote me up for hitting a ladder. The ladder was ASKING."], ["roxy", "It passed inspection after. You're welcome, Petra."]]},
	"rt_thermo": {"at": "roxy.talk", "say": [["roxy", "I did NOT touch the thermostat. I'd have a note."], ["roxy", "...I have a note. It says \"don't mention the thermostat\"."]]},
	"rt_lunch": {"at": "roxy.talk", "mood": "home", "say": [["roxy", "Ask me what I had for lunch YESTERDAY. Go on! Ask!"], ["roxy", "Soup! It was awful! I remember ALL of it!"]]},
	"rt_wall": {"at": "roxy.talk", "mood": "home", "say": [["roxy", "I took my notes down. There's a wall under there! It's green!"], ["roxy", "I kept yours. Don't make a face. It's holding the wall up."]]},
	# ---- the help desk calls you
	"rc_noise": {"at": "roxy.talk", "say": [["roxy", "Help desk! Somebody reported a noise. It's you. You're the noise."], ["roxy", "Can you turn it off? No? On again, then. Closing ticket!"]]},
	"rc_cable": {"at": "roxy.talk", "say": [["roxy", "Help desk! Is your world plugged in? Follow the cable."], ["roxy", "Further. Further. ...Is it breathing? Okay, let go of it."]]},
	"rc_dial": {"at": "roxy.talk", "echo": "midnight", "need": ["rt_midnight"], "say": [["roxy", "Help desk! First call of the day! Who's this?"], ["roxy", "...Why are you number one on my speed dial?"]]},
	"rc_nothing": {"at": "roxy.talk", "mood": "home", "say": [["roxy", "Help desk! Nothing's broken! I'm just calling!"], ["roxy", "Is this what people do? This is GREAT. Bye!"]]},
}

const BARKS := {
	"roxy": {
		"grave": ["The system says you're dead. I'll just hit the system.", "You're marked as deleted! HA! Undo!"],
		"turn": ["Can number TEN! I can see the BACK of my HEAD!", "Turbo button! I FOUND the TURBO BUTTON!"],
		"many": ["One ticket per person! ONE! Form a line!"],
		"plain": ["Factory settings! You're wearing FACTORY SETTINGS!"], "aerial": ["Your hat gets four channels. I can hear the weather."], "sign": ["You've got a note on your back too! Same tape!"], "plaster": ["PLASTERS! Which wall did you fix?"], "helmet": ["Where did you get a hat with DRINKS on it? Answer me!"], "space": ["Did you come from the server room? It IS cold in there."], "cone": ["A cone! So YOU'RE the outage!"],
		"busy": ["One sec, it's nearly working. It's making the good smoke.", "Shh. If I walk away slowly, it stays fixed."],
		# after her clock has stopped: she knows you
		"h_grave": ["You died last time! I REMEMBER! It was HORRIBLE! Hi!"],
		"h_sign": ["I took all my notes down, and you're still wearing yours!"], "h_plaster": ["PLASTERS! You had those yesterday! I REMEMBER your PLASTERS!"],
		"h_busy": ["One sec. It broke yesterday too. Same place! I LOVE that!", "Shh. If I walk away slowly, it stays fixed."],
		"h_fell_abszero": ["Bianca says thanks for the printer. I REMEMBER the printer!"], "h_fell_hoa": ["Margot's doorbell? That was ME! I was THERE when I did it!"],
		"fell_meltdown": ["You beat Petra? Did she HIT anything? Please say yes!"], "fell_burnrate": ["You met the dragon! I fixed his hiccups! With a door!"], "fell_abszero": ["Bianca says thanks for the lodge printer. What printer?"], "fell_legacy": ["You were DOWN there? Did you touch anything? Did SHE touch anything?"], "fell_oldgrowth": ["Ash apologised to my hammer. It's still blushing."], "fell_hoa": ["Margot's doorbell? Me! I think! It has my dent in it!"],
	},
}
const WEAR := {"roxy": [[Look.HAT, 18, "helmet"], [Look.HAT, 17, "aerial"], [Look.HAT, 9, "cone"], [Look.BACK, 10, "sign"], [Look.FACE, 10, "plaster"], [Look.OUTFIT, 8, "space"]]}


func tick() -> void: _beside()
var machine: MeshInstance3D    # what she is fixing when you meet her again
func _beside() -> void:
	var v = Story.here.get("roxy"); if not is_instance_valid(v) or v.duel != "": machine = null; return
	v.still = true
	if is_instance_valid(machine): return
	machine = MeshInstance3D.new(); machine.mesh = load("res://actors/cast/roxy.gd").shape(1); machine.material_override = v.rig.mat; v.add_child(machine); machine.position = Vector3(1.7, 0, 0.5); var o: Vector3 = Game.player.global_position - v.position; machine.rotation = Vector3(0, atan2(-o.x, -o.z), 0.09); machine.scale = Vector3.ONE * 0.8
func step(_dt: float) -> void: if is_instance_valid(machine) and randf() < 0.05 and machine.global_position.distance_to(Game.player.global_position) < 50.0: Fx.sparks(machine.global_position + Vector3.UP * 1.6, Color("ffe45c"), 3, 4.0); machine.rotation.z = 0.09 + randf_range(-0.03, 0.03)
func clear() -> void: machine = null
