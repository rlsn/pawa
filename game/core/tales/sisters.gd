extends Tale
## MIRA wished never to be alone, and NOOR, her twin, wished for silence. Both of them got it. Since then one has been giving a party for a single guest who
## never comes, and the other has kept every voice message and cannot hear a word of them. Neither says so. Whoever has met both in one run meets them a third
## time, on the road, in the middle of an argument, see _meet() and actors/cast/sisters.gd.

const WHO := {
	"mira": {"n": "Mira", "guise": "mira", "title": "MIRA, REPLY ALL", "sub": "You're on the list. Everybody is on the list", "c": Color("ff7ac0"), "pitch": 1.2, "hint": "The hostess. Her party never ends. Once HERMIT CRUISE has stopped, it goes on right there."},
	"noor": {"n": "Noor", "guise": "noor", "title": "NOOR, UNSUBSCRIBE", "sub": "Please do not disturb. It took years", "c": Color("a9c4ff"), "pitch": 0.92, "hint": "She sits very still, where INNER PEACE has fallen."},
	"sisters": {"n": "Mira and Noor", "guise": "mira", "title": "MIRA AND NOOR", "sub": "One talks. The other one looks away", "c": Color("ffc4e6"), "pitch": 1.05},
}
const END := "s_voice"
const BOSS := {
	"mira": {"file": "mira", "guest": true, "tune": "hermit", "ink": [Barrage.PIXEL, 6, 1], "counter": {"air": "broadside", "far": "mira_confetti"}, "anger": "MIRA turns the music up",
		"acts": [["mira_photo", "mira_conga", "mira_streamers", "mira_confetti", "mira_replyall", "mira_candles"], ["mira_pinata", "mira_limbo", "mira_ball", "mira_balloons", "mira_bottle", "mira_toast"]]},
	"noor": {"file": "noor", "guest": true, "tune": "innerpeace", "ink": [Barrage.DART, 9, 7], "counter": {"air": "gravity", "far": "noor_line"}, "anger": "NOOR opens her eyes",
		"acts": [["noor_still", "noor_notyet", "noor_line", "noor_steps", "noor_space", "noor_unread"], ["noor_ripple", "noor_mirror", "noor_thread", "noor_blink", "noor_fold", "noor_pause"]]},
	"sisters": {"file": "sisters", "guest": true, "tune": "hermit", "counter": {"air": "gravity"}, "ink": [Barrage.PIXEL, 6, 1], "info": {"r": 1.6, "h": 2.4, "sp": 15.0},
		"acts": [["duo_flood", "duo_cut", "duo_between", "duo_statues", "duo_rope", "duo_inbox"], ["solo_mira_fine", "solo_mira_stay", "solo_mira_loud", "solo_mira_look", "solo_mira_calls", "solo_mira_spin", "solo_noor_enough", "solo_noor_back", "solo_noor_new", "solo_noor_slow", "solo_noor_door", "solo_noor_wall"]]},
}
const PLACE := {"mira.door": "In the arena, before the fight", "mira.bow": "When she is beaten", "mira.talk": "Outside, for once",
	"noor.door": "In the arena, before the fight", "noor.bow": "When she is beaten", "noor.talk": "Somewhere quiet",
	"mira.dare": "Between the two of them", "sisters.bow": "When both are beaten"}

