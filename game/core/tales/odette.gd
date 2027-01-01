extends Tale
## ODETTE wished to find the right person for the job, so she can never stop looking. The job is to keep the book, and all it takes is somebody who can say
## no. She never says so: she only asks questions, and every right answer in her interview begins with the same word. After you beat her she tries to rest.

const WHO := {"odette": {"n": "Odette", "guise": "odette", "title": "ODETTE, THE HEADHUNTER", "sub": "She has read everything about you", "c": Color("a58bff"), "pitch": 0.92, "hint": "She holds her interviews in The Shattered Badlands, with a scythe."}}
const END := "od_end"
const BOSS := {"odette": {"file": "odette", "guest": true, "tune": "headhunter", "acts": [["odette_bar", "odette_ask", "odette_file", "odette_seats", "odette_heads", "odette_hand"], ["odette_noose", "odette_behind", "odette_hush", "odette_exit", "odette_count", "odette_shift"]],
	"ink": [Barrage.MOON, 4, 11], "info": {"r": 1.6, "h": 2.4, "sp": 15.0}, "counter": {"air": "hook", "far": "odette_behind"}, "anger": ""}}
const PLACE := {"odette.door": "When the interview begins", "odette.bow": "When she is beaten", "odette.talk": "When she has a minute"}

const SCENES := {
	# ---- a letter on the road
	"od_r_open": {"at": "odette.talk", "first": true, "echo": "job", "say": [["odette", "Dear candidate. You have not applied. I am overlooking that."], ["odette", "There is an opening. Bring nothing. Least of all friends."]]},
	"od_r_margot": {"at": "odette.talk", "echo": "people", "say": [["odette", "Margot gave you a reference. She spoke for an hour."], ["odette", "Mostly about your shoes. I am intrigued."]]},
	"od_r_thursday": {"at": "odette.talk", "echo": "review", "need": ["od_r_open"], "say": [["odette", "I am told you always get up again. Very few people do."], ["odette", "Are you free on Thursday?"]]},
	"od_r_h": {"at": "odette.talk", "mood": "home", "say": [["odette", "This is not about a job. I wanted to write that sentence once."], ["odette", "It feels like stepping off a pavement."]]},
	# ---- the interview begins
	"od_tell": {"at": "odette.door", "echo": "job", "say": [["odette", "Four minutes early. I could grow fond of you."], ["odette", "Tell me about yourself. Begin with the fighting."]]},
	"od_neck": {"at": "odette.door", "echo": "people", "say": [["odette", "What a marvellous neck."], ["odette", "I mean the posture. One always means the posture."]]},
	"od_read": {"at": "odette.door", "echo": "review", "say": [["odette", "I have read everything you have ever done."], ["odette", "It was short. I could not put it down."]]},
	"od_desk": {"at": "odette.door", "echo": "job", "need": ["od_tell"], "say": [["odette", "There is a desk with a book on it, and somebody kind behind it."], ["odette", "Far too kind. You see the difficulty."]]},
	"od_friday": {"at": "odette.door", "echo": "review", "say": [["odette", "Forgive me. My own annual review is on Friday."], ["odette", "I conduct them all. I am not looking forward to me."]]},
	"od_wish": {"at": "odette.door", "echo": "wish", "need": ["od_desk"], "say": [["odette", "I wished to find the right person for the job."], ["odette", "That was a Monday. I have not had a Sunday since."]]},
	"od_word": {"at": "odette.door", "echo": "job", "need": ["od_desk"], "say": [["odette", "The role needs one word. It is the smallest one there is."], ["odette", "You would be amazed how many people cannot say it."]]},
	"od_h_hobby": {"at": "odette.door", "mood": "home", "say": [["odette", "I am on holiday. This is a hobby."], ["odette", "I am assessing nothing. ...Your footwork has improved."]]},
	"od_h_allowed": {"at": "odette.door", "mood": "home", "say": [["odette", "No interview today. I only wanted to see you."], ["odette", "Is that allowed? I have nobody left to ask."]]},
	# ---- she is beaten, and makes you an offer
	"od_o_lucia": {"at": "odette.bow", "echo": "coffee", "say": [["odette", "Excellent. There is a desk by the window. It is Lucia's."], ["odette", "She will not mind. I assume. Nobody has asked her."]]},
	"od_o_petra": {"at": "odette.bow", "echo": "people", "say": [["odette", "Would you wear a hard hat? I may be replacing Petra."], ["odette", "She measured my chair. I was in it."]]},
	"od_o_goldie": {"at": "odette.bow", "echo": "people", "say": [["odette", "Goldie would take you on the spot. I advise against it."], ["odette", "She still owes me for the last six."]]},
	"od_o_grade": {"at": "odette.bow", "echo": "review", "need": ["od_friday"], "say": [["odette", "Strong finish. Weak small talk. I am giving you an A."], ["odette", "I gave myself a C. I was being kind."]]},
	"od_o_card": {"at": "odette.bow", "echo": "wish", "say": [["odette", "Beaten. And you are still not available."], ["odette", "Take my card. Take nine. I had a great many printed."]]},
	"od_o_ada": {"at": "odette.bow", "echo": "job", "need": ["od_desk"], "say": [["odette", "I offered it to Ada again. She said no."], ["odette", "She says it so beautifully. It is maddening."]]},
	"od_o_monday": {"at": "odette.bow", "echo": "wish", "need": ["od_desk"], "say": [["odette", "May I ask you something? If I find them, who am I on Monday?"], ["odette", "...No. Do not answer. It is not on the form."]]},
	"od_end": {"at": "odette.bow", "first": true, "need": ["od_word", "od_o_monday"], "say": [["odette", "I have found the right person. It is not you. I am so sorry."], ["odette", "She brought my coffee for years. I kept offering you her desk."], ["odette", "So. I believe this is called... a day off."]]},
	"od_h_none": {"at": "odette.bow", "mood": "home", "say": [["odette", "I did not offer you anything. Did you notice?"], ["odette", "I have been practising on the postman."]]},
	"od_h_friends": {"at": "odette.bow", "mood": "home", "say": [["odette", "Same time next week? As friends."], ["odette", "I looked it up. There is no contract."]]},
	# ---- in a café chair, unable to rest
	"od_c_four": {"at": "odette.talk", "echo": "review", "say": [["odette", "I am relaxing. I have it scheduled until four."]]},
	"od_c_wrists": {"at": "odette.talk", "echo": "people", "say": [["odette", "The waiter has extraordinary wrists. I have said nothing."], ["odette", "I have said nothing for an hour. It is my personal best."]]},
	"od_c_lean": {"at": "odette.talk", "echo": "wish", "say": [["odette", "I am told one leans back. In the chair."], ["odette", "Is there somebody who catches you?"]]},
	"od_c_cup": {"at": "odette.talk", "echo": "coffee", "need": ["od_o_lucia"], "say": [["odette", "A young woman brought me this coffee. She was gone before I looked up."], ["odette", "Look at the cup. She spelt my name right. In very neat letters."]]},
	"od_h_seven": {"at": "odette.talk", "mood": "home", "say": [["odette", "I slept until seven. I feel like a burglar."]]},
	"od_h_sit": {"at": "odette.talk", "mood": "home", "say": [["odette", "Somebody asked what I do. I said: I sit here."], ["odette", "She said I was good at it. I very nearly hired her."]]},
}

