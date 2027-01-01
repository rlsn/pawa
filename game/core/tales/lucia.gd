extends Tale
## LUCIA, THE INTERN. She wrote the wishes down, all of them, all day, in very neat handwriting. Then it was five o'clock. She turns up where a boss has
## fallen, a little higher up and a little colder each time, and you are the only one whose name she asks for. What she is not saying is why yours is half a line.

const AT := [2, 4, 6, 9]       # world bosses beaten in this run, and she is there again
## Who she is by then. The last one is only Lucia, after it is all said.
const SELF := [
	{"guise": "lucia:1", "title": "LUCIA, THE INTERN", "sub": "Carries everybody's coffee", "c": Color("ffd98a")},
	{"guise": "lucia:2", "title": "LUCIA, THE TEAM LEAD", "sub": "One team, one printer", "c": Color("7fe0b8")},
	{"guise": "lucia:3", "title": "LUCIA, THE DIRECTOR", "sub": "Please book a slot", "c": Color("ff8a94")},
	{"guise": "lucia:4", "title": "LUCIA, THE VICE PRESIDENT", "sub": "Kind regards", "c": Color("cfd8ee")},
	{"guise": "lucia:5", "title": "LUCIA", "sub": "Off the clock", "c": Color("ffb3c8")},
]
const WHO := {"lucia": {"n": "Lucia", "guise": "lucia:1", "title": "LUCIA, THE INTERN", "sub": "Carries everybody's coffee", "c": Color("ffd98a"), "pitch": 1.14, "hint": "She turns up where a boss has fallen. She will not start without asking."}}
const END := "lu_five_past"
const PLACE := {
	"lucia.note": "On a yellow note, stuck to a signpost", "lucia.dare": "When you take her up on it", "lucia.bow": "Before she runs", "lucia.dare2": "The team lead", "lucia.bow2": "The team lead runs", "lucia.dare3": "The director", "lucia.bow3": "The director leaves",
	"lucia.dare4": "The vice president", "lucia.bow4": "The vice president, at five o'clock", "lucia.lost": "When she beats you, by accident", "lucia.talk": "After work",
}
const BOSS := {"lucia": {"file": "lucia", "guest": true, "tune": "terms", "r": 44.0, "ink": [Barrage.PAGE, 2, 1], "info": {"r": 1.6, "h": 2.4, "sp": 15.0}, "counter": {"air": "lucia_down", "far": "lucia_staple"}, "anger": "",
	"acts": [["lucia_coffee", "lucia_notes", "lucia_sorry", "lucia_meeting", "lucia_chart", "lucia_personal"], ["lucia_papers", "lucia_filing", "lucia_staple", "lucia_delegate", "lucia_deadline", "lucia_two"]]}}

