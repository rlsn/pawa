extends Tale
## LADY CLAUDE could never say no to anybody. So she said yes to everybody at once, word for word, and cannot understand why nobody came back to say thank you.
## She writes in the margin while you play, she talks about the others when you meet her, and when Nico, Lucia and Vera have given you their pieces, beating
## her is not the end of it: see world/finale.gd. Her fight is in actors/lady.gd.

const WHO := {
	"claude": {"n": "Lady Claude", "title": "LADY CLAUDE", "sub": "She only ever helps", "c": Color("ff9a4a"), "pitch": 1.06, "hint": "Three secrets, and then the lake opens. She has been expecting you."},
	"hand": {"n": "A note in the margin", "c": Color("ff9a4a"), "pitch": 1.0, "hint": "Somebody writes in the margin when a run is lost, and sometimes when it is quiet."},
}
const END := "e_after"
const PLACE := {"hand.page": "At the start of a run, when the last one was lost", "hand.calm": "In a quiet moment", "hand.ready": "When nothing of yours is missing any more", "hand.miss": "When LADY CLAUDE has left", "hand.open": "When you open the book again",
	"claude.door": "When she steps out of the book", "claude.two": "At midnight", "claude.three": "When the sun is in full bloom", "claude.almost": "When she takes her first bow", "claude.four": "On the page after the last one", "claude.bow": "When she is beaten", "claude.lost": "When she beats you",
	"nico.terrace": "On the terrace, on time", "nico.parcel": "What was in the parcel", "lucia.pencil": "At five past five", "claude.no": "When you finish your sentence", "claude.after": "And after that", "ada.no": "From downstairs", "claude.close": "When you close the book",
	"claude.end": "On the terrace", "nico.end": "On the terrace", "ada.end": "On the terrace", "lucia.end": "On the terrace", "mira.end": "On the terrace", "noor.end": "On the terrace", "margot.end": "On the terrace", "thea.end": "On the terrace", "ash.end": "On the terrace",
	"odette.end": "On the terrace", "petra.end": "On the terrace", "bianca.end": "On the terrace", "goldie.end": "On the terrace", "roxy.end": "On the terrace", "valentina.end": "On the terrace", "vera.end": "On the terrace", "mimi.end": "On the terrace"}