const SCENES := {
	# ---- Mira writes to everybody
	"mc_new": {"at": "mira.talk", "echo": "list", "first": true, "say": [["mira", "Hi!! It's Mira! You're on my list! You're INVITED!"], ["mira", "When? Now! Where? Follow the noise!"]]},
	"mc_again": {"at": "mira.talk", "echo": "fine", "say": [["mira", "Me again! Did you get my message? And the one about the message?"], ["mira", "No rush! I'll just send it again!"]]},
	"mc_home": {"at": "mira.talk", "mood": "home", "say": [["mira", "Party on Friday!! Only Friday! It has an END! Ten o'clock!"], ["mira", "Bring nothing! Bring slippers! I sleep now!"]]},
	# ---- she comes down the gangway
	"md_fun": {"at": "mira.door", "echo": "leave", "say": [["mira", "You came!! Are you having fun? You're having fun!"], ["mira", "Nobody has left yet. Isn't that great? Nobody can."]]},
	"md_list": {"at": "mira.door", "echo": "list", "say": [["mira", "Name? Plus one? You're on the list! Everybody's on the list!"], ["mira", "The one at the top is just late. She's always late."]]},
	"md_time": {"at": "mira.door", "echo": "fine", "say": [["mira", "What time is it? Don't tell me! It's early! It's always early!"], ["mira", "I'll sleep when it's over. It's not over!"]]},
	"md_cake": {"at": "mira.door", "echo": "twin", "say": [["mira", "When's your birthday? No, wait, I know it! I know everybody's!"], ["mira", "My cake has two names on it. I blow out her candles, too."]]},
	"md_posters": {"at": "mira.door", "echo": "leave", "say": [["mira", "Valentina's on all my windows! Huge posters! So pretty!"], ["mira", "I haven't seen outside since. Is it still there?"]]},
	"md_wish": {"at": "mira.door", "echo": "twin", "need": ["md_fun"], "say": [["mira", "I wished to never be alone again! And look! Four hundred people!"], ["mira", "...I should have said who with."]]},
	"md_slept": {"at": "mira.door", "mood": "home", "say": [["mira", "I SLEPT!! Nine hours! Did you know mornings are a thing?"], ["mira", "Quick fight, then breakfast! You're staying for breakfast!"]]},
	"md_doors": {"at": "mira.door", "mood": "home", "say": [["mira", "I opened all the doors! Everybody can go home now!"], ["mira", "Thirty of them stayed. They could leave, and they STAYED!"]]},
	# ---- she has lost
	"mb_music": {"at": "mira.bow", "echo": "fine", "say": [["mira", "I'm fine! It's sweat! Everybody sweats at parties!"], ["mira", "Is the music still on? Leave the music on."]]},
	"mb_balloon": {"at": "mira.bow", "echo": "leave", "say": [["mira", "You're going? Already? You just got here!"], ["mira", "Take a balloon. Take two. Just... take something."]]},
	"mb_read": {"at": "mira.bow", "echo": "voice", "say": [["mira", "I send my sister a voice message every day! Long ones!"], ["mira", "It says \"delivered\". That's nearly \"heard\"!"]]},
	"mb_power": {"at": "mira.bow", "echo": "voice", "say": [["mira", "The power went out once. Everybody stopped. I heard the sea."], ["mira", "I got that music back on SO fast."]]},
	"mb_eleven": {"at": "mira.bow", "echo": "list", "say": [["mira", "Eleven guests had the same laugh tonight! Exactly the same!"], ["mira", "I hugged all eleven! One by one! The last one cried."]]},
	"mb_one": {"at": "mira.bow", "echo": "twin", "need": ["md_list", "mb_read"], "say": [["mira", "Don't tell the others. The party is for one person."], ["mira", "She hates parties. I thought, if it's big enough..."]]},
	"mb_nap": {"at": "mira.bow", "mood": "home", "say": [["mira", "Good fight! I'm going to sit down now. I can do that now!"], ["mira", "Listen! That's the sea! Was it here the whole TIME?"]]},
	# ---- outside, near some town or other
	"mt_stars": {"at": "mira.talk", "echo": "leave", "say": [["mira", "I went outside! For one minute! Who's watching the music?"], ["mira", "The stars are so quiet. Is somebody going to fix that?"]]},
	"mt_nico": {"at": "mira.talk", "echo": "list", "say": [["mira", "Nico has been to every party I ever gave! Before it started!"], ["mira", "He blows up the balloons and goes. Who does that? Nico does!"]]},
	"mt_face": {"at": "mira.talk", "echo": "twin", "need": ["mb_read"], "say": [["mira", "We're twins, did I say? Same face! She just uses it less!"], ["mira", "If you see me somewhere and I'm not smiling, say hi to her."]]},
	"mt_dream": {"at": "mira.talk", "mood": "home", "say": [["mira", "Did you know about dreams? Every NIGHT? Nobody told me!"], ["mira", "I dreamed it was quiet. It wasn't even a bad one."]]},
	"mt_dishes": {"at": "mira.talk", "mood": "home", "say": [["mira", "She came to my party! With ear plugs! In BOTH ears!"], ["mira", "She stayed till the END! And then she stayed for the dishes!"]]},
	# ---- Noor writes to nobody. Nearly
	"nx_floor": {"at": "noor.talk", "echo": "twin", "say": [["noor", "This is a text. Be glad."], ["noor", "My floor is shaking. That's Mira."]]},
	"nx_eat": {"at": "noor.talk", "echo": "fine", "say": [["noor", "You met my sister. Did she sit down?"], ["noor", "Never mind. The floor says no."]]},
	"nx_heard": {"at": "noor.talk", "mood": "home", "say": [["noor", "I heard you won."], ["noor", "HEARD. Ha."]]},
	# ---- she gets up
	"nd_loud": {"at": "noor.door", "echo": "lips", "say": [["noor", "You are loud."], ["noor", "I can see it from here."]]},
	"nd_lips": {"at": "noor.door", "echo": "lips", "say": [["noor", "Face me when you talk."], ["noor", "I read lips. Yours mumble."]]},
	"nd_statue": {"at": "noor.door", "echo": "quiet", "say": [["noor", "That was a good statue."], ["noor", "It never asked how I was."]]},
	"nd_bianca": {"at": "noor.door", "echo": "quiet", "say": [["noor", "Bianca visits. We say nothing."], ["noor", "Best conversation of the week."]]},
	"nd_goldie": {"at": "noor.door", "echo": "quiet", "say": [["noor", "Goldie pitched me for an hour."], ["noor", "I closed my eyes. Very peaceful."]]},
	"nd_wish": {"at": "noor.door", "echo": "quiet", "need": ["nd_loud"], "say": [["noor", "I wished for one quiet evening."], ["noor", "The girl did not write \"one\"."]]},
	"nd_rain": {"at": "noor.door", "echo": "voice", "need": ["nd_lips"], "say": [["noor", "It rained today. I watched it."], ["noor", "I used to like that sound."]]},
	"nd_shoes": {"at": "noor.door", "mood": "home", "say": [["noor", "Your left shoe squeaks."], ["noor", "...Walk around a bit more."]]},
	"nd_birds": {"at": "noor.door", "mood": "home", "say": [["noor", "Birds. Four in the morning. Screaming."], ["noor", "I set an alarm for it."]]},
	# ---- she has lost
	"nb_count": {"at": "noor.bow", "echo": "voice", "say": [["noor", "My phone holds 4,112 voice messages."], ["noor", "All from one person."]]},
	"nb_music": {"at": "noor.bow", "echo": "quiet", "say": [["noor", "I'm told there was music."], ["noor", "I nodded along. I guessed."]]},
	"nb_shout": {"at": "noor.bow", "echo": "lips", "say": [["noor", "Good fight. Nobody shouted."], ["noor", "Or everybody did. Hard to say."]]},
	"nb_mine": {"at": "noor.bow", "echo": "fine", "need": ["nd_lips"], "say": [["noor", "Mira's lips say she is fine."], ["noor", "I have the same lips. They lie."]]},
	"nb_full": {"at": "noor.bow", "echo": "voice", "need": ["nb_count"], "say": [["noor", "The phone was full. I bought another."], ["noor", "It's a hobby. Stop looking at me."]]},
	"nb_sound": {"at": "noor.bow", "echo": "voice", "first": true, "need": ["nb_count"], "say": [["noor", "You have met my sister."], ["noor", "What does she sound like?"]]},
	"nb_snore": {"at": "noor.bow", "mood": "home", "say": [["noor", "She snores. I never knew."], ["noor", "I recorded it. Now SHE gets messages."]]},
	# ---- somewhere quiet
	"nt_grass": {"at": "noor.talk", "echo": "quiet", "say": [["noor", "I left the temple. Too many visitors."], ["noor", "Grass is good. Grass knows when to stop."]]},
	"nt_warm": {"at": "noor.talk", "echo": "lips", "say": [["noor", "I did not touch the thermostat."], ["noor", "Nobody said it. I saw you think."]]},
	"nt_dance": {"at": "noor.talk", "echo": "twin", "say": [["noor", "Does she still dance when scared?"], ["noor", "...A lot, then."]]},
	"nt_plug": {"at": "noor.talk", "mood": "home", "say": [["noor", "I went to her party. With ear plugs."], ["noor", "I took one out."]]},
	"nt_room": {"at": "noor.talk", "mood": "home", "say": [["noor", "She still sends me voice messages."], ["noor", "From the next room."]]},
	# ---- both of them, somewhere on the way
	"sc_shout": {"at": "mira.dare", "echo": "lips", "say": [["mira", "I'm NOT shouting! This is my normal voice!!"], ["noor", "I can see you shouting."]]},
	"sc_eat": {"at": "mira.dare", "echo": "twin", "say": [["mira", "You never call! You never write! Do you even eat?"], ["noor", "You're facing away again, Mira."]]},
	"sc_talk": {"at": "mira.dare", "mood": "home", "say": [["mira", "Not so fast, Noor! I can't walk AND talk!"], ["noor", "Then walk. ...No. Talk."]]},
	"sd_judge": {"at": "mira.dare", "echo": "fine", "say": [["mira", "Perfect! You decide! Who's right? I'm right!"], ["noor", "She wants a witness."], ["mira", "Whoever knocks you down first is right! That's fair! It's fair!"]]},
	"sd_exam": {"at": "mira.dare", "echo": "twin", "say": [["noor", "I had an exam. She threw a party."], ["mira", "It was YOUR party! It was a surprise!"], ["noor", "I was surprised."]]},
	"sd_hug": {"at": "mira.dare", "echo": "lips", "say": [["mira", "Both of us! In one place! What do we do? Let's do something!"], ["noor", "She tried to hug me. I saw it coming."], ["mira", "Let's fight our friend! TOGETHER!"]]},
	"sd_again": {"at": "mira.dare", "mood": "home", "say": [["mira", "Rematch! We practised! In the same ROOM!"], ["noor", "I counted in. Out loud."]]},
	# ---- both of them have lost
	"sb_crab": {"at": "sisters.bow", "echo": "voice", "say": [["mira", "Did you like the one about the seagull? Message nine hundred?"], ["noor", "...Yes. Funny seagull."], ["mira", "It was about a crab."]]},
	"sb_turn": {"at": "sisters.bow", "echo": "lips", "say": [["noor", "You turn away when you talk."], ["mira", "So you don't see me cry! Obviously!"], ["noor", "I know. Shoulders."]]},
	"sb_oh": {"at": "sisters.bow", "echo": "voice", "first": true, "need": ["sb_crab"], "say": [["mira", "You never played one. Not ONE. It's fine! I'm fine!"], ["noor", "Mira. I can't hear."], ["mira", "Of course you can't, it's so loud in... Oh."]]},
	"s_voice": {"at": "sisters.bow", "first": true, "need": ["sb_oh", "nb_sound"], "say": [["mira", "I'm fine! Really! I'm completely, totally fine!"], ["noor", "...That's not what fine sounds like."], ["noor", "Say something else. Say anything, Mira."]]},
	"sb_louder": {"at": "sisters.bow", "mood": "home", "say": [["noor", "Again. But louder."], ["mira", "LOUDER?! Who ARE you?!"]]},
}

