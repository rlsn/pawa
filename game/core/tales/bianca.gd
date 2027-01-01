extends Tale
## BIANCA did not touch the thermostat. It was the last evening before they were all let go, everybody was laughing, and she wished that it would stay exactly
## like that. It did. They are all still in there, under the ice, and she skates because walking would make a noise right above their heads.

const WHO := {"bianca": {"n": "Bianca", "guise": "bianca", "title": "BIANCA, SIXTEEN DEGREES", "sub": "It was not her", "c": Color("9fd8ff"), "pitch": 0.98, "hint": "She keeps the lodge on Mount Overtime at sixteen degrees. She denies it."}}
const END := "bia_degree"
const BOSS := {"abszero": {"file": "bianca", "acts": [["bia_thin", "bia_twirl", "bia_eight", "bia_door", "bia_argue", "bia_mug"], ["bia_dial", "bia_conga", "bia_jury", "bia_blanket", "bia_axel", "bia_statues"]], "ink": [Barrage.STAR, 10, 5],
	"info": {"r": 1.6, "h": 2.4, "sp": 16.0}, "counter": {"air": "bia_draught", "far": "bia_eight"}, "anger": ""}}
const PLACE := {"bianca.door": "When you leave the door open", "bianca.bow": "When she is beaten", "bianca.lost": "When she beats you", "bianca.memo": "On the loudspeaker, somewhere on the way", "bianca.talk": "Somewhere warmer"}