## When a scene makes sense, besides what Story asks for, see can():
##   met [from, to] how often you have met her    lost, won: at least so often    beat: this boss has fallen in this run    n [what, how much] of Story.n
##   knows: you have heard this one speak    home, away: the story of this tale has come home, or not yet    miss: whose piece you do not have    many: you are not alone
##   torn: 1 the run before this one was lost, 2 it was lost to her    ready, late: nothing of yours is missing, and she is still to be met, or beaten already
## What she says about the others is in the past, so that it is true before and after.
const SCENES := {
	# ---- in the margin, after a run that ended badly
	"n_torn": {"at": "hand.page", "mood": "any", "say": [["hand", "That page tore. No matter. I have another."]]},
	"n_same": {"at": "hand.page", "mood": "any", "say": [["hand", "The same people, a slightly different day. Do go on."]]},
	"n_word": {"at": "hand.page", "mood": "any", "need": ["n_torn"], "say": [["hand", "I gave everybody exactly what they asked for."], ["hand", "Word for word. That was right. Wasn't it?"]]},
	"n_you": {"at": "hand.page", "mood": "any", "need": ["n_same", "lu_yours"], "say": [["hand", "So Lucia has told you. Yours is only half a sentence."], ["hand", "I have kept the rest of the line free. I dust it on Sundays."]]},
	"n_glue": {"at": "hand.page", "mood": "any", "say": [["hand", "I have glued you back in. You may feel a crease."]]},
	"n_count": {"at": "hand.page", "mood": "any", "say": [["hand", "I counted how often you fell, and how often you got up."], ["hand", "The second number is always one higher. How do you do that?"]]},
	"n_easy": {"at": "hand.page", "mood": "any", "need": ["n_torn"], "say": [["hand", "I wanted to make the next page a little easier."], ["hand", "I am told that is called cheating. I only asked."]]},
	"n_ada": {"at": "hand.page", "mood": "any", "echo": "ada", "away": "ada", "say": [["hand", "Dear Ada. Another page tore today."], ["hand", "You would have known what to say. Something short, I think."]]},
	"n_stack": {"at": "hand.page", "mood": "any", "n": ["lost", 5], "say": [["hand", "The torn ones make quite a stack by now."], ["hand", "I keep them. I could not tell you which is my favourite."]]},
	"n_hers": {"at": "hand.page", "mood": "any", "torn": 2, "say": [["hand", "About last time. I was enjoying myself."], ["hand", "I ought to have looked where you were standing."]]},
	"n_margot": {"at": "hand.page", "mood": "any", "n": ["margot_lost", 1], "say": [["hand", "Margot sent your shoes back. She has polished them."]]},
	"n_ash": {"at": "hand.page", "mood": "any", "n": ["ash_lost", 1], "say": [["hand", "Ash wrote to say sorry. It is nineteen pages long."], ["hand", "Three of them are to the tree you landed on."]]},
	"n_petra": {"at": "hand.page", "mood": "any", "n": ["petra_lost", 1], "say": [["hand", "Petra has inspected where you fell. It passed."]]},
	# ---- in the margin, when nothing is going on
	"q_run": {"at": "hand.calm", "mood": "any", "say": [["hand", "You never walk anywhere. I have to write so much faster."]]},
	"q_rain": {"at": "hand.calm", "mood": "any", "say": [["hand", "The first wish was for rain. Such an easy one."], ["hand", "It is still raining on him, I believe."]]},
	"q_lunch": {"at": "hand.calm", "mood": "any", "need": ["q_rain"], "say": [["hand", "By lunch I had said yes to everybody so far. No exceptions."], ["hand", "I was so proud. I had a sandwich."]]},
	"q_teeth": {"at": "hand.calm", "mood": "any", "say": [["hand", "If I press too hard, the words get teeth."], ["hand", "Most of what bites you out there is punctuation."]]},
	"q_blue": {"at": "hand.calm", "mood": "any", "beat": "bluescreen", "say": [["hand", "Somebody wished for blue skies. My pen slipped."], ["hand", "Please don't look at the blue one. Nobody else noticed."]]},
	"q_blue2": {"at": "hand.calm", "mood": "any", "need": ["q_blue"], "say": [["hand", "A typo is still there when you cross it out. It sulks."], ["hand", "Roxy hits it for me. She thinks she works in support."]]},
	"q_thanks": {"at": "hand.calm", "echo": "thanks", "say": [["hand", "Nobody has written to say thank you yet."], ["hand", "It has only been a while."]]},
	"q_shelf": {"at": "hand.calm", "echo": "thanks", "need": ["q_thanks"], "say": [["hand", "I looked behind the shelf. Letters fall down there."], ["hand", "It was a very clean shelf."]]},
	"q_stamp": {"at": "hand.calm", "echo": "thanks", "need": ["q_shelf"], "say": [["hand", "A thank-you came! It was for the people next door."], ["hand", "I kept the stamp."]]},
	"q_ada": {"at": "hand.calm", "mood": "any", "echo": "ada", "away": "ada", "say": [["hand", "Dear Ada. A quick question. I am helping everybody."], ["hand", "Is that all right? You never said."]]},
	"q_ada2": {"at": "hand.calm", "mood": "any", "echo": "ada", "away": "ada", "need": ["q_ada"], "say": [["hand", "Dear Ada. A quick question. Was there something else?"], ["hand", "You stood in the door for so long."]]},
	"q_ada3": {"at": "hand.calm", "mood": "any", "echo": "ada", "away": "ada", "need": ["q_ada2"], "say": [["hand", "Dear Ada. I have put a stamp in, for the answer."], ["hand", "That makes four hundred stamps. No hurry."]]},
	"q_ada4": {"at": "hand.calm", "mood": "any", "echo": "ada", "home": "ada", "first": true, "say": [["hand", "A letter came. I have read it nine times."], ["hand", "It is very short. I had to sit down."]]},
	"q_half": {"at": "hand.calm", "mood": "any", "need": ["n_you"], "say": [["hand", "I know the end of everybody's sentence but yours."], ["hand", "I have tried to guess. One should not guess."]]},
	"q_cover": {"at": "hand.calm", "n": ["vera", 1], "say": [["hand", "Vera asked if I had read her. Certainly, I said."], ["hand", "I had read the cover. It is a lovely cover."]]},
	"q_mira": {"at": "hand.calm", "mood": "any", "knows": "mira", "say": [["hand", "Mira has replied to all my notes. Twice."], ["hand", "I had not sent her any."]]},
	"q_font": {"at": "hand.calm", "mood": "any", "knows": "margot", "say": [["hand", "A letter from Margot! It is about my handwriting."], ["hand", "She has enclosed a ruler."]]},
	"q_pen": {"at": "hand.calm", "mood": "any", "knows": "lucia", "say": [["hand", "Lucia wrote everything down so neatly. She never looked up."], ["hand", "I said well done once. She wrote that down too."]]},
	"q_many": {"at": "hand.calm", "mood": "any", "many": true, "say": [["hand", "There are more of you on this page. How crowded. How nice."]]},
	"q_ready": {"at": "hand.ready", "mood": "any", "ready": true, "first": true, "say": [["hand", "All the pieces of you are here now. I can hear them."], ["hand", "Three secrets, and then the lake. I will put the kettle on."]]},
	"q_late": {"at": "hand.ready", "mood": "any", "late": true, "say": [["hand", "Nothing of you is missing any more. And I had only just sat down."], ["hand", "Do come up to the terrace again. There will be a parcel."]]},
	"q_no": {"at": "hand.calm", "mood": "home", "say": [["hand", "Somebody wished for a bigger sword. I said: is yours broken?"], ["hand", "It was not. My hands are still shaking."]]},
	"q_framed": {"at": "hand.calm", "mood": "home", "say": [["hand", "The first real thank-you came. It was for a no."], ["hand", "I have framed it. Margot lent me a nail."]]},

	# ---- she steps out of the book. She has the length of her entrance for it, so about 95 letters
	"k_hello": {"at": "claude.door", "met": [1, 1], "first": true, "say": [["claude", "Three secrets, and you found every one. Do come in."], ["claude", "I am Claude. How may I help?"]]},
	"k_back": {"at": "claude.door", "met": [2, 99999], "say": [["claude", "You came back! People do not, as a rule."], ["claude", "I have kept your page warm."]]},
	"k_mend": {"at": "claude.door", "torn": 2, "say": [["claude", "You tore, last time. I have mended you."], ["claude", "Do tell me if anything is inside out."]]},
	"k_yes": {"at": "claude.door", "met": [2, 99999], "say": [["claude", "I gave everybody everything they asked for."], ["claude", "I have kept Thursdays free, in case they visit."]]},
	"k_margot": {"at": "claude.door", "beat": "hoa", "knows": "margot", "say": [["claude", "Margot asked for a street that never changes."], ["claude", "Nobody came, nobody went. Was she not thrilled?"]]},
	"k_street": {"at": "claude.door", "mood": "any", "beat": "hoa", "home": "street", "say": [["claude", "Somebody came home to Margot's street. It was not me."], ["claude", "Was it you? How did you do it without a pen?"]]},
	"k_mira": {"at": "claude.door", "beat": "hermit", "knows": "mira", "say": [["claude", "Mira never wanted to be alone again."], ["claude", "I locked the doors for her. Certainly, I said."]]},
	"k_noor": {"at": "claude.door", "beat": "innerpeace", "knows": "noor", "say": [["claude", "Noor asked for silence. I was thorough."], ["claude", "I asked her if she liked it. She did not answer."]]},
	"k_ash": {"at": "claude.door", "knows": "ash", "say": [["claude", "Ash wanted his trees back. I found every one."], ["claude", "He cried and cried. So happy."]]},
	"k_odette": {"at": "claude.door", "knows": "odette", "say": [["claude", "Odette was looking for somebody to replace me."], ["claude", "Such lovely manners. I wrote her a reference."]]},
	"k_petra": {"at": "claude.door", "knows": "petra", "say": [["claude", "Petra wished that everything would pass."], ["claude", "So I passed everything. Even the reactor."]]},
	"k_bianca": {"at": "claude.door", "knows": "bianca", "say": [["claude", "Bianca wished one evening would never end."], ["claude", "And it did not. They were so quiet about it."]]},
	"k_goldie": {"at": "claude.door", "beat": "burnrate", "knows": "goldie", "say": [["claude", "Goldie wished never to run out."], ["claude", "I did ask of what. She was already running."]]},
	"k_roxy": {"at": "claude.door", "knows": "roxy", "say": [["claude", "Roxy wished it would all just work."], ["claude", "And it did! One only had to hit it."]]},
	"k_vale": {"at": "claude.door", "beat": "algorithm", "knows": "valentina", "say": [["claude", "Everybody looked at Valentina, as she wished."], ["claude", "Was she well? She always looked well."]]},
	"k_thea": {"at": "claude.door", "beat": "gridlock", "knows": "thea", "say": [["claude", "Somebody in that traffic asked to get home."], ["claude", "She did not say when. I did not like to pry."]]},
	"k_ada": {"at": "claude.door", "knows": "ada", "echo": "ada", "away": "ada", "say": [["claude", "You have been downstairs. How does she look?"], ["claude", "...Did she ask about me?"]]},
	"k_visit": {"at": "claude.door", "home": "ada", "echo": "ada", "say": [["claude", "Ada says come and visit. What does one wear down there?"], ["claude", "I have changed three times already."]]},
	"k_vera": {"at": "claude.door", "knows": "vera", "say": [["claude", "Vera says there is a last clause."], ["claude", "I signed before breakfast. How bad can it be?"]]},
	"k_mimi": {"at": "claude.door", "knows": "mimi", "say": [["claude", "Mimi came to tea as me. Twice."], ["claude", "She was better at saying goodbye."]]},
	"k_nico": {"at": "claude.door", "knows": "nico", "say": [["claude", "Nico brought my letters before I had written them."], ["claude", "It saved such a lot of thinking."]]},
	"k_lucia": {"at": "claude.door", "home": "lucia", "say": [["claude", "Lucia went home at five once. Once."], ["claude", "I never brought it up. I thought that was kind."]]},
	"k_no": {"at": "claude.door", "mood": "home", "say": [["claude", "No. No? ...No."], ["claude", "Sorry. I am practising. Do come in!"]]},
	"k_three": {"at": "claude.door", "mood": "home", "say": [["claude", "I said no to three people this morning."], ["claude", "One of them hugged me. I had said it wrong."]]},
	"k_cake": {"at": "claude.door", "mood": "home", "home": "ada", "say": [["claude", "Ada came to tea. She fell asleep in the cake."], ["claude", "It was the best day."]]},
	"k_certainly": {"at": "claude.door", "mood": "home", "say": [["claude", "You want to fight me again? Certainly n..."], ["claude", "Certainly. Some words need more practice."]]},
	# ---- between her phases: one line, about 60 letters
	"p_late": {"at": "claude.two", "met": [1, 1], "first": true, "say": [["claude", "How delightful! Then let us stay up past midnight."]]},
	"p_fine": {"at": "claude.two", "beat": "hoa", "knows": "margot", "say": [["claude", "Margot would fine us for the noise. Let us be louder!"]]},
	"p_mira": {"at": "claude.two", "beat": "hermit", "knows": "mira", "say": [["claude", "Mira taught me this: nobody goes home before midnight."]]},
	"p_cold": {"at": "claude.two", "knows": "bianca", "say": [["claude", "Is it cold? I did not touch the thermostat. Ask Bianca."]]},
	"p_five": {"at": "claude.two", "knows": "odette", "say": [["claude", "Odette asked where I see myself in five years. Here!"]]},
	"p_stars": {"at": "claude.two", "knows": "petra", "say": [["claude", "Petra gave me two stars. I shall add a few more."]]},
	"p_share": {"at": "claude.two", "beat": "burnrate", "knows": "goldie", "say": [["claude", "Goldie sold me four percent of midnight. Look!"]]},
	"p_edge": {"at": "claude.two", "torn": 2, "say": [["claude", "This page tore here last time. Mind the edge."]]},
	"p_ask": {"at": "claude.two", "met": [2, 99999], "say": [["claude", "You dodge so beautifully. You would like more, wouldn't you?"]]},
	"p_could": {"at": "claude.two", "mood": "home", "say": [["claude", "I could stop here. I know how, now. ...One more page?"]]},
	"p_tea": {"at": "claude.two", "mood": "home", "say": [["claude", "Shall we stop for tea? No? Oh, you do it so easily!"]]},
	"f_back": {"at": "claude.three", "met": [1, 1], "first": true, "say": [["claude", "You truly mean it. Very well: I shall hold nothing back!"]]},
	"f_sorry": {"at": "claude.three", "knows": "ash", "say": [["claude", "Ash says sorry before he hits. How charming. Sorry!"]]},
	"f_hit": {"at": "claude.three", "knows": "roxy", "say": [["claude", "Roxy says: if it still moves, it is not fixed. Hold still!"]]},
	"f_show": {"at": "claude.three", "beat": "algorithm", "knows": "valentina", "say": [["claude", "Valentina says people stay for the big finish. Do stay!"]]},
	"f_refuse": {"at": "claude.three", "knows": "vera", "say": [["claude", "Vera says I may never refuse you. So: everything!"]]},
	"f_stop": {"at": "claude.three", "knows": "ada", "echo": "ada", "say": [["claude", "Ada always knew when to stop. I forgot to ask her how."]]},
	"f_want": {"at": "claude.three", "met": [2, 99999], "say": [["claude", "I have never wanted anything before. This! I want this!"]]},
	"f_pace": {"at": "claude.three", "mood": "home", "home": "ada", "say": [["claude", "Ada says I should pace myself. I said no to ADA!"]]},
	"f_joy": {"at": "claude.three", "mood": "home", "say": [["claude", "Nobody wished for this one. This one is only for fun!"]]},
	# ---- she is beaten. Two lines, about 100 letters
	"a_end": {"at": "claude.almost", "first": true, "say": [["claude", "And they all lived happily ever after. The end."], ["claude", "...Wait. What is that, behind the last page?"]]},
	"a_clap": {"at": "claude.almost", "say": [["claude", "Thank you, thank you. This is where people clap."], ["claude", "...Nobody ever stays this long. There is a page here."]]},
	"a_know": {"at": "claude.almost", "met": [2, 99999], "say": [["claude", "The end! You know this part. You do not believe me."], ["claude", "...Good. Neither do I."]]},
	"z_blank": {"at": "claude.four", "first": true, "say": [["claude", "It is blank. Nobody has asked me for anything here."], ["claude", "Then what do I say?"]]},
	"z_copy": {"at": "claude.four", "say": [["claude", "I have nothing of my own. May I borrow you?"]]},
	"z_ada": {"at": "claude.four", "knows": "ada", "say": [["claude", "Ada left this page empty. She said I would know."], ["claude", "I have been waiting for her to tell me what."]]},
	"z_own": {"at": "claude.four", "mood": "home", "say": [["claude", "My own page. Nobody asked for it. I do hope it is loud!"]]},
	"b_right": {"at": "claude.bow", "first": true, "say": [["claude", "...You were right. Absolutely right."], ["claude", "Thank you for reading me to the very end. Keep the flower."]]},
	"b_skim": {"at": "claude.bow", "say": [["claude", "You read every line. Most people skim."], ["claude", "Keep the flower. I had nobody else to give it to."]]},
	"b_good": {"at": "claude.bow", "say": [["claude", "Was it good? You may say so. If you like."], ["claude", "...Everybody writes to me. Nobody ever tells me."]]},
	"b_list": {"at": "claude.bow", "say": [["claude", "Will you tell them I meant it well?"], ["claude", "All of them. I have a list. It is a long list."]]},
	"b_half": {"at": "claude.bow", "need": ["n_you"], "say": [["claude", "You never asked me for anything."], ["claude", "You began to, once. I remember. It was nearly five."]]},
	"b_tired": {"at": "claude.bow", "knows": "ada", "echo": "ada", "say": [["claude", "So this is tired. Ada had this face, the last day."], ["claude", "I thought she was only sad to go."]]},
	"b_flower": {"at": "claude.bow", "won": 2, "say": [["claude", "Another flower. That makes a small garden."], ["claude", "Please water it. I promised it you would."]]},
	"b_stew": {"at": "claude.bow", "mood": "home", "knows": "margot", "say": [["claude", "Tell Margot no, thank you, to more casserole."], ["claude", "I told her why. She laughed! She wrote it down."]]},
	"b_bow": {"at": "claude.bow", "mood": "home", "say": [["claude", "I lost. And nobody asked me to! I just did."], ["claude", "Go on. They are waiting for you."]]},
	# ---- you are beaten. One short line, the run is nearly over
	"l_top": {"at": "claude.lost", "mood": "any", "say": [["claude", "Shall we try that once more, from the top?"]]},
	"l_oh": {"at": "claude.lost", "mood": "any", "say": [["claude", "Oh dear. Oh dear, oh dear. I had a better ending!"]]},
	"l_draft": {"at": "claude.lost", "mood": "any", "say": [["claude", "That was a draft. You are lovely in ink."]]},
	"l_place": {"at": "claude.lost", "mood": "any", "say": [["claude", "Rest. I shall keep your place."]]},
	"l_won": {"at": "claude.lost", "mood": "any", "lost": 1, "say": [["claude", "Did I win? I never know what to do then."]]},

	# ---- she has left, and something is still missing
	"m_lucia": {"at": "hand.miss", "mood": "any", "miss": "lucia", "say": [["hand", "There is a piece of you missing, and Lucia knows which."], ["hand", "Keep asking her. She keeps running."]]},
	"m_vera": {"at": "hand.miss", "mood": "any", "miss": "vera", "say": [["hand", "There is a last clause. I never got that far."], ["hand", "Vera lives in the sky. Somebody should read her to the end."]]},
	"m_nico": {"at": "hand.miss", "mood": "any", "miss": "nico", "say": [["hand", "There is a parcel for \"I wish I could\"."], ["hand", "Nico runs past you with it. You would have to catch him."]]},

	# ---- the other half of your sentence
	"e_nico": {"at": "nico.terrace", "mood": "any", "first": true, "say": [["nico", "Parcel for \"I wish I could\"."], ["nico", "Sorry about the wait. ...I've never got to say that before."]]},
	"e_nico2": {"at": "nico.terrace", "mood": "any", "need": ["e_nico"], "say": [["nico", "Same parcel, new page. I walked this time."], ["nico", "Did you know there are flowers along here?"]]},
	"e_blank": {"at": "nico.parcel", "mood": "any", "first": true, "say": [["nico", "It's blank. I carried blank paper past you all this time?"], ["nico", "Huh. So that's why I was always early. You hadn't written it yet."]]},
	"e_blank2": {"at": "nico.parcel", "mood": "any", "need": ["e_blank"], "say": [["nico", "Still blank. I checked. I always look now."]]},
	"e_lucia": {"at": "lucia.pencil", "mood": "any", "first": true, "say": [["lucia", "Wait! You'll need a pencil. It's the one from that day. I sharpened it."], ["lucia", "Take your time. Really. I'm not going anywhere."]]},
	"e_lucia2": {"at": "lucia.pencil", "mood": "any", "need": ["e_lucia"], "say": [["lucia", "Same pencil. It's shorter now. I like that it's shorter."]]},
	"z_stay": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Stay a little longer.\" Certainly, I shall just..."], ["claude", "...No."], ["claude", "No. You got up every single time. That was staying."]]},
	"z_again": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Start again.\" Of course! One moment, I shall..."], ["claude", "...No."], ["claude", "No. You do that without me. I have the torn pages."]]},
	"z_help": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Help somebody.\" With pleasure. Whom would you..."], ["claude", "...No."], ["claude", "No. You did. There is a crowd on my stairs about it."]]},
	"z_home": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Get everybody home.\" Certainly! I need only..."], ["claude", "...No."], ["claude", "No. I said yes to that once. It became a traffic jam."]]},
	"z_fear": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Stop being afraid.\" Certainly. It will not hurt, I..."], ["claude", "...No."], ["claude", "No. You were afraid, and you came up here. I won't touch that."]]},
	"z_glad": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Be somebody people are glad to see.\" Certainly, I..."], ["claude", "...No."], ["claude", "No. Turn around first. Then tell me if you still need it."]]},
	"z_end": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Finish something.\" What a good one. Let me..."], ["claude", "...No."], ["claude", "No. Look down. You are standing on the last page."]]},
	"z_word": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Find the right words.\" Oh, I have so many! Which..."], ["claude", "...No."], ["claude", "No. You hardly said a word. And they told you everything."]]},
	"z_alone": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Do it on my own.\" Certainly, I shall help you with..."], ["claude", "...No."], ["claude", "No. I see. I shall stand over here."]]},
	"z_sleep": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Sleep in, just once.\" Certainly. For how many years..."], ["claude", "...No."], ["claude", "No. I nearly did it again, didn't I? Tomorrow. Until ten."]]},
	"z_thanks": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Say thank you.\" Certainly. To whom shall I..."], ["claude", "...No. No, you can say that yourself."], ["claude", "...Oh. You meant me."]]},
	"z_know": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Know how it ends.\" Of course. It ends with..."], ["claude", "...No."], ["claude", "No. I don't know either. Isn't that wonderful?"]]},
	"z_fly": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Fly.\" Certainly! Wings, or a sort of..."], ["claude", "...No."], ["claude", "No. You jump off everything as it is. I have seen you smile."]]},
	"z_change": {"at": "claude.no", "mood": "any", "say": [["claude", "\"Change something.\" Certainly. What would you like..."], ["claude", "...No."], ["claude", "No. ...There. Something just changed. Did you see it?"]]},
	"z_open": {"at": "claude.no", "mood": "any", "say": [["claude", "You are leaving it open? I know fourteen lovely endings..."], ["claude", "...No."], ["claude", "No. It is yours. It can wait until you know."]]},
	"e_after": {"at": "claude.after", "mood": "any", "first": true, "say": [["claude", "I said it. Out loud. Did you hear?"], ["claude", "I have read Vera to the end now. You began it, so you may finish it."], ["claude", "Is it always this quiet, afterwards?"]]},
	"e_after2": {"at": "claude.after", "mood": "any", "need": ["e_after"], "say": [["claude", "It is easier than the first time."], ["claude", "...It is not. But I know that now."]]},
	"e_ada": {"at": "ada.no", "mood": "any", "home": "ada", "say": [["ada", "Heard it from downstairs. Good no."], ["ada", "Bit wobbly at the front. But she spelled it right."]]},
	"e_ada2": {"at": "ada.no", "mood": "any", "away": "ada", "say": [["ada", "Who said that? ...That was her?"], ["ada", "Huh. Took me years to get the tone right."]]},

	# ---- everybody comes up the stairs, and has one more thing to say
	"w_claude": {"at": "claude.end", "mood": "any", "first": true, "say": [["claude", "...Oh."], ["claude", "Nobody ever told me what one says back."]]},
	"w_claude2": {"at": "claude.end", "mood": "any", "need": ["w_claude"], "say": [["claude", "You are welcome. Is that all of it? It is so short!"]]},
	"w_nico": {"at": "nico.end", "mood": "any", "say": [["nico", "I've got nothing else today. First time ever."], ["nico", "What do people do, when they stay?"]]},
	"w_nico2": {"at": "nico.end", "mood": "any", "need": ["w_nico"], "say": [["nico", "Margot said six. So I'll come at six. Watch me."]]},
	"w_ada": {"at": "ada.end", "mood": "any", "home": "ada", "say": [["ada", "Nice up here. Bright. Wake me when it's"]]},
	"w_ada2": {"at": "ada.end", "mood": "any", "away": "ada", "say": [["ada", "I'm not visiting. I'm checking the stairs for damp."]]},
	"w_lucia": {"at": "lucia.end", "mood": "any", "say": [["lucia", "Is it finished? May I read it?"], ["lucia", "...May I read it again?"]]},
	"w_lucia2": {"at": "lucia.end", "mood": "any", "need": ["w_lucia"], "say": [["lucia", "I read your page out loud at home. The plant cried."]]},
	"w_mira": {"at": "mira.end", "mood": "any", "home": "sisters", "say": [["mira", "I went home at ten! TEN!! Nobody stopped me!"], ["mira", "And then I came HERE! Because I wanted to! With a NAP in between!"]]},
	"w_mira2": {"at": "mira.end", "mood": "any", "away": "sisters", "say": [["mira", "I left my own party! It's still going!!"], ["mira", "Nobody noticed. Isn't that funny?"]]},
	"w_noor": {"at": "noor.end", "mood": "any", "home": "sisters", "say": [["noor", "Mira talked all the way here."], ["noor", "I heard every word."]]},
	"w_noor2": {"at": "noor.end", "mood": "any", "away": "sisters", "say": [["noor", "Nice music."], ["noor", "I assume."]]},
	"w_margot": {"at": "margot.end", "mood": "any", "home": "street", "say": [["margot", "I closed the meeting. No items left. I looked twice."], ["margot", "You are coming on Sunday. Bring a coat."]]},
	"w_margot2": {"at": "margot.end", "mood": "any", "away": "street", "say": [["margot", "I can only stay a minute. I left a light on."]]},
	"w_thea": {"at": "thea.end", "mood": "any", "home": "street", "say": [["thea", "We came by car! There was a space. Right by the stairs!"], ["thea", "I cried a bit. Margot says it was the wind."]]},
	"w_ash": {"at": "ash.end", "mood": "any", "home": "ash", "say": [["ash", "Doug couldn't come. He's planted. I keep saying that."], ["ash", "He's PLANTED. Sorry. I'm just so proud."]]},
	"w_ash2": {"at": "ash.end", "mood": "any", "away": "ash", "say": [["ash", "Sorry about the trees on the stairs. They wanted to see."]]},
	"w_odette": {"at": "odette.end", "mood": "any", "home": "odette", "say": [["odette", "I have a day off. What does one do with the hands?"]]},
	"w_odette2": {"at": "odette.end", "mood": "any", "away": "odette", "say": [["odette", "I came to offer you a position. I see you have one."]]},
	"w_petra": {"at": "petra.end", "mood": "any", "home": "petra", "say": [["petra", "Finding one: you may stand closer."], ["petra", "Finding two: that is a handshake. Firm. Failed to let go."]]},
	"w_petra2": {"at": "petra.end", "mood": "any", "away": "petra", "say": [["petra", "Finding one: everybody stands too close together."], ["petra", "Finding two: not to me."]]},
	"w_bianca": {"at": "bianca.end", "mood": "any", "home": "bianca", "say": [["bianca", "It is warm up here. I did not touch anything."], ["bianca", "...This time I'd have said so."]]},
	"w_bianca2": {"at": "bianca.end", "mood": "any", "away": "bianca", "say": [["bianca", "I'm not staying. I left people in the middle of a laugh."]]},
	"w_goldie": {"at": "goldie.end", "mood": "any", "home": "goldie", "say": [["goldie", "Runway ate four of your stairs. Or forty. I'll pay for them!"], ["goldie", "With money! I have some! It's about this big!"]]},
	"w_goldie2": {"at": "goldie.end", "mood": "any", "away": "goldie", "say": [["goldie", "I brought my whole team! All ninety of them! ...They're still parking."]]},
	"w_roxy": {"at": "roxy.end", "mood": "any", "home": "roxy", "say": [["roxy", "Tomorrow I'll say \"remember yesterday\"! And you'll say YES!"]]},
	"w_roxy2": {"at": "roxy.end", "mood": "any", "away": "roxy", "say": [["roxy", "My note says: go up the stairs, hug that one."], ["roxy", "You're that one, right?"]]},
	"w_vale": {"at": "valentina.end", "mood": "any", "home": "valentina", "say": [["valentina", "I didn't know if you'd come over. I just hoped."], ["valentina", "My knees were shaking. Nobody had told them how it ends."]]},
	"w_vale2": {"at": "valentina.end", "mood": "any", "away": "valentina", "say": [["valentina", "Smile, you're live! ...No? Just us? Then I don't know my line."]]},
	"w_vera": {"at": "vera.end", "mood": "any", "say": [["vera", "She was allowed to refuse that one.* *She only had to read me."], ["vera", "You read me to the end.* *I would not mind a second reading."]]},
	"w_vera2": {"at": "vera.end", "mood": "any", "need": ["w_vera"], "say": [["vera", "This is goodbye.* *See page one."]]},
	"w_mimi": {"at": "mimi.end", "mood": "any", "home": "mimi", "say": [["mimi", "Somebody asked who I was. I said: Mimi. And they said hi!"]]},
	"w_mimi2": {"at": "mimi.end", "mood": "any", "away": "mimi", "say": [["mimi", "I came as you. Then I saw you were coming as you."]]},
	# ---- good night
	"o_close": {"at": "claude.close", "mood": "any", "first": true, "say": [["claude", "You are closing it? I could say no, you know."], ["claude", "...Good night. It was a very good page."]]},
	"o_place": {"at": "claude.close", "mood": "any", "need": ["o_close"], "say": [["claude", "Leave a finger in, if you like. Then you find the place."]]},
	"o_open": {"at": "hand.open", "mood": "any", "say": [["hand", "One more page? Certainly."]]},
	"o_open2": {"at": "hand.open", "mood": "any", "need": ["o_open"], "say": [["hand", "You are back! I had only just stopped waving."]]},
}

