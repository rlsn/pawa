extends Tale
## MARGOT wished that her street would never change, so that her little sister would know it when she came home. THEA, somewhere in THE GRIDLOCK, wished to get
## home, and forgot to say when. Neither of them ever says it all.

const WHO := {
	"margot": {"n": "Margot", "guise": "margot", "title": "MARGOT, THE CHAIRWOMAN", "sub": "The porch light stays on", "c": Color("5fae7a"), "pitch": 0.84, "hint": "She lives in Mellow Springs, inside THE HOMEOWNERS."},
	"thea": {"n": "Thea", "guise": "thea", "c": Color("5aa9ff"), "pitch": 1.08, "hint": "A voice on the car radio. She is somewhere in THE GRIDLOCK."},
}
const END := "c_home"
const BOSS := {"hoa": {"file": "margot"}}
const PLACE := {"margot.door": "When she steps outside", "margot.bow": "When she is beaten", "margot.lost": "When she beats you", "margot.talk": "In front of the house", "thea.call": "On the radio, somewhere on the way", "thea.jam": "In the middle of THE GRIDLOCK", "thea.clear": "When THE GRIDLOCK stops", "thea.talk": "In front of the house"}

const SCENES := {
	# ---- she steps out of the house
	"m_light": {"at": "margot.door", "echo": "light", "say": [["margot", "You have knocked down my house."], ["margot", "The porch light stays on. That is not up for a vote."]]},
	"m_drive": {"at": "margot.door", "echo": "car", "say": [["margot", "Nobody parks in that driveway."], ["margot", "Nobody. I have it in writing."]]},
	"m_tidy": {"at": "margot.door", "echo": "street", "say": [["margot", "Not one hedge out of place, in all this time."], ["margot", "Somebody may need to recognise it."]]},
	"m_dinner": {"at": "margot.door", "echo": "six", "say": [["margot", "You're late. Dinner is at six. It is always at six."], ["margot", "Two plates. Don't look at me like that."]]},
	"m_minutes": {"at": "margot.door", "echo": "street", "say": [["margot", "Item one: you. There is no item two."], ["margot", "Nobody else wanted to be chairwoman. I was nineteen."]]},
	"m_wish": {"at": "margot.door", "echo": "wish", "need": ["m_tidy"], "say": [["margot", "They asked what I wished for. I said: my street, exactly as it is."], ["margot", "The girl wrote it down so neatly."]]},
	"m_road": {"at": "margot.door", "echo": "car", "need": ["m_drive"], "say": [["margot", "You came by road? Did you see a blue car? One headlight."], ["margot", "...Never mind. Raise your hand before you speak."]]},
	"m_unkind": {"at": "margot.door", "echo": "row", "need": ["m_dinner"], "say": [["margot", "I told her not to come back until she had grown up."], ["margot", "It was a Tuesday. She took the car."]]},
	"m_home": {"at": "margot.door", "mood": "home", "say": [["margot", "Thea, stay inside. This is only a meeting."], ["margot", "Now. Where were we? Ah, yes. Your behaviour."]]},
	"m_shoes": {"at": "margot.door", "mood": "home", "say": [["margot", "You again! She said you would come."], ["margot", "Shoes off the lawn. Then we fight."]]},
	# ---- she has lost
	"b_light": {"at": "margot.bow", "echo": "light", "say": [["margot", "Turn the light off when you go."], ["margot", "...No. No, leave it on."]]},
	"b_hedge": {"at": "margot.bow", "echo": "street", "say": [["margot", "The hedge will need doing again."], ["margot", "She hated that job. She always did it."]]},
	"b_key": {"at": "margot.bow", "echo": "light", "say": [["margot", "There is a key under the third gnome."], ["margot", "It isn't for you."]]},
	"b_fine": {"at": "margot.bow", "echo": "six", "say": [["margot", "Your fine is waived. Don't tell the committee."], ["margot", "I am the committee."]]},
	"b_cake": {"at": "margot.bow", "echo": "cake", "need": ["m_dinner"], "say": [["margot", "Take some cake. It has been in the freezer a while."], ["margot", "Leave the piece with the candle."]]},
	"b_sorry": {"at": "margot.bow", "echo": "row", "need": ["m_unkind"], "say": [["margot", "I put \"sorry\" in the minutes every month."], ["margot", "Nobody has ever seconded it."]]},
	"b_horn": {"at": "margot.bow", "echo": "car", "need": ["m_road"], "say": [["margot", "If you do see a blue car, don't honk."], ["margot", "She gets flustered."]]},
	"b_found": {"at": "margot.bow", "mood": "home", "first": true, "say": [["margot", "Quiet. ...That's her horn."], ["margot", "THAT'S HER HORN. Meeting adjourned!"]]},
	"b_leftovers": {"at": "margot.bow", "mood": "home", "say": [["margot", "Well fought. You're staying for dinner."], ["margot", "Three plates. I counted."]]},
	# ---- you have lost to her
	"l_blanket": {"at": "margot.lost", "mood": "any", "say": [["margot", "Oh, get up. You'll catch a cold."], ["margot", "...There's a blanket in the hall."]]},
	"l_mother": {"at": "margot.lost", "mood": "any", "say": [["margot", "Do you have somebody at home?"], ["margot", "Then call them. Now. I'll wait."]]},
	"l_try": {"at": "margot.lost", "mood": "any", "say": [["margot", "You'll be back. People who slam a door always come back."], ["margot", "It can take them a while."]]},
	# ---- a voice on the radio, somewhere on the way
	"t_six": {"at": "thea.call", "echo": "six", "say": [["thea", "Hello? Is this thing on? I'm stuck in traffic."], ["thea", "My sister's going to kill me. I said I'd be back by six."]]},
	"t_light": {"at": "thea.call", "echo": "light", "say": [["thea", "There's a house with a porch light. I keep thinking I see it."], ["thea", "Then the truck moves and it's just another truck."]]},
	"t_street": {"at": "thea.call", "echo": "street", "say": [["thea", "If you pass a very tidy street, wave for me?"], ["thea", "From the pavement. NOT from the lawn."]]},
	"t_cake": {"at": "thea.call", "echo": "cake", "say": [["thea", "It's my birthday, I think. Or it was."], ["thea", "She does a lemon one. With the one candle, for luck."]]},
	"t_wish": {"at": "thea.call", "echo": "wish", "need": ["t_six"], "say": [["thea", "I wished to get home. That's all I said."], ["thea", "Nobody told me to say when."]]},
	"t_name": {"at": "thea.call", "echo": "row", "need": ["t_six", "t_street"], "say": [["thea", "My sister's Margot. She'll say she isn't worried."], ["thea", "Don't tell her I cried at a toll booth."]]},
	"t_sofa": {"at": "thea.call", "mood": "home", "say": [["thea", "It's me! I'm on the sofa! An actual sofa!"], ["thea", "The others are still stuck in there. Go and get them?"]]},
	# ---- the same voice, in the middle of THE GRIDLOCK
	"j_horn": {"at": "thea.jam", "echo": "six", "say": [["thea", "Sorry about the horn! It isn't me. It's all of us."]]},
	"j_fourth": {"at": "thea.jam", "echo": "car", "say": [["thea", "I'm the blue one, fourth from the front."], ["thea", "I can't steer. Please don't hit fourth."]]},
	"j_exit": {"at": "thea.jam", "echo": "street", "say": [["thea", "There was an exit once."], ["thea", "I was changing the song."]]},
	"j_voice": {"at": "thea.jam", "echo": "light", "say": [["thea", "You're the first voice in here that isn't the traffic report."]]},
	"j_row": {"at": "thea.jam", "echo": "row", "need": ["t_six"], "say": [["thea", "We had a fight. I drove off to make a point."], ["thea", "I've been making it ever since."]]},
	"j_ready": {"at": "thea.jam", "echo": "row", "need": ["t_name"], "say": [["thea", "If there's a gap, even a second, I'm going."], ["thea", "Don't wave. Just hit the truck."]]},
	"j_others": {"at": "thea.jam", "mood": "home", "say": [["thea", "Fourth is empty now! Hit whatever you like!"]]},
	# ---- and when it stops
	"c_gap": {"at": "thea.clear", "echo": "car", "say": [["thea", "We moved! We MOVED!"], ["thea", "...No. No, that was you."]]},
	"c_nearly": {"at": "thea.clear", "echo": "six", "say": [["thea", "Nearly. That was so nearly it."], ["thea", "Same time tomorrow?"]]},
	"c_metres": {"at": "thea.clear", "echo": "street", "say": [["thea", "Eleven metres. I counted."], ["thea", "That's the best day I've had in here."]]},
	"c_home": {"at": "thea.clear", "first": true, "need": ["t_name", "m_unkind", "j_row"], "say": [["thea", "Hang on. The road's just... open."], ["thea", "There's a light on. There's a LIGHT on!"]]},
	"c_rest": {"at": "thea.clear", "mood": "home", "say": [["thea", "I can hear them from here. They're all going home."], ["thea", "Margot says well done. She says it's cold out. Zip up."]]},
	# ---- in the street, when there is a car in the driveway
	"h_sofa": {"at": "margot.talk", "mood": "home", "say": [["margot", "She's asleep on the sofa. Keep your voice down."], ["margot", "She said sorry before I could. I had mine in writing."]]},
	"h_drive": {"at": "margot.talk", "mood": "home", "say": [["margot", "The driveway is taken. Kindly walk around."], ["margot", "I'll say it again. The driveway is taken."]]},
	"h_kept": {"at": "thea.talk", "mood": "home", "say": [["thea", "She kept the light on. The whole time."], ["thea", "Do you know what that does to a bill?"]]},
	"h_eyesore": {"at": "thea.talk", "mood": "home", "say": [["thea", "She says the car is an eyesore."], ["thea", "She's washed it twice."]]},
}