const BARKS := {
	"mira": {
		"grave": ["I heard you died! I sent flowers! Did you get the flowers?", "You're alive! That's going in the group chat!"],
		"door": ["Hi! Hi!! Shoes off, hands up!", "You broke my ship! It's fine! More room to dance!", "I'm not tired! Who said tired? You're tired!"],
		"turn": ["I LOVE this song! Everybody, again!", "You're still here! You're STILL here! Louder!"],
		"many": ["You brought people! PEOPLE! I love people!"],
		"plain": ["Is that what you came in? Take a hat! Take two!"], "hat": ["You wore the hat! You READ the invitation!"], "balloon": ["That's one of my balloons! You kept it!"], "clown": ["The clown! We ordered a clown! In April!"], "candle": ["You ARE the cake! Nobody tells me anything!"],
		"dino": ["Is it a costume party? It is now!"], "shades": ["Sunglasses! Indoors! Goldie, is that you?"],
		"fell_hoa": ["Margot sent a complaint about the noise! I framed it!"], "fell_innerpeace": ["You were at Noor's? Did she say anything? About me?"], "h_fell_innerpeace": ["You were at Noor's! She told me! She TOLD me!"], "fell_headhunter": ["Odette came once! She interviewed the buffet!"], "fell_algorithm": ["Valentina fell? Are the posters off my windows?"], "fell_oldgrowth": ["Ash danced with a tree here! SHE led! It was so romantic!"],
		"h_door": ["I slept! Look at my face! This is RESTED!", "Good morning! It IS morning! I checked!"],
		"busy": ["Sorry, I'm on four calls! Go on, I'm listening!", "Have you eaten? Go and eat! Then come back!"], "h_busy": ["I'm on NO calls! Look! Both hands free!", "Have you eaten? Come to breakfast! There's a chair for you!"],
	},
	"noor": {
		"grave": ["You died. I enjoyed the quiet. Briefly.", "Alive. Fine. Don't make noise about it."],
		"door": ["Who opened the statue?", "I was asleep. I was SO asleep.", "Fine. Two minutes. No talking."],
		"turn": ["Fine. I'm awake now.", "That was the relaxing part."],
		"many": ["So many of you. Why."],
		"plain": ["Plain clothes. Thank you."], "mask": ["Mask off. I'm reading that."], "beard": ["Your beard mumbles."], "guitar": ["Is that thing loud? Don't answer."], "goose": ["Is the goose honking? ...Good."], "sign": ["I read your back. No, thanks."],
		"fell_hermit": ["Was Mira still up? Of course.", "You smell of confetti. Mira's?"], "fell_abszero": ["Bianca lost? She'll say she didn't."], "fell_meltdown": ["Petra measured my silence. It passed."], "fell_gridlock": ["The horns stopped. I saw it."],
		"h_door": ["Mira sang all morning. I hid.", "You breathe through your nose. Noted."],
		"h_mask": ["Keep the mask. I can hear you."], "h_beard": ["Nice beard. Nicer voice."], "h_guitar": ["Play something. Not that."], "h_goose": ["It honks. It really honks."], "h_grave": ["You died. It was too quiet."],
		"h_fell_hermit": ["Mira yawned at you. Be honoured."], "h_fell_gridlock": ["No more horns. I liked the low one."],
		"busy": ["We've talked. It was nice.", "Shh. I'm looking at the grass."], "h_busy": ["Shh. I'm listening to the grass."],
	},
}
const WEAR := {"mira": [[Look.HAT, 12, "hat"], [Look.HAT, 16, "candle"], [Look.OUTFIT, 10, "dino"], [Look.BACK, 8, "balloon"], [Look.FACE, 8, "clown"], [Look.FACE, 2, "shades"]],
	"noor": [[Look.FACE, 5, "mask"], [Look.FACE, 7, "beard"], [Look.HAT, 15, "goose"], [Look.BACK, 4, "guitar"], [Look.BACK, 10, "sign"]]}