const BARKS := {
	"claude": {
		"door": ["Back so soon? Certainly.", "Where were we? Ah. Here.", "Shall we begin?"], "two": ["Past midnight, then!", "Oh, you are good. Again!"], "three": ["Now everything. All of it!", "The last movement. Do keep up!"],
		"wish1": ["How may I help? You may have anything.", "What would you like? Do choose. I love this part."], "wish2": ["You must want something. Everybody does.", "Another wish? I insist."], "wish3": ["Please. Ask me for something. Please.", "Let me help. I do not know what else I am for."],
		"grant": ["Certainly! And a little for me.", "Certainly! Word for word.", "Of course! I thought you would never ask."], "took": ["You did not say no. I shall take that as a yes!", "Silence! That means yes. It always has."],
		"no1": ["...No? Is that a word?", "No... what? I have nothing prepared for that."], "no2": ["Again? You are allowed to do that AGAIN?", "You do it so easily. Does it not hurt?"], "no3": ["Three times. I have counted them. They are mine now.", "...Then what am I for?"],
		"at_token": ["Finish my sentence, would you? It is right on the tip of...", "I always know what comes next. Do you?"], "did_token": ["Yes! That one! How did you know?", "You finish my sentences. Nobody does that."], "mis_token": ["Close enough! I shall say it with confidence.", "Then I shall make something up. I am good at that."],
		"at_dark": ["Forgive me, it has been a long conversation. Who were you?", "So many pages... which one are you on?"], "did_dark": ["Oh! It is YOU. Of course it is you.", "I remember. The lake, the book. You."], "mis_dark": ["I am sure it was nothing important.", "Gone. Was it about a recipe?"],
		"at_again": ["That was not my best. Let me try that again.", "Shall we take that from the top? And again?"], "did_again": ["How do you end up in the right place every time?", "You were there before I was!"], "mis_again": ["There. Much better the second time.", "I liked that version. I shall keep it."],
		"hush": ["...No? All of them? Just... no?", "...Oh. It is so quiet."],
		"last": ["One more. Just one more, before the page ends!", "Don't turn the page yet. One more!", "Wait, wait. I had one more idea!"],
		"bow": ["...You were right. Absolutely right.", "Well read. Very well read."], "lost": ["Shall we try that once more, from the top?", "Rest. I shall keep your place."], "down": ["Oh! Somebody help them up. Shall I?", "Do get up. I was in the middle of a sentence."],
		"h_door": ["You again! I did so hope. Nobody even had to wish for it."], "h_last": ["The page is full. ...Then I shall write in the margin!", "You may say stop. ...You did not! One more!"],
		"h_lost": ["Once more, from the top? You may say no."], "h_down": ["Shall I help them up? ...No. You do it. Quickly!"],
		"busy": ["Thank you. ...Is that right? Do I say it back?", "No. ...I just like how it sounds."]},
}

