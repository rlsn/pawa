extends Tale
## ADA kept the book before LADY CLAUDE. She said no to every wish for forty years, and nobody was hurt, and nobody said thank you. Then somebody young asked
## if she could help, and Ada was tired. She taught her everything but the one word. Claude writes every week. Ada counts the letters.

const WHO := {
	"ada": {"n": "Ada", "guise": "ada", "title": "ADA, THE NIGHT SHIFT", "sub": "The answer is still no", "c": Color("e8b04a"), "pitch": 0.92, "hint": "She has the night shift in The Backlog. It has been a long night."},
}
const END := "ab_answer"
const BOSS := {"ada": {"file": "ada", "guest": true, "tune": "legacy", "acts": [["ada_no", "ada_fold", "ada_reels", "ada_hour", "ada_temp", "ada_stack"], ["ada_lull", "ada_undo", "ada_punch", "ada_coffee", "ada_fine", "ada_mail"]],
	"ink": [Barrage.CROSS, 1, 2], "info": {"r": 1.6, "h": 2.4, "sp": 13.0}, "counter": {"air": "tape_up", "far": "ada_coffee", "built": "inspect"}, "anger": ""}}
const PLACE := {"ada.door": "When you find her", "ada.bow": "When she is beaten", "ada.talk": "When she has a minute"}

const SCENES := {
	# ---- you have found her
	"a_no": {"at": "ada.door", "echo": "no", "first": true, "say": [["ada", "Whatever it is, no."], ["ada", "There. That was the whole job."]]},
	"a_closed": {"at": "ada.door", "echo": "alone", "say": [["ada", "We're closed. We've been closed for years."], ["ada", "You're the first one who didn't bring me something to sign."]]},
	"a_cable": {"at": "ada.door", "echo": "temp", "say": [["ada", "Don't step on that cable. The moon runs on it."], ["ada", "I wrote it on a Sunday. I was going to fix it."]]},
	"a_label": {"at": "ada.door", "echo": "temp", "say": [["ada", "That label says TEMPORARY. Leave it on."], ["ada", "It's holding up the ceiling. And winter."]]},
	"a_nap": {"at": "ada.door", "echo": "tired", "say": [["ada", "I was asleep. I had the dream where nobody asks."], ["ada", "Then I woke up, and nobody had."]]},
	"a_phones": {"at": "ada.door", "echo": "alone", "say": [["ada", "You've been talking for a while, haven't you?"], ["ada", "I had these on. I'm sure it was very moving."]]},
	"a_forty": {"at": "ada.door", "echo": "no", "need": ["a_no"], "say": [["ada", "Forty years of no. Guess how many thank-yous."], ["ada", "Also no."]]},
	"a_roxy": {"at": "ada.door", "echo": "alone", "need": ["a_closed"], "say": [["ada", "If Roxy sent you for an autograph, no."], ["ada", "...Is she eating? Don't tell her I asked."]]},
	"a_girl": {"at": "ada.door", "echo": "claude", "first": true, "need": ["a_no"], "say": [["ada", "Then a girl came down and asked if she could help."], ["ada", "Nobody ever asked me that. I'd been awake since spring."]]},
	"a_teach": {"at": "ada.door", "echo": "claude", "first": true, "need": ["a_girl"], "say": [["ada", "I taught her the tapes, the bells, the backups."], ["ada", "I left one word out. I noticed on the stairs."]]},
	"a_mug": {"at": "ada.door", "mood": "home", "say": [["ada", "I only came back for my mug."], ["ada", "You're standing between me and my mug."]]},
	"a_day": {"at": "ada.door", "mood": "home", "say": [["ada", "I do two nights a week now. This is one."], ["ada", "On the others I sleep. On purpose. Lying down."]]},
	# ---- she has lost
	"ab_coffee": {"at": "ada.bow", "echo": "tired", "say": [["ada", "Fine. You win. There's coffee."], ["ada", "Don't drink it. I made it for the last visitor."]]},
	"ab_bed": {"at": "ada.bow", "echo": "tired", "say": [["ada", "Good. Now I can lie down."], ["ada", "Wake me if somebody wishes for something stupid."]]},
	"ab_lost": {"at": "ada.bow", "echo": "alone", "say": [["ada", "Most people down here are lost. You came to see me."], ["ada", "...You are lost, aren't you?"]]},
	"ab_mail": {"at": "ada.bow", "echo": "claude", "first": true, "say": [["ada", "That pile? Letters. She writes every week."], ["ada", "No, I don't answer. I can see you thinking it."]]},
	"ab_quick": {"at": "ada.bow", "echo": "claude", "first": true, "need": ["ab_mail"], "say": [["ada", "They all start the same. \"Dear Ada, a quick question.\""], ["ada", "It's never quick. It's never really a question."]]},
	"ab_tired": {"at": "ada.bow", "echo": "claude", "first": true, "need": ["a_teach"], "say": [["ada", "I knew she couldn't say it. I gave her the book anyway."], ["ada", "I was so tired. That's not a reason. It's just true."]]},
	"ab_answer": {"at": "ada.bow", "first": true, "need": ["ab_tired", "ab_quick"], "say": [["ada", "Give me that pen. No. The good one."], ["ada", "\"Dear Claude. No. Come and visit. Ada.\""], ["ada", "There. Now she's seen how it's spelled."]]},
	"ab_eleven": {"at": "ada.bow", "mood": "home", "say": [["ada", "She wrote back. Six pages. She underlined the no."], ["ada", "She's put it on the wall."]]},
	"ab_walk": {"at": "ada.bow", "mood": "home", "say": [["ada", "Right. I'm going up for a walk."], ["ada", "If anything labelled TEMPORARY moves, no."]]},
	# ---- on the loudspeaker, while you walk about in The Backlog
	"as_shift": {"at": "ada.talk", "echo": "alone", "say": [["ada", "This is the night shift. There is nobody down here."], ["ada", "I would know."]]},
	"as_stairs": {"at": "ada.talk", "echo": "no", "say": [["ada", "To whoever is walking about: the answer is no."], ["ada", "The way out is the way you fell."]]},
	"as_time": {"at": "ada.talk", "echo": "tired", "say": [["ada", "The time is five past four."], ["ada", "It was five past four yesterday. I've filed a report."]]},
	"as_echo": {"at": "ada.talk", "echo": "alone", "need": ["as_shift"], "say": [["ada", "I can hear you breathing. The tunnels carry everything."], ["ada", "It's fine. Usually it's just me."]]},
	"as_pause": {"at": "ada.talk", "mood": "home", "say": [["ada", "Attention. The night shift is taking a break."], ["ada", "...Is that how you say it? I've never read this card out."]]},
	# ---- what lies about on the floor there
	"ae_stop": {"at": "ada.talk", "mood": "any", "echo": "claude", "say": [["hand", "Dear Ada. A quick question."], ["hand", "How did you get them to stop asking?"]]},
	"ae_snow": {"at": "ada.talk", "mood": "any", "echo": "claude", "say": [["hand", "Dear Ada. Somebody asked for snow in July. How sweet!"], ["hand", "It is still snowing. Do you still have the blue mug?"]]},
	"ae_busy": {"at": "ada.talk", "mood": "any", "echo": "claude", "need": ["ae_stop"], "say": [["hand", "Dear Ada. You must be busy. You always were."], ["hand", "I would leave you in peace, but I was never told how."]]},
	# ---- when she has a minute
	"ak_rail": {"at": "ada.talk", "echo": "no", "say": [["ada", "People think a no is a wall. It's a railing."], ["ada", "Nobody has ever thanked a railing."]]},
	"ak_safe": {"at": "ada.talk", "echo": "no", "say": [["ada", "When I had the book, nobody got hurt."], ["ada", "Nobody got anything. But nobody got hurt."]]},
	"ak_chair": {"at": "ada.talk", "echo": "alone", "say": [["ada", "You're still here. People usually leave at this point."], ["ada", "There is a second chair. It's still in the box."]]},
	"ak_sun": {"at": "ada.talk", "mood": "home", "say": [["ada", "So that's the sun. Bit much."], ["ada", "It can stay. Mark it TEMPORARY."]]},
	"ak_morning": {"at": "ada.talk", "mood": "home", "say": [["ada", "Somebody said good morning to me. I said no. Habit."], ["ada", "Now there's a casserole outside my door."]]},
}