const SCENES := {
	# ---- you have come in
	"bia_close": {"at": "bianca.door", "echo": "under", "say": [["bianca", "Close the door. You're letting it out."], ["bianca", "...Not the cold. Never mind what."]]},
	"bia_noted": {"at": "bianca.door", "echo": "dial", "say": [["bianca", "Before you ask: I never touched the thermostat."], ["bianca", "You weren't going to ask. I see. Noted."]]},
	"bia_keeps": {"at": "bianca.door", "echo": "dial", "say": [["bianca", "Sixteen is a perfectly good temperature."], ["bianca", "Things stay fresh. Things stay."]]},
	"bia_shoes": {"at": "bianca.door", "echo": "skate", "say": [["bianca", "You came to an ice rink in shoes."], ["bianca", "I'll go slowly. That was a lie."]]},
	"bia_derek": {"at": "bianca.door", "echo": "under", "say": [["bianca", "Listen. Under the ice. That's Derek, laughing."], ["bianca", "He's been about to finish that joke for years."]]},
	"bia_cake": {"at": "bianca.door", "echo": "evening", "need": ["bia_derek"], "say": [["bianca", "It was a Thursday. There was cake, and no plates."], ["bianca", "Everybody was laughing. I only asked for it to stay."]]},
	"bia_list": {"at": "bianca.door", "echo": "evening", "need": ["bia_cake"], "say": [["bianca", "On the Friday they were all going to be let go."], ["bianca", "I had the list in my pocket. All evening."]]},
	"bia_puddle": {"at": "bianca.door", "mood": "home", "say": [["bianca", "Mind the puddles. They are temporary."], ["bianca", "I've been told most things are. We'll see."]]},
	"bia_nineteen": {"at": "bianca.door", "mood": "home", "say": [["bianca", "It is nineteen in here and I'm down to one blanket."], ["bianca", "I have never been so underdressed for a fight."]]},
	# ---- she has lost
	"bia_vulgar": {"at": "bianca.bow", "echo": "skate", "say": [["bianca", "Nine point one. The landing was vulgar."], ["bianca", "I'd like to see it again. For the file."]]},
	"bia_drip": {"at": "bianca.bow", "echo": "dial", "say": [["bianca", "That is not a tear. That is condensation."], ["bianca", "It's a very emotional building."]]},
	"bia_noor": {"at": "bianca.bow", "echo": "quiet", "say": [["bianca", "Noor came by. We said nothing for four hours."], ["bianca", "She stayed for two mugs. We were practically a riot."]]},
	"bia_dust": {"at": "bianca.bow", "echo": "under", "need": ["bia_derek"], "say": [["bianca", "I dust them on Mondays. Derek first."], ["bianca", "He has icing on his chin. I leave it."]]},
	"bia_sugar": {"at": "bianca.bow", "echo": "evening", "need": ["bia_cake"], "say": [["bianca", "Twelve colleagues. I know how each of them takes tea."], ["bianca", "The mugs are still warm. I check."]]},
	"bia_friday": {"at": "bianca.bow", "echo": "dial", "need": ["bia_list"], "say": [["bianca", "Fine. It was me. The thermostat. All of it."], ["bianca", "If it gets warm in here, it gets to be Friday."]]},
	"bia_degree": {"at": "bianca.bow", "first": true, "need": ["bia_friday"], "say": [["bianca", "I'm not touching it. I'm only reading it."], ["bianca", "...Seventeen."], ["bianca", "Derek blinked. ...Somebody find him a plate."]]},
	"bia_punch": {"at": "bianca.bow", "mood": "home", "say": [["bianca", "He finished the joke. It wasn't even funny."], ["bianca", "I laughed until I had to sit down."]]},
	"bia_ten": {"at": "bianca.bow", "mood": "home", "say": [["bianca", "The jury gives you a ten. They're soft. They've thawed."], ["bianca", "...I'd have said nine. I kept that to myself."]]},
	# ---- you have lost to her
	"bia_loan": {"at": "bianca.lost", "mood": "any", "say": [["bianca", "Up. The floor is cold. I would know."], ["bianca", "...Here. It's a blanket. It's a loan."]]},
	"bia_clap": {"at": "bianca.lost", "mood": "any", "say": [["bianca", "I win. Nobody clapped."], ["bianca", "They would have. They were a very good crowd."]]},
	"bia_stay": {"at": "bianca.lost", "mood": "any", "say": [["bianca", "You could stay like that. It's peaceful."], ["bianca", "No? No. You people always have somewhere to be."]]},
	# ---- on the loudspeaker, before you have met her
	"bia_floors": {"at": "bianca.memo", "echo": "dial", "say": [["bianca", "To all floors. Somebody has touched the thermostat."], ["bianca", "I'm not asking who. I'm just saying it wasn't me."]]},
	"bia_cardigan": {"at": "bianca.memo", "echo": "dial", "say": [["bianca", "To whoever complained: it is not cold. It is sixteen."], ["bianca", "There is a blanket for emergencies. I am wearing it."]]},
	"bia_mugs": {"at": "bianca.memo", "echo": "evening", "say": [["bianca", "Lost property has twelve mugs, all of them still warm."], ["bianca", "Nobody is to wash them. That is all."]]},
	"bia_pivot": {"at": "bianca.memo", "echo": "dial", "need": ["bia_floors"], "say": [["bianca", "The investigation is closed. It was Goldie."], ["bianca", "She says it was a pivot. I rest my case."]]},
	"bia_seventeen": {"at": "bianca.memo", "mood": "home", "say": [["bianca", "To all floors. It is nineteen degrees. That was me."], ["bianca", "Complaints to my desk, please. I have missed them."]]},
	# ---- somewhere warmer
	"bia_sun": {"at": "bianca.talk", "echo": "dial", "say": [["bianca", "I'm not here for the sun. I'm inspecting it."], ["bianca", "Twenty-four degrees. Disgusting. Five more minutes."]]},
	"bia_guard": {"at": "bianca.talk", "echo": "under", "say": [["bianca", "Nobody is minding the door. I should go back."], ["bianca", "...What does one do out here? Is there a schedule?"]]},
	"bia_finding": {"at": "bianca.talk", "echo": "dial", "say": [["bianca", "Petra inspected the lodge. Finding one: sixteen degrees."], ["bianca", "Finding two: me."]]},
	"bia_early": {"at": "bianca.talk", "echo": "evening", "need": ["bia_cake"], "say": [["bianca", "Nico brought the cake that night. He was an hour early."], ["bianca", "He's the only one who left. He missed the good part."]]},
	"bia_noise": {"at": "bianca.talk", "echo": "skate", "need": ["bia_derek"], "say": [["bianca", "I skate because walking makes noise."], ["bianca", "They're right under the floor."]]},
	"bia_letters": {"at": "bianca.talk", "mood": "home", "say": [["bianca", "They've all got new jobs. I wrote the letters."], ["bianca", "I wrote \"excellent\" in all of them. In Derek's, also \"loud\"."]]},
	"bia_second": {"at": "bianca.talk", "mood": "home", "say": [["bianca", "I made a tea and it went cold. In ten minutes!"], ["bianca", "I had to drink it while it was hot. Like an animal."]]},
}