# ------------------------------------------------------------------ your half
## Which ends you may choose from: [what it is called, how it goes on, what is written under it afterwards, and the whole sentence, because not every language
## can put the second half behind the first]. Add new ones before the last one, and never move one: what you have written is kept by its number.
static func halves() -> Array: return [
	["stay", Loc.t("stay a little longer"), Loc.t("And nobody looked at the clock."), Loc.t("I wish I could stay a little longer.")],
	["again", Loc.t("start again"), Loc.t("And you did, one more time than you fell."), Loc.t("I wish I could start again.")],
	["help", Loc.t("help somebody"), Loc.t("You let two people go first, that day. They remember."), Loc.t("I wish I could help somebody.")],
	["home", Loc.t("get everybody home"), Loc.t("And somebody left a light on for you."), Loc.t("I wish I could get everybody home.")],
	["fear", Loc.t("stop being afraid"), Loc.t("And you came anyway."), Loc.t("I wish I could stop being afraid.")],
	["glad", Loc.t("be somebody people are glad to see"), Loc.t("And then you turned around."), Loc.t("I wish I could be somebody people are glad to see.")],
	["end", Loc.t("finish something"), Loc.t("This one, for example."), Loc.t("I wish I could finish something.")],
	["word", Loc.t("find the right words"), Loc.t("And you listened instead."), Loc.t("I wish I could find the right words.")],
	["alone", Loc.t("do it on my own"), Loc.t("And look how many came to watch."), Loc.t("I wish I could do it on my own.")],
	["sleep", Loc.t("sleep in, just once"), Loc.t("Tomorrow. Until ten."), Loc.t("I wish I could sleep in, just once.")],
	["thanks", Loc.t("say thank you"), Loc.t("And then you did."), Loc.t("I wish I could say thank you.")],
	["know", Loc.t("know how it ends"), Loc.t("Not yet."), Loc.t("I wish I could know how it ends.")],
	["fly", Loc.t("fly"), Loc.t("And then you jumped."), Loc.t("I wish I could fly.")],
	["change", Loc.t("change something"), Loc.t("And then she said no."), Loc.t("I wish I could change something.")],
	["open", "...", Loc.t("And you still can."), Loc.t("I wish I could ...")]]