const SCENES := {
	# ---- notes she leaves along the road, before you have met her and after
	"lu_n_reason": {"at": "lucia.note", "echo": "line", "say": [["lucia", "\"Applicant stopped in the middle of a sentence. Reason:\""], ["lucia", "\"...I'll fill that in later.\""]]},
	"lu_n_badge": {"at": "lucia.note", "echo": "name", "say": [["lucia", "\"Note to self: buy a name badge. Nobody knows who I am.\""], ["lucia", "\"Yours is on page one, by the way. I checked twice.\""]]},
	"lu_n_coffee": {"at": "lucia.note", "echo": "needed", "say": [["lucia", "\"Twelve coffees. One tea, for the lady upstairs.\""], ["lucia", "\"She says thank you every time. She is the only one.\""]]},
	"lu_n_sit": {"at": "lucia.note", "mood": "home", "say": [["lucia", "\"This isn't filed anywhere. I just stuck it to a tree for you.\""], ["lucia", "\"Eat something. Sit down for five minutes. Yours, L.\""]]},
	# ---- the intern
	"lu_badtime": {"at": "lucia.dare", "first": true, "echo": "form", "say": [["lucia", "Sorry! Is this a bad time? I can come back!"], ["lucia", "No? Okay. I have to stop you. It says so here. Sorry!"]]},
	"lu_hold": {"at": "lucia.dare", "echo": "needed", "say": [["lucia", "Could you hold this? And this? And the coffee?"], ["lucia", "...No, wait. You're the one I'm supposed to fight."]]},
	"lu_list": {"at": "lucia.dare", "echo": "form", "need": ["lu_badtime"], "say": [["lucia", "This time I'm prepared! I made a checklist."], ["lucia", "Number one, say hello. Hello! Number two is less nice."]]},
	"lu_plant": {"at": "lucia.dare", "echo": "needed", "need": ["lu_badtime"], "say": [["lucia", "They told me to be firm. I practised on a plant."], ["lucia", "The plant is fine. I apologised, and it got a bigger pot."]]},
	"lu_noon": {"at": "lucia.dare", "echo": "hour", "say": [["lucia", "I was about to leave! I've been about to leave since noon!"], ["lucia", "Just this one thing. It's you. You're the one thing."]]},
	"lu_h_us": {"at": "lucia.dare", "mood": "home", "say": [["lucia", "No papers today. No orders. I just missed this."], ["lucia", "I brought plasters. And a towel. Ready?"]]},
	"lu_h_finish": {"at": "lucia.dare", "mood": "home", "say": [["lucia", "Show me how you finish things."], ["lucia", "I'm told I need the practice."]]},
	"lu_file": {"at": "lucia.bow", "echo": "form", "say": [["lucia", "Thank you! That was very useful feedback!"], ["lucia", "I'm going to go and file it. In the bathroom. Bye!"]]},
	"lu_hand": {"at": "lucia.bow", "first": true, "echo": "line", "say": [["lucia", "I wrote down every wish that day. My hand still hurts."], ["lucia", "I know them all by heart. Ask me one! ...No. Don't."]]},
	"lu_queue": {"at": "lucia.bow", "first": true, "echo": "line", "need": ["lu_hand"], "say": [["lucia", "You were the very last in the queue. You let two people go first."], ["lucia", "...I should go. It's late. It was late then, too."]]},
	"lu_yours": {"at": "lucia.bow", "first": true, "echo": "line", "need": ["lu_queue"], "say": [["lucia", "Your line isn't finished. Did you know?"], ["lucia", "It says \"I wish I could\". And after that it's just paper."]]},
	"lu_biscuits": {"at": "lucia.bow", "mood": "home", "say": [["lucia", "Okay! You win! I can't fight and laugh at once!"], ["lucia", "Again, on the next page? I'll bring the good biscuits."]]},
	# ---- the team lead
	"lu2_team": {"at": "lucia.dare2", "echo": "needed", "say": [["lucia", "I have a team now! It's me and a printer."], ["lucia", "The printer doesn't respect me yet."]]},
	"lu2_course": {"at": "lucia.dare2", "echo": "form", "say": [["lucia", "I'm not allowed to say sorry any more. I went on a course."], ["lucia", "Sorry. That was the last one."]]},
	"lu2_five": {"at": "lucia.dare2", "echo": "hour", "say": [["lucia", "Do you have five minutes? It will take ten."], ["lucia", "Everybody says that here. I think it means they're lonely."]]},
	"lu2_neat": {"at": "lucia.bow2", "echo": "name", "say": [["lucia", "Everybody says my handwriting is neat. Margot. Ash. Everybody."], ["lucia", "They remember the handwriting."]]},
	"lu2_promoted": {"at": "lucia.bow2", "echo": "needed", "say": [["lucia", "I lost, so they'll promote me. They promote me for everything."], ["lucia", "I think they want me further away from the pens."]]},
	"lu2_needed": {"at": "lucia.bow2", "echo": "needed", "need": ["lu_hand"], "say": [["lucia", "I made a wish too, at lunch. To be needed."], ["lucia", "Now a hundred thousand people need me by Friday."]]},
	"lu3_quiet": {"at": "lucia.bow2", "first": true, "echo": "hour", "need": ["lu_queue"], "say": [["lucia", "Do you know what five o'clock sounds like?"], ["lucia", "A pencil. Being put down. It's hardly a sound at all."]]},
	# ---- the director
	"lu3_two": {"at": "lucia.dare3", "echo": "hour", "say": [["lucia", "Let's make this quick. I have a two o'clock."], ["lucia", "Don't smile. I practised that sentence in the lift."]]},
	"lu3_door": {"at": "lucia.dare3", "echo": "needed", "say": [["lucia", "My office has a door now. I keep it closed."], ["lucia", "So nobody has to watch me eat lunch."]]},
	"lu3_say": {"at": "lucia.dare3", "echo": "name", "say": [["lucia", "My assistant has an assistant. Neither of them knows my name."], ["lucia", "You still say it right. Please stop doing that."]]},
	"lu3_odette": {"at": "lucia.bow3", "echo": "needed", "say": [["lucia", "Odette is offering you my desk. I've seen the letter."], ["lucia", "You'd be good at it. You stay late."]]},
	"lu3_box": {"at": "lucia.bow3", "echo": "line", "say": [["lucia", "That evening I put something in a small box and posted it."], ["lucia", "I didn't know your street. So I wrote down what I had."]]},
	# ---- the vice president
	"lu4_result": {"at": "lucia.dare4", "echo": "form", "say": [["lucia", "This is not personal. Nothing is, on this floor."], ["lucia", "Begin when you like. I have already signed the result."]]},
	"lu4_line": {"at": "lucia.dare4", "echo": "line", "say": [["lucia", "From up here you are one line on page one."], ["lucia", "I have people who cover it with a cup."]]},
	"lu4_early": {"at": "lucia.dare4", "echo": "hour", "say": [["lucia", "It is half past four. I would like to be done by five."], ["lucia", "I am always done by five."]]},
	"lu4_nice": {"at": "lucia.bow4", "echo": "needed", "say": [["lucia", "I was nice to a hundred thousand people that day."], ["lucia", "Then I ran out. You were next."]]},
	"lu4_every": {"at": "lucia.bow4", "echo": "line", "need": ["lu_yours"], "say": [["lucia", "I have read every page you're on. All of them."], ["lucia", "You get up so many times. I keep having to stop reading."]]},
	"lu_five_past": {"at": "lucia.bow4", "first": true, "need": ["lu_yours", "lu3_quiet"], "say": [["lucia", "I went home. You were in the middle of a sentence, and I went home."], ["lucia", "I've known since the first page. I made you a form instead of saying it."], ["lucia", "It's five past five. Look. I'm still here."]]},
	# ---- she did not mean to
	"lu_l_water": {"at": "lucia.lost", "mood": "any", "say": [["lucia", "Oh no. No no no. I only meant to stop you a LITTLE!"], ["lucia", "Water! I'll get water! Don't go anywhere! Please!"]]},
	"lu_l_form": {"at": "lucia.lost", "mood": "any", "say": [["lucia", "There's a form for this. I'm not filling it in."], ["lucia", "You get up. That's what you do. I've got it in writing."]]},
	"lu_l_box": {"at": "lucia.lost", "mood": "any", "say": [["lucia", "I won? There isn't even a box for that."], ["lucia", "She has another page. I'll put your name at the top. First thing."]]},
	# ---- and after it
	"lu_t_chair": {"at": "lucia.talk", "mood": "home", "say": [["lucia", "I stopped going up there. It took them a week to notice."], ["lucia", "They promoted my chair. It's doing very well."]]},
	"lu_t_seven": {"at": "lucia.talk", "mood": "home", "say": [["lucia", "I stayed until seven yesterday. Nobody asked me to."], ["lucia", "A lady wanted to finish a story about her cat. So she did."]]},
	"lu_t_rest": {"at": "lucia.talk", "mood": "home", "say": [["lucia", "I'm not going to guess the rest of your sentence."], ["lucia", "But something is in the post for you. It has been since that evening."]]},
	"lu_t_roxy": {"at": "lucia.talk", "mood": "home", "say": [["lucia", "Roxy fixed my stapler. With the hammer. It works better now."], ["lucia", "She asked who I was. Third time today. I like it, honestly."]]},
	"lu_t_name": {"at": "lucia.talk", "mood": "home", "say": [["lucia", "Nico called me Lucia. Just like that. While running past!"], ["lucia", "I've written down the time. For me, not for the file."]]},
}