const BARKS := {"bianca": {
	"again": ["You. The one who leaves doors open.", "Back again. The door, please."], "grave": ["You died on my floor. I had to skate round you.", "You lay very still, last time. Best guest all week."],
	"door": ["Do keep up.", "It's sixteen degrees. Don't make a face."], "h_door": ["Do keep up.", "It's nineteen degrees. Don't get used to it."],
	"turn": ["Right. I'm putting the mug down. ...No, I'm not.", "I'm not cross. This is what cross would look like."],
	"last": ["No. Stay. Everybody stay just like that."], "h_last": ["Once more, everybody. And then you may go."], "bow": ["Four point two. Generous of me.", "Close the door on your way."], "h_bow": ["Leave the door. ...It's fine. Leave it."],
	"air": ["Warm air rises. So that's what you are.", "Feet on the ice, please."], "pale": ["You've gone blue. It suits you.", "You're shivering. It isn't cold. It's sixteen."], "h_pale": ["You're shivering. It's nineteen. That's all you."],
	"down": ["Get up. That's not a bench.", "Somebody pick that up."], "many": ["A group. Is there a booking?"],
	"dance": ["No music. ...Fine. Quietly.", "Six point five for that. The arms."], "taunt": ["Three point one. Weak finish."], "laugh": ["Don't. ...Do that again."],
	"wave": ["I'm holding a mug."], "bow_to": ["One bow. Good back. Eight point four."],
	"plain": ["No coat, no scarf. Is that confidence, or laundry day?"], "party": ["Where did you get that hat? ...Take it off. Please."], "h_party": ["Nice hat. Derek will want it back."], "crown": ["There is one crown in this building."], "puffer": ["A coat. At last, an adult."], "beanie": ["Sensible hat. Eight point eight."],
	"suit": ["Are you from upstairs? What day do they think it is?"], "h_suit": ["Are you from upstairs? It's Friday now. Go and tell them."], "cape": ["A cape. Mine is a blanket. That is different."], "shades": ["Sunglasses. Did Goldie send you?"],
	"fell_oldgrowth": ["Ash offered me firewood. For HEATING. We no longer speak."], "fell_innerpeace": ["You were loud at Noor. I could tell by how she didn't say it."], "fell_meltdown": ["Petra tried to fail my lodge. Her stamp won't do it. Awkward."], "fell_hoa": ["Margot sent me a cardigan. Unsigned. With a fine in the pocket."],
	"fell_burnrate": ["You met Goldie. Did she confess? About the thermostat?"], "h_fell_burnrate": ["You met Goldie. I owe her an apology. She'll want it in shares."], "fell_bluescreen": ["Roxy hit the thermostat with a hammer. It is still sixteen."], "h_fell_bluescreen": ["Roxy offered to fix the thermostat. It isn't broken. I looked at it nicely."],
	"s_thin": ["Don't follow me. It won't hold you."], "s_twirl": ["Arms in. Watch.", "Try not to get dizzy. I don't."], "s_eight": ["An eight. I'd give it a nine."], "s_door": ["Who left that open? Go and CLOSE it!", "The DOOR! It does not close itself!"],
	"s_argue": ["Go on. Argue. See what's over your head.", "Every word you say hangs there."], "s_mug": ["Careful. It's hot.", "It never goes cold. Catch."],
	"s_dial": ["That wasn't me.", "Who touched that? I was over here.", "It does that by itself."], "h_s_dial": ["That was me. I could get used to saying that."], "s_conga": ["Mind Accounting! Don't you DARE hit them!", "They're mid party. Hands to yourself."], "h_s_conga": ["It's a reunion. They asked for the same song. MIND them!"], "s_jury": ["The jury is watching. Do as you're told.", "Compulsory figures. Pay attention."],
	"s_blanket": ["There's room under the blanket. For insurance reasons."], "s_axel": ["Single. Double. Triple. Count."], "s_statues": ["They only move when nobody looks.", "Don't turn your back. They'll want you to stay."], "h_s_statues": ["They've thawed. It has made them clingy."], "s_draught": ["Cold air sinks. So do you."], "s_still": ["Stay. Just like that. All of you."], "h_s_still": ["Only for a moment this time. I promised."],
	"shut": ["Thank you. Somebody raised you properly.", "...Oh. You closed it. Nobody ever does."], "hit_them": ["HANDS OFF ACCOUNTING!", "That's Derek! DEREK!"], "last_word": ["And another thing? Really?"],
	"busy": ["I'm on a break. Allegedly.", "Still not me. The thermostat.", "Five more minutes."], "h_busy": ["It was me. The thermostat. You may stop asking.", "I'm on a break. Officially.", "Five more minutes."],
}}
const WEAR := {"bianca": [[Look.HAT, 12, "party"], [Look.HAT, 6, "crown"], [Look.OUTFIT, 1, "puffer"], [Look.OUTFIT, 2, "suit"], [Look.HAT, 3, "beanie"], [Look.BACK, 2, "cape"], [Look.FACE, 2, "shades"]]}