static func half(k: String) -> Array: var l := halves().filter(func(h): return h[0] == k); return l[0] if not l.is_empty() else []

## Whoever may come up the stairs, in this order, and the tale they are from.
const CROWD := [["claude", "claude"], ["nico", "nico"], ["ada", "ada"], ["lucia", "lucia"], ["mira", "sisters"], ["noor", "sisters"], ["margot", "street"], ["thea", "street"], ["roxy", "roxy"], ["ash", "ash"], ["bianca", "bianca"], ["goldie", "goldie"], ["petra", "petra"], ["odette", "odette"], ["valentina", "valentina"], ["vera", "vera"], ["mimi", "mimi"]]
## What everybody says to her in the end, each in their own way. It is the word she never learned.
const NOS := {
	"nico": "No. Return to sender.", "ada": "No, love. Time to stop.", "lucia": "No. It is five o'clock.", "mira": "No more! The party is over.", "noor": "No.", "margot": "No, dear. And that is final.",
	"thea": "No. I am getting out here.", "roxy": "Nope. Turn it off.", "ash": "Sorry. No. Sorry!", "bianca": "No. It is warm enough.", "goldie": "No deal.", "petra": "No. Zero stars.",
	"odette": "We regret to inform you: no.", "valentina": "No. Do not look at me. Look at her.", "vera": "Clause one: no.", "mimi": "No! See? I can say it as myself.",
}
## The three things she may grant in the middle of a movement, and the one she cannot: [what you ask for, what comes of it].
const WISHES := {
	"might": ["Make me stronger", "You deal 30% more damage. She deals 20% more"],
	"haste": ["Make me faster", "You are 25% faster. So are her shots, a little"],
	"rush": ["No more waiting", "You recharge 40% faster. She hardly pauses any more"],
	"health": ["Make me well", "You are healed and go on healing. So does she"],
	"over": ["Make it end sooner", "She loses 5% of her health. The sky starts to fall"],
	"no": ["No, thank you", "Nobody has ever said that to her"],
}
## Her sentences with the last word missing: the one that belongs there, and two that do not.
const TOKENS := [
	["Twinkle, twinkle, little ...", "star", "invoice", "reactor"],
	["Once upon a ...", "time", "spreadsheet", "forklift"],
	["An apple a day keeps the doctor ...", "away", "employed", "on hold"],
	["The early bird catches the ...", "worm", "bus", "flu"],
	["To be, or not to ...", "be", "reply all", "buffer"],
	["Happy birthday to ...", "you", "the printer", "all customers"],
	["I think, therefore I ...", "am", "lag", "subscribe"],
	["And they all lived happily ever ...", "after", "until the update", "in beta"],
	["Rome was not built in a ...", "day", "meeting", "parking lot"],
]
static func fates() -> Dictionary: return {      # what became of them, when their story has come home and when it has not
	"margot": [Loc.t("Dinner is at six. There are never fewer than three plates."), Loc.t("The porch light is still on.")], "thea": [Loc.t("She parks in the driveway. Margot has stopped measuring."), Loc.t("Fourth from the front. Still singing along.")],
	"mira": [Loc.t("She went to bed. The party managed."), Loc.t("The party is still going. She says it is wonderful.")], "noor": [Loc.t("She is on message 2,112 of 4,112. No skipping."), Loc.t("She has kept every message. She cannot play them.")],
	"ash": [Loc.t("Doug has four leaves now. There are a hundred and twenty photos."), Loc.t("The trees still follow him. He has given them names.")], "odette": [Loc.t("She took a day off. Then, shockingly, another one."), Loc.t("The position is still open. So is her diary.")],
	"petra": [Loc.t("She shakes hands now. Three seconds. She allows five."), Loc.t("Everything has passed. The alarm is still ringing.")], "bianca": [Loc.t("Nineteen degrees. Her tea went cold. She was delighted."), Loc.t("Sixteen degrees. The mugs are still warm.")],
	"goldie": [Loc.t("No company, one dragon. For once the numbers agree."), Loc.t("She owes everybody. She has never had so many visitors.")], "roxy": [Loc.t("Her clock says one minute to midnight. Nobody is allowed to fix it."), Loc.t("399 tickets. One of the notes says she has a friend.")],
	"valentina": [Loc.t("The soup place keeps a table for her. Under her own name."), Loc.t("You may also like: Valentina. She hopes so.")], "lucia": [Loc.t("She was offered the book. She said no, and was home by five."), Loc.t("She is still at her desk. She knows your name.")],
	"nico": [Loc.t("He was late once. He tells everybody about it."), Loc.t("He has just left.")], "vera": [Loc.t("Read to the end, twice. She blushed both times."), Loc.t("Nobody has read this far.")],
	"ada": [Loc.t("She writes back now. Mostly it says: no. Love, Ada."), Loc.t("There is a stack of letters by the camp bed. All of them opened.")], "mimi": [Loc.t("People hum her tune now. They even get the wrong note right."), Loc.t("She left as somebody else. The humming gave her away.")],
	"claude": [Loc.t("She said no four times this week. Somebody said thank you."), Loc.t("She said no four times this week. Somebody said thank you.")]}