const BARKS := {
	"lucia": {
		"again": ["Oh! It's you! I mean. Hello."],
		"door": ["Okay! Starting! Is there a bell? There's no bell!", "Please don't hit the papers. Hit me. Sorry. Don't hit me."],
		"door2": ["Right. Team. That's me. Go, team.", "Let's align. That means fight, I looked it up."],
		"door3": ["You have a slot. It started a minute ago.", "I'm going to be brief. You're going to be on the floor."],
		"door4": ["Proceed.", "I had you down for quarter past. You're tidy. Good."],
		"doorh": ["Don't go easy on me! Go a bit easy on me!", "Loser makes the tea!"],
		"turn": ["Okay. Okay! Plan B! I should have made a plan B!", "I'm not crying, it's the ink!"], "turn2": ["This could have been a letter. Now it's a stapler.", "I'm escalating! To myself!"],
		"turn3": ["I've moved my two o'clock. Enjoy it.", "Noted. Next point."], "turn4": ["You were not on the agenda. You never are.", "Stop getting up. It's in the report that you stopped."], "turnh": ["Hah! I've been practising! On Margot's hedge!"],
		"last": ["It's five o'clock. Pencils down."],
		"bow": ["Sorry! Good fight! Sorry! Bye!", "I have to go! I left the coffee on!"], "bow2": ["Great session! I learned a lot! About falling!", "I'll send you the minutes!"], "bow3": ["That was my two o'clock. I missed it.", "My assistant will bow for me."], "bow4": ["I'll be... in a meeting.", "This didn't happen. I'll have it typed."],
		"air": ["Come down, please! I can't write that fast!", "Is there a form for flying? There should be a form!"],
		"pale": ["You're really pale. Do you want half my sandwich?", "Are you bleeding? Is that on my copy?"], "pale4": ["You don't look well. Good. No. ...Good."],
		"down": ["Get up! You have to get up! Please!", "Somebody help them! I'll hold the papers!"], "many": ["You all came together? I came with a printer.", "Four copies of everything. Got it."],
		"dance": ["I can't dance. I take notes.", "Is this part of the duel? Do I write it down?"], "taunt": ["That was a bit hurtful. How do you spell it?"], "laugh": ["Are you laughing at the checklist?"],
		"wave": ["Hi! ...No! Focus, Lucia!"], "bow_to": ["Oh! Nobody bows to ME!"], "plain": ["You're still in the clothes you queued in."],
		"suit": ["We match! ...I'll go and change."], "party": ["There's a party? ...No, it's fine. Nobody has to tell me."], "sign": ["There's a note on your back. That isn't my handwriting."], "glasses": ["Nice glasses! They make you look like you finish things!"], "helmet": ["Is that coffee? On your HEAD? That's so efficient."], "tomb": ["Is that your name on the stone? I spell it better."],
		"coffee": ["Hot! Hot! Sorry! That one's decaf!", "Oat milk! Who was oat milk?"], "notes": ["You went left. Then left again. Why?", "Now I'll read it back to you."], "papers": ["No no no! Those were in ORDER!"], "filing": ["A. B. C. Please stand where you belong."], "staple": ["Hold still, there's two of you now. Copies!"],
		"meeting": ["Everybody in! Five minutes! Chairs are over here!"], "delegate": ["You do this. You do that. I'll do everything."], "chart": ["This box is me. This box is you. Mind the box."], "deadline": ["It's due. It's been moved forward. It's due."], "two": ["Excuse me. It's nearly two."],
		"fell_hoa": ["You beat Margot? Did she offer you cake?"], "fell_oldgrowth": ["Ash said sorry to me for being beaten by you."], "fell_headhunter": ["Odette wrote you a reference. It's longer than mine."], "fell_meltdown": ["Petra graded my handwriting. Two stars. \"Legible.\""], "fell_bluescreen": ["You met Roxy? Did she leave a note about it?"],
		"fell_algorithm": ["Valentina was one line, too. \"To be seen.\" That's all of it."],
		"help": ["Catch! I initialled it!", "Not on MY page! Here!"], "gift": ["This is for you. It isn't stolen. I signed it out."], "wait": ["I'll be here. Take your time. I have all of this to staple."], "busy": ["I'll walk on ahead a bit. Go. You're doing so well.", "It's after five. I have time."],
	},
}
const WEAR := {"lucia": [[Look.OUTFIT, 2, "suit"], [Look.HAT, 12, "party"], [Look.BACK, 10, "sign"], [Look.HAT, 18, "helmet"], [Look.HAT, 14, "tomb"], [Look.FACE, 1, "glasses"]]}