## What Odette says between her attacks. "right", "wrong" and "shy" are for her interview, "talk" is what you must not interrupt.
const BARKS := {"odette": {
	"grave": ["You look very well, considering.", "I had already signed the wreath. Never mind."],
	"turn": ["Very good. That was the easy round.", "So far I was only taking notes."],
	"many": ["A group interview. How modern of you."],
	"plain": ["You came exactly as you are. Risky. I respect it."],
	"suit": ["You wore a suit. For me. I need a moment."], "tophat": ["A top hat, at an interview. Page one, top of the pile."], "tomb": ["You brought your own stone. How considerate."], "dino": ["The position is not in that field."], "sign": ["There is a note on your back. It is not one of mine."], "blade": ["Most people leave those at the front desk."],
	"talk": ["When I began, there was no scythe. There was only a stapler.", "The gifted ones wait for the end of the sentence.", "People call it a calling. I call it nine till nine."],
	"fell_hoa": ["Margot's reference had six pages. One was about cutlery."], "fell_hermit": ["You met Mira. Her buffet interviewed well. The cheese lacked ambition."], "fell_oldgrowth": ["Ash turned me down. Then he mended my chair. He had sat on it."], "fell_gridlock": ["You cleared the road. Three of my candidates were on it."], "fell_abszero": ["The thermostat? I was in a meeting. I have witnesses."], "fell_burnrate": ["Goldie paid me in shares again. I used them as coasters."],
	"busy": ["I have four minutes of break left. I am counting them.", "Do carry on. I am not assessing you. Seven out of ten."],
	"h_turn": ["This is where I used to take notes."],
	"h_busy": ["I have nothing planned until Tuesday. Do not tell anybody.", "Sit with me. There is no second chair. I had not thought it through."],
}}
const WEAR := {"odette": [[Look.OUTFIT, 2, "suit"], [Look.HAT, 5, "tophat"], [Look.HAT, 14, "tomb"], [Look.OUTFIT, 10, "dino"], [Look.BACK, 10, "sign"], [Look.BACK, 6, "blade"]]}