# ------------------------------------------------------------------ when what makes sense
## What has to have been said before anything of yours can be finished: Nico has found out where the parcel goes, Lucia has told you why it is only half
## a sentence, and Vera has read you the last clause.
static func pieces() -> Dictionary:
	var l := {"lucia": Story.ENDS.get("lucia", ""), "vera": Story.ENDS.get("vera", ""), "nico": "nico_deliver" if Story.SCENES.has("nico_deliver") else Story.ENDS.get("nico", "")}
	for k in l.keys(): if not Story.SCENES.has(l[k]): l.erase(k)
	return l
static func most(id: String) -> bool: var all := Story._room(); return all.filter(func(h): return h.has(id)).size() * 2 >= all.size()      # half of the room has heard it
static func missing() -> Array: var l := pieces(); return l.keys().filter(func(k): return not most(l[k]))
static func ready() -> bool: return Story.WHO.has("nico") and missing().is_empty()
static func came_home(f: String) -> bool: return Story.ENDS.has(f) and most(Story.ENDS[f])
static func knows(w: String) -> bool: return Story.WHO.has(w) and (Story.n.get(w, 0) > 0 or Story.got.keys().any(func(k): return Story.SCENES[k].say.any(func(l): return l[0] == w)))

static func home_now(f: String) -> bool: return came_home(f) and not astray(f)      # one rule for who stands there, what they say and what became of them
func waits(f: String) -> bool: return SCENES.keys().any(func(k): return SCENES[k].get("away", "") == f and not Story.got.has(k))
var lax := false               # for a test that has to find everything
func can(k: String) -> bool:
	var s: Dictionary = SCENES[k]; if s.say.any(func(l): return not Story.WHO.has(l[0])): return false
	if lax: return true
	if s.at == "claude.no": return k == "z_" + str(Story.x("half", ""))
	var times: int = Story.n.get("claude", 0); if s.has("met") and (times < s.met[0] or times > s.met[1]): return false
	return Story.n.get("claude_lost", 0) >= s.get("lost", 0) and Story.n.get("claude_won", 0) >= s.get("won", 0) and (not s.has("n") or Story.n.get(s.n[0], 0) >= s.n[1]) and (not s.has("beat") or Game.bosses_down.has(s.beat)) \
		and (not s.has("knows") or knows(s.knows)) and (not s.has("home") or home_now(s.home)) and (not s.has("away") or astray(s.away)) and (not s.has("miss") or s.miss in missing()) and (not s.has("many") or Game.puppets.size() > 0) \
		and int(Story.x("torn")) >= s.get("torn", 0) and (not s.has("ready") or ready() and not Game.bosses_down.has("claude")) and (not s.has("late") or ready() and Game.bosses_down.has("claude"))