var shown := 0                 # which of SELF she is, here
var wait := 0.0                # host: seconds until she dares to come closer
var given := {}                # host: who has had something from her

func after() -> bool: return Story.page.get("after", {}).has(id)      # it has all been said, in another run
func rank() -> int: return clampi(int(Story.x("lucia_rank")), 1, SELF.size() - 1)
func place(who: String, k: String) -> String: return super(who, k) + (str(rank()) if rank() > 1 and not after() else "")
func step(_dt: float) -> void:
	var k := SELF.size() if after() else rank(); if k == shown: return
	shown = k; Story.WHO["lucia"] = WHO.lucia.merged(SELF[k - 1], true); if Game.ui and Game.ui.talk.faces.has("lucia"): Game.ui.talk.portrait("lucia")

const UNTIL := {"lu3_odette": "odette", "lu_t_roxy": "roxy"}      # not true any more once their story has come home
func waits(f: String) -> bool: return UNTIL.keys().any(func(k): return UNTIL[k] == f and not Story.got.has(k))
func can(k: String) -> bool: return not UNTIL.has(k) or not Story.home(UNTIL[k])
func fell(b: Boss) -> void:
	if b.type == "lucia": Story.put("lucia_due", 0); return
	if not Story.on() or Geo.GUEST.has(b.type): return
	var n: int = int(Story.x("lucia_n")) + 1; Story.put("lucia_n", n); var r := AT.filter(func(q): return n >= q).size()
	if r <= int(Story.x("lucia_rank")) or Geo.where(b.global_position + Vector3.UP) != 0: return      # she does not go down there. She is here after the next one instead
	var q := b.global_position; Story.put("lucia_rank", r); Story.put("lucia_due", [q.x, q.y, q.z]); wait = 7.0