## What Margot says between her attacks, as often as it fits. None of this has to be found.
const BARKS := {
	"margot": {
		"house": ["We are in a MEETING!", "Do you have an appointment?", "Mind the grass. Mind the GRASS!"],
		"again": ["You again.", "Back already? Wipe your feet.", "I kept your fine on file."],
		"grave": ["You died last time. I checked. Are you eating properly?", "They said you were dead. I said: that one? Never."],
		"door": ["That was load-bearing!", "Very well. Outside. Both of us.", "I will see to this one myself."],
		"last": ["Any other business? No? Then I have one item."],
		"bow": ["Motion... carried.", "The meeting is adjourned."],
		"air": ["Get down from there. This instant.", "This is a no-fly zone. I voted on it."],
		"pale": ["You look pale. Have you had lunch?", "Is that blood? On MY lawn?"],
		"down": ["Stay down. ...Are you all right?", "Somebody help them up. Properly, by the arms."],
		"many": ["You brought friends. Did nobody think to call ahead?"],
		"dance": ["That is... not unpleasant. Stop it.", "No dancing before the vote."], "taunt": ["That is a fine. Two fines.", "I raised one like you. I know every trick."],
		"laugh": ["What is funny? Tell everybody."], "wave": ["Yes, hello. We are fighting."], "bow_to": ["Finally, some manners."],
		"plain": ["You woke up in that, didn't you?"], "cone": ["Is that a traffic cone? Off the road, or out of a shop?"], "goose": ["That goose is not registered."], "bin": ["Bins go out on Thursday."], "nest": ["There is a bird living on you."],
		"dino": ["No pets. No dinosaurs. Page four."], "sign": ["Somebody has put a sign on your back. Hold still."], "duck": ["The pool is closed."], "clown": ["Your nose has come up. Put something cold on it."],
		"busy": ["She's eating. Come back tomorrow."],
	},
	"thea": {"busy": ["Later. There is pudding."]},
}
const WEAR := {"margot": [[Look.HAT, 9, "cone"], [Look.HAT, 15, "goose"], [Look.HAT, 20, "bin"], [Look.HAT, 19, "nest"], [Look.OUTFIT, 10, "dino"], [Look.BACK, 10, "sign"], [Look.BACK, 9, "duck"], [Look.FACE, 8, "clown"]]}