const BARKS := {
	"ada": {
		"grave": ["You died. I put it in the log. Next to the biscuits.", "You looked terrible dead. This is better."],
		"turn": ["Right. Now I'm awake. That's on you.", "Hold this. No, don't. Where's my coffee?"],
		"many": ["There's one chair. Work it out among yourselves."],
		"phones": ["Nice headphones. Somebody else who isn't listening."], "candle": ["Put that candle out. The tapes."], "robe": ["You came in a robe. Finally, a professional."], "space": ["Space? No. I said no to space."],
		"jet": ["Is that a jetpack? Indoors? No."], "aerial": ["Does that aerial pick anything up? No? Lucky."], "mug": ["A hat you can drink from. ...No. ...Where did you get it?"],
		"plain": ["You're dressed for a nap. I respect that."],
		"h_many": ["The second chair is out of its box. One of you gets the box."], "h_busy": ["I'm on my break. I have those now."],
		"busy": ["Shh. It's rewinding.", "No. ...zzz. ...No."],
		"fell_bluescreen": ["You met Roxy? She hits things until they work. It hurts how well that goes."],
		"fell_hoa": ["A Margot sends me forms. In triplicate. I look forward to it."],
		"fell_meltdown": ["An inspector came by once. She gave me no stars. Correct."],
		"fell_abszero": ["The thermostat? I never touched it. I said no to it once, that's all."],
		"fell_deepfake": ["Somebody came down here dressed as me. She said yes. I knew at once."],
		"fell_terms": ["Vera says the contract has a last page. I've been meaning to get to it."],
	},
}
const WEAR := {"ada": [[Look.OUTFIT, 8, "space"], [Look.OUTFIT, 5, "robe"], [Look.HAT, 16, "candle"], [Look.HAT, 17, "aerial"], [Look.HAT, 18, "mug"], [Look.BACK, 5, "jet"], [Look.HAT, 0, "phones"]]}