func heard(k: String) -> void:
	if k == END: Game.later(Story.secs(k) + 2.4, func(): Game.toast(Loc.t("Odette has taken the day off"), WHO.odette.c, "door", Loc.t("It is her first. She has no idea how it works.")))
func tick() -> void: var v = Story.here.get("odette"); if is_instance_valid(v) and v.duel == "" and not v.has_node("cafe"): v.still = true; _cafe(v)      # once she is beaten she tries to rest
func _cafe(v: Visitor) -> void:
	## A chair that turns with her, a round table with a cup on it, a parasol, and the scythe leaning there like an umbrella.
	var m := Mk.new(); var wood := Color("8a5f3c"); var iron := Color("2b2f42"); var skin := MuseumUi.mat_of(Color("ffd98a"))
	m.box(Vector3(0, 0.5, 0.05), Vector3(0.62, 0.07, 0.56), wood); m.box(Vector3(0, 0.98, 0.34), Vector3(0.6, 0.34, 0.05), wood)
	for x in [-0.27, 0.27]: m.box(Vector3(x, 0.25, -0.18), Vector3(0.05, 0.5, 0.05), iron); m.box(Vector3(x, 0.56, 0.33), Vector3(0.05, 1.12, 0.05), iron)
	var c := MeshInstance3D.new(); c.mesh = m.mesh(); c.material_override = skin; v.rig.add_child(c); v.rig.seated = true; m = Mk.new()
	m.at(Vector3(1.25, 0, -0.5)); m.cyl(Vector3(0, 0.78, 0), 0.55, 0.55, 0.05, Color("fffdf2"), 14); m.cyl(Vector3(0, 1.45, 0), 0.04, 0.04, 2.9, iron, 6); m.cyl(Vector3(0, 0.02, 0), 0.34, 0.28, 0.05, iron, 10); m.cyl(Vector3(0, 2.75, 0), 1.5, 0.08, 0.5, WHO.odette.c, 10)
	m.cyl(Vector3(-0.28, 0.86, 0.12), 0.07, 0.09, 0.11, Color.WHITE, 8); m.cyl(Vector3(-0.28, 0.92, 0.12), 0.07, 0.07, 0.01, Color("5a3a20"), 8)
	m.at(Vector3(1.72, 0.95, -0.36), Vector3(0.1, 0, 0.14)); m.cyl(Vector3.ZERO, 0.03, 0.03, 1.9, Color("3a2f3a"), 6); m.box(Vector3(0.1, 0.78, 0), Vector3(0.34, 0.1, 0.03), Color("dfe6f2"), 0.6); m.box(Vector3(0.3, 0.68, 0), Vector3(0.2, 0.09, 0.03), Color("dfe6f2"), 0.5)
	var n := MeshInstance3D.new(); n.name = "cafe"; n.mesh = m.mesh(); n.material_override = skin; v.add_child(n)