## What they say to each other while they fight you: [who, line], one after the other.
const TWO := {
	"door": [[["mira", "Ready, Noor? One, two..."], ["noor", "I can't hear you count."]], [["mira", "Be nice to her! She's shy!"], ["noor", "I'm not shy. I'm bored."]]],
	"flood": [[["mira", "MORE! More of everything!"], ["noor", "Not here."]], [["noor", "Small quiet places. That's my offer."]]],
	"cut": [[["mira", "And another thing! And ANOTHER thing!"], ["noor", "She breathes in here."]], [["noor", "There. Between two of her words."]]],
	"row": [[["mira", "You left without saying goodbye!"], ["noor", "I waved. You were talking."]], [["mira", "Four thousand messages, Noor!"], ["noor", "And a hundred and twelve."]]],
	"rope": [[["mira", "Remember the song? I'll sing!"], ["noor", "Please. I'd never know."]], [["mira", "Your turn to jump! Yours! The friend's!"]]],
	"inbox": [[["mira", "Did you get this one? And this one?"], ["noor", "All of them. Yes."]], [["mira", "It's only a short one! And a long one!"]]],
	"full": [[["noor", "It's full, Mira."]], [["noor", "No more room. Step back."]]],
	"turn": [[["mira", "We're doing so well! TOGETHER!"], ["noor", "Eyes front, Mira."]], [["noor", "Stop looking at me."], ["mira", "I can look and fight!"]]],
	"half": [[["mira", "She smiled! Did you see? She SMILED!"], ["noor", "I had an eyelash."]], [["mira", "Same time next week?"], ["noor", "Ask me when I'm facing you."]]],
	"last": [[["mira", "Noor! Do the thing!"], ["noor", "Which thing? Turn around!"]]],
	"dance": [[["mira", "They're dancing! Noor, look! Dancing!"], ["noor", "I can see dancing, Mira."]]],
	"down": [[["mira", "Too hard! We hit too hard!"], ["noor", "You did. I was gentle."]]],
	"pale": [[["mira", "They look awful! Noor, stop!"], ["noor", "You stop first."]]],
	"sat_mira": [[["mira", "I'm fine! Just sitting! For the first time ever!"], ["noor", "You made my sister sit down."]]],
	"sat_noor": [[["noor", "Enough. I'll watch."], ["mira", "Noor? ...Fine. FINE! I'm fine!"]]],
	"fine": [[["mira", "I'm fine! Look how fine! LOOK!"]], [["mira", "I can do this alone! I hate alone!"]]], "loud": [[["mira", "Can you feel it over there, Noor?"]], [["mira", "LOUDER! She has to feel the floor!"]]],
	# once they have found each other
	"h_door": [[["mira", "One, two..."], ["noor", "Three. I heard that."]], [["noor", "Ready when you stop talking."], ["mira", "So NEVER!"]]], "h_flood": [[["mira", "Too much?"], ["noor", "Yes. More."]]], "h_cut": [[["noor", "Talk, Mira. I'll wait for a gap."], ["mira", "There ISN'T one!"]]], "h_row": [[["mira", "Am I too loud?"], ["noor", "Yes. Don't stop."]]],
	"h_rope": [[["noor", "Sing it, then."], ["mira", "REALLY?!"]]], "h_inbox": [[["noor", "Message seven is about soup."], ["mira", "You LISTENED to it!"]], [["noor", "I'm at number 2,040."], ["mira", "The sneeze! That's the sneeze one!"]]], "h_turn": [[["mira", "You're smiling! I can hear it!"], ["noor", "That's not how it works."]]],
	"h_last": [[["noor", "On three, Mira."], ["mira", "YOU count! YOU!"]]], "h_sat_mira": [[["mira", "I'm tired! I can just SAY that now!"], ["noor", "Rest. I have this one."]]], "h_sat_noor": [[["noor", "I'll listen from here."], ["mira", "She'll LISTEN! From THERE!"]]], "h_fine": [[["mira", "I'm not fine! And that's FINE!"]]], "h_loud": [[["mira", "Too loud, Noor?"], ["noor", "The neighbours moved. Go on."]]], "h_half": [[["mira", "She laughed! Out LOUD!"], ["noor", "I heard it, too."]]],
	"enough": [[["noor", "Enough. Enough. Enough."]], [["noor", "She was only talking."]]], "back": [[["noor", "It's too quiet over there."]], [["noor", "Take it back. All of it."]]],
}

