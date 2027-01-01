extends Tale
## PETRA wished that everything would pass inspection. Now nothing can fail, so the reactor reports all green while it melts. It ate her. She came out
## glowing, and since then everybody has to keep ten metres away from her, for their own safety. She says it is in the regulations.

const WHO := {
	"petra": {"n": "Petra", "guise": "petra", "title": "PETRA, THE INSPECTOR", "sub": "Everybody keeps ten metres", "c": Color("9dff5a"), "pitch": 1.2, "big": 2.1, "hint": "She inspects the reactor in Sector 7. She lives there now, more or less."},
}
const END := "p_failed"
const BOSS := {"meltdown": {"file": "petra", "acts": [["petra_tape", "petra_ten", "petra_find", "petra_stamp", "petra_spot", "petra_roach"], ["petra_fence", "petra_drill", "petra_walk", "petra_except", "petra_siren", "petra_press"]],
	"ink": [Barrage.CROSS, 15, 1], "info": {"r": 1.6, "h": 2.0, "sp": 21.0}, "counter": {"air": "petra_height", "far": "petra_walk", "built": "petra_permit"}, "anger": ""}}
const PLACE := {"petra.door": "When she begins", "petra.bow": "When she is beaten", "petra.lost": "When she beats you", "petra.talk": "Looking around in another town", "petra.memo": "Over a loudspeaker, somewhere on the way"}