# ------------------------------------------------------------------ where she turns up
const FAR := 130.0             # from her rink, before she turns up somewhere warmer
const GONE := 260.0            # and from you, before she moves on
static func mug() -> Mk:
	## It never stops steaming.
	var m := Mk.new(); m.cyl(Vector3(0, -0.01, 0), 0.125, 0.148, 0.28, Color("f3ead8"), 10); m.cyl(Vector3(0, 0.14, 0), 0.155, 0.155, 0.025, Color("fffaf0"), 10); m.cyl(Vector3(0, 0.153, 0), 0.128, 0.128, 0.006, Color("7a4526"), 10)
	m.cyl(Vector3(0, -0.02, 0), 0.146, 0.156, 0.15, Color("e0485a"), 10); for i in 10: var a := (i + 0.5) * TAU / 10.0; m.at(Vector3(cos(a) * 0.148, -0.02 + (0.025 if i % 2 else -0.025), sin(a) * 0.148), Vector3(0, PI * 0.5 - a, 0)); m.box(Vector3.ZERO, Vector3(0.045, 0.035, 0.014), Color("fffaf0"))      # somebody has knitted it a jumper
	m.at(Vector3(0.18, 0.0, 0), Vector3(PI * 0.5, 0, 0)); m.torus(Vector3.ZERO, 0.075, 0.024, Color("f3ead8"), 10, 5); m.at(); return m

func fell(b: Boss) -> void: if b.type == "abszero": Story.put("bia_n", 0)
func heard(k: String) -> void:
	if k == END: Game.later(Story.secs(k) + 1.6, func(): Game.toast(Loc.t("Seventeen degrees"), WHO.bianca.c, "sixteen", Loc.t("Nobody touched the thermostat. Except once.")))
var since := 99.0              # seconds they have been out of sight
func tick() -> void:
	_steam(); if not Net.is_host or not Story.on() or is_instance_valid(Game.boss): return
	if not Game.bosses_down.has("abszero"):
		if Game.tier() >= 1 and Story.calm(50.0): Story.cue("bianca.memo")
		return
	since += 0.5; var p := Game.player.global_position; var n: int = Story.x("bia_n"); var there = Story.page.near.get("bianca")
	if there is Array:
		if Vector3(there[0], there[1], there[2]).distance_to(p) > GONE and n < 3: Story.leave("bianca"); since = 0.0
	elif n < 3 and Geo.where(p) == 0 and not Story.in_biome(Geo.B.SNOW) and p.distance_to(World.I.stand(Geo.arena("abszero"))) > FAR and since > 60.0 and _idle(): Story.put("bia_n", n + 1); Story.visit("bianca", Story.by(p + Vector3(Game.player.velocity.x, 0, Game.player.velocity.z).limit_length(1.0) * 26.0, 5.0, 14.0))
func _steam() -> void:
	## She has brought the mug.
	var v = Story.here.get("bianca"); if not is_instance_valid(v) or v.rig == null: return
	if not v.has_meta("mug"):
		var n := MeshInstance3D.new(); n.mesh = mug().mesh(); n.material_override = v.rig.mat; n.position = Vector3(0, -0.4, -0.1); v.rig.parts.forel.add_child(n); v.set_meta("mug", n)
	if v.position.distance_to(Game.player.global_position) < 60.0: Fx.smoke(v.get_meta("mug").global_position + Vector3.UP * 0.2, Color(1, 1, 1), 1, 0.4)
func _idle() -> bool: var p := Game.player; return not p.down and p.fire_t > 5.0 and p.hurt_t > 5.0      # she does not walk into the middle of something. Others may well be talking
func talk(who: String) -> void:
	## One thing to tell for every place she turns up in.
	var k := int(Story.x("bia_n")); if Story.page.get("bia_told", -1) != k: Story.page["bia_told"] = k; Story.page.erase("chat_bianca")
	Story.chat(who)