const PEACE := 75.0            # seconds from the second of them falling until the two have found each other
var end_t := 0.0
var since := 0.0; var fallen := -1      # host: how many of the two have fallen, and seconds without a boss since the last of them did. Never by the clock of one player: somebody else may be the host tomorrow

func step(dt: float) -> void: if end_t > 0.0: end_t -= dt; Sfx.duck = maxf(Sfx.duck, 2.4)      # nothing else matters for a moment. Sfx lets go of it by itself
func clear() -> void: end_t = 0.0; since = 0.0; fallen = -1
func heard(k: String) -> void:
	if k != END: return
	end_t = Story.secs(k) + 3.0; Game.later(Story.secs(k) + 1.4, func(): if Game.playing: Game.toast(Loc.t("Mira, for once, says nothing"), WHO.mira.c, "", Loc.t("Noor can hear that, too.")))
func busy(_who: String) -> bool: return int(Story.x("sis_d")) > 0      # they have found each other
func fell(b: Boss) -> void:
	if b.type != "sisters": return
	Story.put("sis_d", 2); var at := b.arena; Game.later(5.0, func(): if Story.on() and Net.is_host: _beside(Story.by(at, 3.0, 9.0), ""))

func tick() -> void:
	var v = Story.here.get("mira"); if is_instance_valid(v) and v.duel != "" and v.visible: Fx.beam(v.global_position + Vector3.UP * 3.0, v.global_position + Vector3.UP * 26.0, WHO.mira.c, 0.4, 0.7)      # so that you find them
	if not Net.is_host or is_instance_valid(Game.boss): return
	var m := Story.beaten("mira"); var n := Story.beaten("noor"); var d := int(Story.x("sis_d")); since += 0.5
	if fallen != int(m) + int(n): fallen = int(m) + int(n); since = 0.0
	if m and n:
		if d == 0 and since > PEACE and Story.calm(): _meet()
		elif d == 1 and Story.calm(12.0) and _lost_them(): _meet()
		return