const SCENES := {
	# ---- she begins
	"p_two": {"at": "petra.door", "echo": "ten", "say": [["petra", "Nine metres eighty. Back up a little."], ["petra", "Thank you. Now I can attack you safely."]]},
	"p_four": {"at": "petra.door", "echo": "list", "say": [["petra", "Finding one: the door. Finding two: the floor."], ["petra", "Finding three: that smell. Finding four: you."]]},
	"p_green": {"at": "petra.door", "echo": "green", "say": [["petra", "The reactor says it is fine. The reactor is melting."], ["petra", "Both statements have passed."]]},
	"p_ate": {"at": "petra.door", "echo": "green", "say": [["petra", "Yes, it ate me. I gave it two stars."], ["petra", "Cramped."]]},
	"p_gerald": {"at": "petra.door", "echo": "roach", "say": [["petra", "Don't step on Gerald. Gerald has clearance."], ["petra", "You do not."]]},
	"p_wish": {"at": "petra.door", "echo": "wish", "say": [["petra", "One wish. I said: let everything pass inspection."], ["petra", "Now it does. The alarm in there has rung for years. It passed, too."], ["petra", "I have never been so angry."]]},
	"p_soup": {"at": "petra.door", "echo": "ten", "need": ["p_two"], "say": [["petra", "Somebody once came to nine metres. They had brought soup."], ["petra", "I wrote them up. ...It smelled like good soup."]]},
	"p_hand": {"at": "petra.door", "first": true, "echo": "ten", "need": ["p_two"], "say": [["petra", "A handshake takes three seconds. I looked it up."], ["petra", "From ten metres you would need a crane."]]},
	"p_quiet": {"at": "petra.door", "mood": "home", "say": [["petra", "The alarm is off. I can hear my own pencil now."], ["petra", "It squeaks. Finding one."]]},
	"p_eight": {"at": "petra.door", "mood": "home", "say": [["petra", "The new rule is eight metres."], ["petra", "I know. I'm being reckless."]]},
	# ---- she has lost
	"p_pages": {"at": "petra.bow", "echo": "list", "say": [["petra", "Your report is ready. Four pages."], ["petra", "There is a nice bit on page three. It was an oversight."]]},
	"p_checked": {"at": "petra.bow", "echo": "roach", "say": [["petra", "Gerald is unhurt. He is a cockroach. He is always unhurt."], ["petra", "I checked him four times."]]},
	"p_near": {"at": "petra.bow", "echo": "ten", "say": [["petra", "You came as close as two metres. Nobody does that."], ["petra", "Wash your hands. ...Or don't. No, do."]]},
	"p_framed": {"at": "petra.bow", "echo": "margot", "say": [["petra", "I once gave Margot's street one violation. One."], ["petra", "She framed it. It hangs in her hall."]]},
	"p_form": {"at": "petra.bow", "echo": "wish", "need": ["p_wish"], "say": [["petra", "The girl with the papers never asked what I meant."], ["petra", "I would have had a form for that."]]},
	"p_stamp": {"at": "petra.bow", "echo": "wish", "need": ["p_wish"], "say": [["petra", "There are two stamps in my bag. One has never been used."], ["petra", "Some nights I take it out and look at it."]]},
	"p_glove": {"at": "petra.bow", "echo": "ten", "need": ["p_hand"], "say": [["petra", "I nearly shook your hand just now. Nearly."], ["petra", "Fourteen centimetres. That doesn't go in any report."]]},
	"p_failed": {"at": "petra.bow", "first": true, "need": ["p_wish", "p_hand"], "say": [["petra", "Reactor four. Finding one, and only one."], ["petra", "...Failed."], ["petra", "Listen. The alarm. ...It's gone. I have no form for this."]]},
	"p_shake": {"at": "petra.bow", "mood": "home", "say": [["petra", "That was a handshake. I timed it. Four seconds."], ["petra", "One second over. I'll allow it."]]},
	"p_real": {"at": "petra.bow", "mood": "home", "say": [["petra", "You pass. And today that is worth something."], ["petra", "I failed six doors this morning. It was wonderful."]]},
	# ---- you have lost to her
	"p_moving": {"at": "petra.lost", "mood": "any", "say": [["petra", "Finding nine: you have stopped moving."], ["petra", "That is a trip hazard. Please get up."]]},
	"p_cause": {"at": "petra.lost", "mood": "any", "say": [["petra", "Cause of accident: me. Signed, me."], ["petra", "I hate this form."]]},
	"p_cone": {"at": "petra.lost", "mood": "any", "say": [["petra", "I've put a cone next to you."], ["petra", "It's the good cone."]]},
	# ---- she looks around somewhere else
	"p_close": {"at": "petra.talk", "echo": "ten", "say": [["petra", "That's close enough. That is a lot closer than enough."], ["petra", "...You may stay for one minute."]]},
	"p_party": {"at": "petra.talk", "echo": "list", "say": [["petra", "I inspected Mira's party. Forty-one violations."], ["petra", "She tried to hug me. I had to climb a lifeboat."]]},
	"p_typo": {"at": "petra.talk", "echo": "list", "say": [["petra", "Vera sent me ninety pages for my birthday."], ["petra", "I found a typo on page forty. She was so happy."]]},
	"p_plant": {"at": "petra.talk", "echo": "roach", "say": [["petra", "Ash gave me a plant. It has grown a second head."], ["petra", "I've issued clearance for both."]]},
	"p_touch": {"at": "petra.talk", "mood": "home", "say": [["petra", "I touched a door handle today. With my hand."], ["petra", "Room temperature. Three stars."]]},
	# ---- a loudspeaker on the way
	"p_heard": {"at": "petra.memo", "echo": "list", "say": [["petra", "Attention. This is Sector 7. I've heard about your last fight."], ["petra", "No helmet. No gloves. No plan. See you soon."]]},
	"p_parcel": {"at": "petra.memo", "echo": "ten", "say": [["petra", "Attention. If a courier brings a parcel early, refuse it."], ["petra", "He left mine at exactly ten metres. ...That was considerate."]]},
	"p_warm": {"at": "petra.memo", "echo": "green", "say": [["petra", "Attention. Bianca's lodge is at sixteen degrees. To the decimal."], ["petra", "I only measured. I did NOT touch the thermostat."]]},
	"p_shares": {"at": "petra.memo", "echo": "margot", "say": [["petra", "Attention. Goldie paid her fine in shares."], ["petra", "I own nine per cent of something that bites."]]},
	"p_nothing": {"at": "petra.memo", "mood": "home", "say": [["petra", "Attention. Sector 7. Nothing to report."], ["petra", "I've always wanted to say that."]]},
}