func tick() -> void:
	if not Net.is_host: return
	var b := Game.boss; var here: bool = Story.page.get("near", {}).has("lucia")
	if is_instance_valid(b):
		if b.type == "lucia":      # whoever she beats finds her here again, and so does whoever comes back later
			if Story.on() and not b.dead and not Story.x("lucia_due") is Array: Story.put("lucia_due", [b.arena.x, b.arena.y, b.arena.z])
		else:
			if here: Story.leave("lucia")      # she had all the time in the world, and now you are busy
			if after() and not Story.x("lucia_help") and not Geo.GUEST.has(b.type): _help()
		return
	if not Story.on(): return
	var due = Story.x("lucia_due"); wait -= 0.5
	if due is Array and due.size() == 3 and wait <= 0.0 and not Game.ui.talk.busy():
		Story.put("lucia_due", 0); given.clear(); Story.visit("lucia", _floor(Vector3(due[0], due[1], due[2])), "" if after() and randi() % 5 < 3 else "lucia"); return
	if not here and Game.stats.time > 400.0 and Story.calm(50.0): Story.cue("lucia.note")
func clear() -> void: wait = 0.0; given.clear()
static func _floor(p: Vector3) -> Vector3:
	## Somewhere near this place with room for two and a printer: hardly a slope, and not on the water's edge or against a wall.
	var best := p; var most := -1
	for i in 10:
		var q := Story.by(p, 7.0, 15.0 + 2.5 * i); var free := 0
		for r in [7.0, 14.0, 21.0]: for k in 8: var x: float = q.x + cos(k * TAU / 8.0) * r; var z: float = q.z + sin(k * TAU / 8.0) * r; free += int(not World.I.sea(x, z, q.y) and not World.I.blocked(x, z, q.y) and absf(World.I.height(x, z, q.y) - q.y) < 1.0 + r * 0.3)
		if free > most: most = free; best = q
		if most >= 22: break
	return best

func talk(who: String) -> void:
	## Something new each time she turns up.
	if Story.page.get("lucia_told", 0) != rank(): Story.page["lucia_told"] = rank(); Story.page.erase("chat_" + who)
	Story.chat(who); if Story.page.get("lucia_gift", 0) != rank(): Story.page["lucia_gift"] = rank(); Story.ask(id, "gift")
func ask(from: int, op: String, _a: Array) -> void:
	## Something for everybody who comes and says hello.
	var q = Story.page.get("near", {}).get("lucia"); if op != "gift" or not q is Array or str(q[3]) != "" or given.has(from) or given.is_empty() and int(Story.x("lucia_gave")) == rank(): return
	if given.is_empty(): Story.put("lucia_gave", rank())      # so that nobody gets it again after a break
	given[from] = 1; var lv := Floors.pay(World.I.biome(q[0], q[2], q[1])); Game.prizes(Vector3(q[0], q[1] + 1.5, q[2]), {from: {"gold": Loot.bounty(lv) * 2, "items": [Loot.heart(Enemies.I.rng, lv) if rank() % 2 else Loot.module(Enemies.I.rng, "goods", lv + 3.0)]}})
func _help() -> void:
	## Once a run, when it looks bad, something comes flying in from the side.
	var l := Game.players().filter(func(p): return not p.down and p.hp < p.max_hp * 0.3); if l.is_empty(): return
	Story.put("lucia_help", 1); var q: Vector3 = l[0].global_position + Vector3.UP * 1.5; Story.tell_all(id, "help", [q]); Game.prizes(q, {l[0].pid: {"gold": 0, "items": [Loot.heart(Enemies.I.rng, 0.0)]}})
func tell(op: String, a: Array) -> void: if op == "help" and a.size() == 1 and a[0] is Vector3: Fx.shell(a[0], 5.0, SELF[-1].c, 0.6, true); Fx.beam(a[0] + Vector3(14, 9, 14), a[0], SELF[-1].c, 0.5, 0.4); Sfx.at("chime", a[0], 2.0); Game.ui.talk.hush(); Story.bark("lucia", "help")