var street: Street
var lax := false               # for a test that has to find everything
func can(k: String) -> bool: return lax or k != "b_found" or not Story.page.get("after", {}).has(id)      # that is the day she comes home, and no other
func due() -> bool: return Story.on() and Story.home(id) and Game.bosses_down.has("hoa")
func heard(k: String) -> void:
	if k == END: Game.later(Story.secs(k) + 2.6, func(): Game.toast(Loc.t("There is a car in a driveway in Mellow Springs"), WHO.margot.c, "door", Loc.t("Somebody left the light on for it.") if Game.bosses_down.has("hoa") else Loc.t("THE HOMEOWNERS are still in the way.")))
func fell(b: Boss) -> void: if b.type == "gridlock": Game.later(1.6, func(): Story.cue("thea.clear"))
func tick() -> void:
	if due() and not is_instance_valid(street): street = Street.new(); World.I.get_parent().add_child(street)
	elif not due(): clear()
	if not Net.is_host: return
	var b := Game.boss
	if is_instance_valid(b):
		if b.type == "gridlock" and b.bt > 7.0 and Story.quiet > 4.0: Story.cue("thea.jam")
	elif (Story.in_biome(Geo.B.DESERT) or Game.tier() >= 2) and Story.calm(30.0): Story.cue("thea.call")
func clear() -> void:
	if is_instance_valid(street): street.queue_free()
	street = null
func offer(p: Player, d: float, near: Dictionary) -> Dictionary:
	if not is_instance_valid(street): return near
	for who in street.people:
		var q: float = street.people[who].global_position.distance_to(p.global_position)
		if q < minf(d, 3.4): d = q; near = {"talk": who, "text": Loc.f("Talk to {0}", [Loc.t(WHO[who].n)])}
	return near
func use(near: Dictionary) -> bool:
	if not is_instance_valid(street) or not street.people.has(near.get("talk", "")): return false
	Story.chat(near.talk); return true