## What she says between two findings. "noted_..." goes into your report.
const BARKS := {
	"petra": {
		"again": ["You again. Your file is still open.", "Back already? I had just laminated you."],
		"grave": ["You were written off. Now I have to correct that.", "My form says \"deceased\". In three copies!"],
		"door": ["Inspection! Hands where I can measure them.", "Nobody leaves until I've found something."],
		"turn": ["This is now an UNANNOUNCED inspection.", "I'm glowing more. Ignore it. That's an order."],
		"last": ["Overall impression. Hold still for it."],
		"bow": ["Passed. Against my own advice.", "I'll file that under weather."],
		"air": ["Working at height. No harness. Finding seven.", "Come down! Who signed for that?"],
		"pale": ["You're going pale. People usually go green.", "First aid box: empty. I've reported that since spring."],
		"down": ["Lying down is not an approved position.", "Stay there. I'll get the cone."],
		"many": ["A group. Who is in charge? Trick question. I am."],
		"dance": ["This floor is rated for standing.", "Is that exercise? Log it."], "taunt": ["Noted. Word for word.", "Tongue out in a hazard area. Finding twelve."],
		"laugh": ["Laughing isn't approved in here."], "wave": ["From that distance, yes. Hello."], "bow_to": ["Good posture. One star."],
		"plain": ["Standard clothing. At last, somebody sensible."], "cone": ["That is MY cone. It has a number."], "mask": ["A mask! Somebody reads my notices!"], "space": ["Sealed seams. Double visor. I'm not crying."],
		"horns": ["Horns are not protective equipment."], "jet": ["Open flame. On your back. ON YOUR BACK."], "sign": ["The sign on your back is in the wrong font."],
		"busy": ["I'm counting tiles. Come back at four hundred.", "Ten metres. We've talked about this."],
		"h_busy": ["Eight metres. ...Seven. Don't tell anybody.", "I'm counting what I've failed today. It's a lovely long list."], "h_wave": ["Hello! You may come closer than that. Slowly."],
		"h_down": ["Get up. I can pull you. With my HAND."], "h_except": ["Come here. No form this time. Just come here."], "h_noted_near": ["Two metres. I'm not running away. Please note that."],
		"roach": ["Sorry! Sorry! That's Gerald's family!", "They're harmless! They're only early!"], "drill": ["Follow the arrows. Do not enjoy it.", "Walk, don't run. ...All right, run."],
		"except": ["Come here. No. Yes. This is an exception.", "Closer. It's regulations. I just wrote them."], "permit": ["No permit for that. Or that. Or THAT."],
		"noted_near": ["Two metres. I can see your eyelashes. That is not a finding."], "noted_hit": ["Reflexes: pending.", "You may step OUT of it. That's allowed."], "noted_still": ["Loitering in a hazard area. Noted."],
		"noted_far": ["You keep your distance. I like that. I hate that."], "noted_many": ["I've run out of lines for your bruises."], "noted_clean": ["Not a scratch? Suspicious. I'm testing my pencil."],
		"fell_hoa": ["You knocked down Margot's house? It had a PERMIT!"], "fell_oldgrowth": ["Ash apologised to my fence. Then he chopped it."], "fell_hermit": ["Mira's ship: one life jacket, nine cocktail bars."],
		"fell_innerpeace": ["Noor's temple is the only place I ever liked. Quiet."], "fell_abszero": ["You were at the lodge. Who touched the thermostat?"], "fell_headhunter": ["Odette offered me a job. I said I have this one."],
	},
}
const WEAR := {"petra": [[Look.HAT, 9, "cone"], [Look.OUTFIT, 8, "space"], [Look.FACE, 5, "mask"], [Look.BACK, 5, "jet"], [Look.HAT, 11, "horns"], [Look.BACK, 10, "sign"]]}

var shown := false
func step(_dt: float) -> void:      # since she has failed something she looks a little less cross, and there is a smaller number on her sign
	var k := Story.home(id); if k == shown: return
	shown = k; Story.WHO["petra"] = WHO.petra.merged({"guise": "petra:home"}, true) if k else WHO.petra; if Game.ui and Game.ui.talk.faces.has("petra"): Game.ui.talk.portrait("petra")
func tick() -> void:
	if Net.is_host and not Game.bosses_down.is_empty() and not Game.bosses_down.has("meltdown") and Story.calm(50.0): Story.cue("petra.memo")
func waits(f: String) -> bool: return f == "bianca" and not Story.got.has("p_warm")
func can(k: String) -> bool: return k != "p_warm" or not Story.home("bianca")      # by then it is warmer in there
func fell(b: Boss) -> void:
	## Somebody has to look at the next place. The nearest town where there is still something to find.
	if b.type != "meltdown": return
	var from := Vector2(b.arena.x, b.arena.z); var l := Geo.TOWNS.filter(func(t): return t.b != Geo.arena("meltdown").b and not Game.bosses_down.has(Geo.arena_in(t.b).boss)); if l.is_empty(): l = Geo.TOWNS.slice(0, 1)
	l.sort_custom(func(x, y): return from.distance_to(x.p) < from.distance_to(y.p)); var t: Dictionary = l[0]; var p := Vector3(t.p.x, World.I.height(t.p.x, t.p.y), t.p.y)
	Game.later(14.0, func(): Story.visit("petra", Story.by(p, t.r + 3.0, t.r + 14.0)); Story.tell_all(id, "seen", [t.n]))
func tell(op: String, a: Array) -> void: if op == "seen" and a.size() == 1 and a[0] is String: Game.toast(Loc.f("{0} is being inspected", [Loc.t(a[0])]), WHO.petra.c, "", Loc.t("Petra is walking around the place with a tape measure."))
func heard(k: String) -> void: if k == END: Game.later(Story.secs(k) + 3.0, func(): Game.toast(Loc.t("Reactor 4 has failed its inspection"), WHO.petra.c, "", Loc.t("Nobody has ever been so glad about it.")))