func tell(op: String, _a: Array) -> void: if op == "row": Game.toast(Loc.t("Two people are arguing, not far from here"), WHO.sisters.c, "", Loc.t("One of them can be heard from here."))
func _beside(q: Vector3, boss: String) -> void: Story.visit("mira", q, boss); var p := q + Vector3(2.4, 0, 0.6); p.y = World.I.height(p.x, p.z, p.y); Story.visit("noor", p)
func _lost_them() -> bool:
	## They have gone on, or you have.
	var q = Story.page.get("near", {}).get("mira"); return not q is Array or str(q[3]) != "sisters" or Game.players().all(func(p): return Vector2(p.global_position.x - q[0], p.global_position.z - q[2]).length() > 300.0)
func _meet() -> void:
	## Between you and wherever you will go next, on ground that is flat enough to fight on.
	var p := Game.player.global_position; if Geo.where(p) > 0 or Enemies.I.in_town(p): return
	var a := Game.next_boss(); var to: Vector2 = (a.p - Vector2(p.x, p.z)).normalized() if not a.is_empty() else Vector2.from_angle(randf() * TAU)
	for i in 5:
		var u := to.rotated(randf_range(-0.8, 0.8)) * randf_range(50.0, 70.0); var q := Enemies.I._spot(p + Vector3(u.x, 0, u.y), 0.0, 14.0); if not q.is_finite() or not _flat(q): continue
		Story.put("sis_d", 1); _beside(q, "sisters"); Story.tell_all(id, "row"); return
static func _flat(q: Vector3) -> bool:
	for r in [9.0, 18.0]: for k in 8: var x: float = q.x + cos(k * TAU / 8.0) * r; var z: float = q.z + sin(k * TAU / 8.0) * r; var h := World.I.height(x, z, q.y); if absf(h - q.y) > r * 0.45 or World.I.sea(x, z, q.y) or Enemies.I.in_town(Vector3(x, h, z)): return false
	return true