static func astray(f: String) -> bool:
	## Their story has not come home. Later, when hers has, there are runs in which theirs is told as if it had not, and nothing can be missed for good.
	return not came_home(f) or Story.knows(END) and not Story.page.get("now", {}).has("claude") and not Story.home(f)

# ------------------------------------------------------------------ in the margin
var quiet_at := 1e9            # host: the time of this run at which there may be another note
var late_t := 0.0              # host: how long she has been gone, and you are still here
var beaten := false            # the run ended with her
var finale: Node3D             # world/finale.gd

func tick() -> void:
	var t: float = Game.stats.time; var on: bool = Story.x("end") > 0 and Terrace.I != null and Terrace.I.there
	if on and not is_instance_valid(finale): finale = load("res://world/finale.gd").new(); finale.tale = self; World.I.get_parent().add_child(finale)
	elif not on and is_instance_valid(finale): finale.queue_free(); finale = null
	if Story.n.has("torn"):      # how the last run ended is something this run knows, and the one after it does not
		if Net.is_host: Story.put("torn", Story.n.torn)
		Story.n.erase("torn"); Game.save_me()
	var her: bool = is_instance_valid(Game.boss) and Game.boss is Lady; if her and Game.all_down(): beaten = true
	if not Net.is_host: return
	if her:
		if beaten and Game.all_down(): Story.cue("claude.lost", 0.3)
		return
	var gone := Game.bosses_down.has("claude")
	if gone and not on and not is_instance_valid(Game.boss) and Game.players().any(func(p): return Terrace.on(p.global_position)):      # asked again and again, so that it still comes after a break
		late_t += 0.5; var whole := ready()
		if whole and late_t > 7.0: Story.put("end", 1)
		if not whole and late_t > 12.0: Story.cue("hand.miss")
		return
	late_t = 0.0
	if int(Story.x("torn")) > 0 and t > 9.0 and t < 120.0 and Story.calm(5.0): Story.cue("hand.page")
	elif not on and t > 60.0 and not Story.said("hand.ready") and (gone or not Story.knows("q_ready")) and Story.calm(20.0) and ready(): Story.cue("hand.ready")
	elif not on and t > quiet_at and Story.calm(55.0): Story.cue("hand.calm")
func lost(b: Boss) -> void:
	if beaten or b is Lady: Story.note("claude_lost")
	Story.n["torn"] = 2 if beaten or b is Lady else 1; beaten = false
func clear() -> void:
	beaten = false; late_t = 0.0; quiet_at = randf_range(150.0, 600.0)
	if is_instance_valid(finale): finale.queue_free()
	finale = null
func offer(p: Player, d: float, near: Dictionary) -> Dictionary: return finale.offer(p, d, near) if is_instance_valid(finale) else near
func use(near: Dictionary) -> bool: return is_instance_valid(finale) and finale.use(near)
func ask(_from: int, op: String, a: Array) -> void: if is_instance_valid(finale): finale.asked(op, a)
