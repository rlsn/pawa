# PAWA

Program your own superpowers and take down eleven world bosses with up to five friends. Free, in your browser.

An open-world co-op action shooter: everybody woke up with powers, and yours are built out of whatever falls off the monsters. Wire modules together, run fast, and play alone or with up to five others.

- **Build your own powers** from shots, modifiers, multicasts, triggers and logic. The order you put them in is the program.
- **Eleven regions**, each with its own monsters, music, weather and boss, on one map you can cross on foot, by dash or by metro.
- **People with a story.** They live in the regions, travel the roads or step out of a boss. Each has a name, a wish that went wrong and something to say about you, in a line or two when you talk to them. A run tells a part of the story, and the next one goes on.
- **Rooms for up to six players.** Browse open rooms, search, or lock yours with a password.
- **Three saved worlds**, each to be continued alone or with friends.
- **Ascension 0 to 9** for when the world gets too friendly: pick how hard a run is before it starts, and it stays that way.
- **Endless mode has no end**, under Adventure on the title. Wave after wave, each somewhere else on the map, a boss every fifth, and the monsters grow with every wave. So does your build: shots built into other shots, potentials that learn.

**Play: [pawa.dev](https://pawa.dev)** (desktop browser, mouse and keyboard or a controller), or download the [Windows version](../../releases/latest). English, 简体中文, 日本語.

![PAWA](web-extra/card.jpg)

## Play it locally

```
./build.sh                 # exports the browser build to build/web (needs Godot 4.8 + web templates)
./build.sh windows         # exports build/windows/PAWA.exe, one file with everything in it (needs the Windows template)
node server/server.js      # http://localhost:8090  (game and co-op rooms, no npm install)
```

The music is composed by scripts rather than kept in the repository, all but two pieces (`game/tools/recordings`). `build.sh` runs it when needed; to work in the Godot editor, run `node game/tools/make_music.js` once first.

`gd.sh` runs `$GODOT`, else the path written in an untracked `.godot-path` file, else `godot` from your PATH. Every [release](../../releases) also has the finished browser build and the Windows build as zips. The Windows build uses the rooms and the Pawaboard of pawa.dev, or [your own server](#your-own-server-for-the-windows-version). It is not signed, so Windows warns about it the first time.

## Put it on the internet

The whole game is static files plus one small Node process that relays rooms.

- **One box (simplest):** run `node server/server.js` behind HTTPS. Browsers need `https://` for mouse capture and `wss://` for co-op; any reverse proxy that forwards WebSockets works (Caddy: `reverse_proxy localhost:8090`).
- **Container:** `./build.sh && docker build -t pawa . && docker run -p 8090:8090 pawa`. Works on any host that runs containers and allows WebSockets.
- **Static host + separate relay:** upload `build/web` anywhere (itch.io, Pages) and set `window.PAWA_WS = "wss://your-relay/ws"` in `index.html`. Solo works with no server at all.

The server is only a relay. One player's browser runs the monsters; if they leave or their tab goes to sleep, another player takes over within about 2.5 seconds with the fight intact. Clients are trusted, so this suits playing together, not competitive play. `PAWA_ORIGINS` limits which sites may open and list rooms on it.

### Your own server for the Windows version

The Windows version needs no web build and no HTTPS, only the relay. `server/server.js` is a single file without dependencies:

```
node server.js             # port 8090, or: node server.js 9000
```

Then everybody who wants to play together, you included, points the game at it, for one session or for good:

- `PAWA.exe --server 192.168.1.20` (or `--server=...`) for as long as the game runs.
- Settings > General > **Room server** on the title screen, which is remembered. The command line goes first.

| You write | It connects to |
|---|---|
| `192.168.1.20` | `ws://192.168.1.20:8090/ws` |
| `my.place:9000` | `ws://my.place:9000/ws` |
| `https://my.place` | `wss://my.place/ws`, for a server behind an HTTPS proxy |
| nothing, or `pawa.dev` | the usual rooms |

Friends on the same network use the local address of the computer that runs the server, and its firewall has to let the port in. Over the internet, forward the port or use a VPN; without HTTPS nothing on the way is encrypted, room passwords included. Everybody needs the same version of the game. "Copy room code" in the pause menu copies only the code, because invite links open pawa.dev. The Pawaboard is that of your server too, and stays in memory unless you set `PAWA_BOARD=/some/where/board.json`.

## What is counted

The game sends anonymous counts to its room server, which keeps one set of totals per day: pages opened, browsers that cannot run the game, loading time, games started (solo, host, join, practice), minutes played, most people at once, deaths by region level and by the boss that was being fought, and for each boss and each level how many beat it, after how long and with how many modules. For each boss, by its level and the ascension, it also counts how much damage per second each player did to it, for how long, and how many players there were, to tune the bosses. Games, minutes, deaths and beaten bosses are also added up by ascension. From the moment somebody uses a cheat, that run is not counted any more.

There are no names, chat, addresses, cookies or ids in them. The Pawaboard is the one thing with names: a finished Ascension 10 run sends the names, colours and final builds of its players, and everybody can see them. "Your runs on the Pawaboard" in the settings turns that off. In a room, the others then list you without a name. The browser remembers the first and last day it was counted, so that nobody counts twice a day, and sends only how long ago the first day was (new, 1, 7 or 30 days, longer). The server looks at addresses to stop floods, and to limit rooms and connections from one network. It keeps them in memory only, for as long as you are connected and up to a minute after. "Play counts" in the settings turns it all off, as does "do not track" or Global Privacy Control in the browser.

The code is `game/core/count.gd`, the first script in `game/web/shell.html`, and `count()` in `server/server.js`. If you host the game yourself, totals stay in memory unless you set `PAWA_STATS=/some/where/stats.json`. `rooms/setup.sh` keeps them in `/var/lib/pawa/stats.json`.

On pawa.dev, Play counts also enables private co-op playtest records. The room shows a notice when recording begins. Each record has a time, game version and anonymous seats for that room. It includes equipment, combat events, purchases, progression and optional feedback markers. It excludes names, chat, IP addresses, passwords, saved games and persistent player identifiers. Turn off Play counts to stop recording. Offline and practice games do not send these records. Native clients require explicit playtest opt-in.

The records answer no web address. Admins fetch them over SSH and look at them on their own computer with `node playtest-lab/serve.cjs`, see [the dashboard guide](playtest-lab/TEAM.md). `PAWA_LAB_OFF=1` turns recording off. If you host rooms yourself, nothing is recorded unless you set `PAWA_LAB_DIR`.

## Controls

WASD, Space (double jump), Shift (dash, hold to sprint; keep sprinting to build speed), left/right click (two powers), E build, F interact, 1-4 drinks, M map, P save the team photo, B dance or taunt (hold for the wheel), Tab menu, Enter chat and commands.

With a controller: left stick to walk, right stick to look, LT and RT (two powers), LB dash (hold to sprint), RB or A jump, X interact, Y build (it begins at a perk that waits to be chosen), D-pad drinks, R3 signal, B dance wheel (hold, and point with either stick), L3 sprint on or off, View map or save the photo, Menu menu. Menus have no cursor then: what you are at has a frame around it, the left stick and the D-pad go on to the next thing, A presses it, B goes back, the right stick scrolls and LB and RB turn the tabs. In the power editor, hold A to carry a module, X puts it into the other hand, LT and A scrap it, L3 takes the last change back. Only the map has a cursor, a circle: the left stick moves it, it stays inside the map, and once you have zoomed in with the right stick, pushing it against the edge moves the map. The D-pad and LB and RB still go from one thing to the next there, also to those beside the map. It vibrates when you hit and are hit, in browsers that support it and in the Windows version. PlayStation and Nintendo controllers show their own symbols. There is no typing with a controller, so names, room codes and chat need a keyboard. `game/ui/pad.gd` is where all of this happens.

Controller attacks aim automatically by default. Face an enemy and press either trigger. A gold marker shows the target, and the right stick lets you pick another one. In **Settings → Controls → Controller aim**, choose **Auto-aim**, **Aim assist** for gentle stick correction, or **Off**. Switching to the mouse restores manual aim.

Commands are typed like chat and only you see the answer: `-fps` shows or hides the frame rate, `-ping` measures the delay to the room server. Three are cheats: with `-immortal` a run has unlimited lives, with `-fly` you can jump in the air as often as you like, and `-coin 500` gives everybody 500 coins, or any other number. They work for everybody in the room, only the host can use them, and such a run never goes on the Pawaboard, not even after turning them off again. In the practice room `-fly` is free.

## Playing together

**Multiplayer** on the title screen lists the rooms that are open right now, with their name, host, ascension level, bosses beaten (or the wave they are in) and players. Search by room or host, filter by ascension level, hide locked rooms, or type a room's code. "Open a room" makes your own, for everybody or behind a password.

Every room is in that list, locked ones too, so **anybody can see the name of your room and your player name**. The password itself is never shown, and the invite link you copy from the pause menu already contains it. The room server offers the same list as JSON at `/rooms`.

Name cards show each friend's health, kills, deaths and coins. Click one while the build page is open to see their powers, and hover over a module to read what it does.

Absurd feats, such as being knocked out by the same boss ten times, unlock hats and dances. They are listed under "Your look", belong to you rather than to a world, and do not count in the practice room or after a cheat (`game/core/feats.gd`).

## How building works

Each power is a **potential** (shuffle, casts at once, slots, cast delay, recharge, mana, regen, spread, shot speed, and for some a module they always cast, which is shown locked in front of the row) plus a row of **modules**. The rules:

- The row plays once from left to right, one **group** with every cast, then it recharges and starts over. A group is a shot with the modifiers in front of it and whatever it sets off.
- A modifier changes every shot to its right in the same cast, and nothing to its left. What has no shot to its right is left out: it costs nothing and does nothing. The one exception is a module, Revolving Door, that lets the row go on from its start.
- Multicasts play several groups in one cast, so a modifier in front of one reaches them all.
- Triggers carry the next group and cast it at everything they hit, on a timer, again and again on the way, or on expiry. That group adds recharge but no cast delay, and modifiers in front of the trigger do not reach it. In one cast, triggers inside of triggers repeat 24 times at most, all together.
- Time adds up: after a cast you wait for the potential's cast delay and that of the modules it played, and at the end of the row for the recharge as well. Modules that save time take it off in full, down to nothing: the only limits are 30 casts a second and your mana.
- Copies cost neither mana nor time, and a copier reaches every module of its row, also what never gets a turn of its own. Copy-Paste and its bigger brothers let the copies of a shot share 160% to 500% of its damage, and copy a modifier in full.

Some things are deliberately different from Noita, because this is what most people expect:

- A module and everything it leads to are one group: a modifier with its shot, a multicast with what it draws, a trigger with its load. The group is paid together. When mana is short the power waits until the whole next cast can be paid; only what costs more than the pool holds is skipped. A condition that fails takes all of it out.
- Nothing reaches back to the start of the row by itself. That takes a module, so nobody runs into it by accident.
- Cast delay and recharge never run at the same time, so a module's time always counts and being quicker always helps.
- A cast that brings no shot, for want of mana or because a condition fails, costs no mana.
- Bonuses of the same kind add up instead of multiplying, and nothing has a ceiling. Copying modules in a row add up too, and logic copies logic only one level deep: a copier that is itself a copy leaves logic alone.
- A piercing shot that explodes does so at the first target it hits, once. Shots split and send out thorns when they hit something, not when they run out.

Point at a power in the editor, and the frames around its modules show exactly what fires together. Every module says whether it works, and why not. What is only played as a copy is marked as one, there and on the strip at the bottom of the screen. Monsters run on the same engine and drop what they carry.

## Loot and bosses

A monster pays at least one coin alone. In a party, hurt it in the last ten seconds or be on your feet within 40 metres when it falls to earn a roll. Everybody else in the room gets half the coins of it, and of a camp that is cleared, wherever they are (`Enemies.AFAR`). Coins and drop rates follow the monster's health per player: 70% each for two, 60% for three, 55% for four. Fractions of a coin are rounded up or down by chance. Modules are rare: each player's chance climbs with each dry kill and resets when a module drops for them. Strong modules rarely survive the fall (`game/core/loot.gd`).

**Loot is personal.** Your drops fly to you and only you can see and pick them up. Your shop shelves are yours to buy from and restock. The shop in the first town is open from the start, and every boss that falls opens the shop of the next level (`Pois.shut`). Drink machines are always on. To give something away, drop it from your bag: anyone can pick it up. The chest opener and friends within 40 metres get a full roll each, as do participants in camp, arcade and wave rewards. Coins and perks are each player's own.

Eight perks only mean something with a teammate and are only offered while there is one (`game/actors/team.gd`). Every world is its own run: everyone starts from nothing in a new one. Worlds save themselves in the browser of everybody who plays in them, up to three each, and any save goes on alone or as a room. The world's id travels through the room server, so your things wait for you whoever opens it again. Hearts, the only lasting way to more max HP besides perks, come from shops and chests.

There is **one life**, at every difficulty. Whoever goes down stays down until a friend helps. When everybody is down, the run is over and its save is gone (`Game.last_stand`). First everybody gets a silly prize for what they did too much of (`game/core/awards.gd`). A room stays open after that: go back to it, and a new run begins with the same people and at the same level (`Game.go_back`). A room on a random map gets another one each time.

Each of the eleven bosses owns a **signature module** that never appears anywhere else. Everyone who deals damage gets a 5% chance of its signature, up to one successful roll per player per world, plus coins and separate chances at two modules and a potential. A boss can be beaten once in a world, and those who fight it get 25 max HP and one perk each, out of three. Other choices cost 50 coins, and 50 more each time you ask in a run (`Game.reroll`). If somebody survives, you can try again. In the endless waves bosses come back. Every boss has six attacks in every phase, and every phase has a health bar of its own (`Boss.bars`). No two bosses share an attack (`Boss.ACTS`), and the deeper one lives, the denser they are and the sooner the next one comes. A boss also has three powers: one built around its signature, two more rolled fresh every run (`game/actors/boss_db.gd`). The one it is casting is shown under its health bar. Its health follows from how long the fight should last: about two minutes for one fair build of that level, five for the hidden three (`Boss.health`), and as much again for every player more.

## The cast

Everybody got exactly what they wished for, and that is what went wrong with the world. Behind some of the bosses is somebody who wished, and waits in the arena once the boss has fallen (`Story.BEHIND`). The others live in the world: seven in a region of their own (`Story.SEAT`), and a few on the road or in a town, in more than one place a run (`game/world/visitor.gd`). They are always at the level the players have come to, one above the highest boss that is down (`Floors.front`). They only fight whoever takes them up on it, and stop, go home and heal when everybody has run away. They have as much health as a world boss of that level, hit as hard and have as many attacks (`game/actors/persona.gd`), but they count for nothing on the map and pay in coins and loot. They do not fall: they say something and leave. They speak when spoken to and when a fight turns to its next phase, and not in between.

The story is told in scenes of one to three lines. In each place where somebody may speak, one scene is played a run: one that most people in the room have not heard yet and that makes sense after what they have (`game/core/story.gd`). What you have heard is kept next to your look and not in a world, and can be read again in The Margins, a stop of the museum. Once somebody's story has come home, some runs show them as they are then. In a room everybody hears the same, and a scene is skipped when everybody on their feet wants it.

Each of them has a file in `game/core/tales/` with who they are, what they say and when, and one in `game/actors/cast/` with how they fight. To add somebody, write both and add the name to `Story.TALES`. The playtest bot plays them: `CAST=margot node tools/play.js --play=bot cast` from the first word to the last, `castdance` to measure how hard their attacks are to dodge, `story` for all the stories over many runs.

## What a boss does besides shooting

- **Set pieces** (`game/actors/ploy.gd`): each of the 14 world and hidden bosses has one. While it lasts the boss is invincible, and it ends early when somebody does what it asks for. Then the boss is open for 6 seconds and takes double damage. What stands around for it is a `Work` (`work.gd`): owned by the boss, hit like a monster, never counted as one.
- **Spell cards** (`spellcard.gd`): one long pattern of 10 to 20 seconds, invincible all along.
- **The clock**: `Ploy.stop` holds the health of a boss at twelve marks for whoever is ahead of a fight of `Ploy.LEAST` seconds, and starts one of the two. `pace0` to `pace7` of the playtest bot measure it with endless damage, or with `PACE=1` for an ordinary build.
- **Ailments** (`curse.gd`, carried by `jinx.gd`): what takes something else than health. `Curse.K` lists them, `Jinx.OF` says who uses which.

**LADY CLAUDE** has her own (`opus.gd`, in place of `Ploy`): four movements with a wish and a centrepiece in each of the first three (`Opus.GATES` says at what health and not before which second), a bow that is not the end, and a last page that ends with everybody the players have met. What may be wished for, her unfinished sentences and what everybody says to her are in `core/tales/claude.gd`. `opus0` to `opus3` of the playtest bot play each part, `pacelady` measures the whole fight with endless damage, `ladydance` how often each spell hits, and `LOOK=dark,turn` with `opuslook` takes pictures.

## The world

Eleven regions, each one level harder than the last, with a town, camps, a shop and a boss. Every town has training dummies, which are there while somebody is (`Extras.stands`), and a football, a bell and a bench for those who wait (`game/world/toys.gd`). They are laid out so that everything up to any given level hangs together on foot: nobody has to cross level 5 to get from 1 to 2. `tools/test_world.gd` walks the map to check this. A new world gets a random map unless you choose the classic one: the nine regions between the first town and the city trade places and levels, on new land (`game/world/world_gen.gd`). Shops, chests and monsters scale with the level (`game/world/geo.gd`).

Health is exponential in the level: 1.61 times as much with every one, which is how fast the damage of good builds grew in test runs (`Floors.build`). Against such a build an ordinary monster lasts 3 seconds on average, elites 5.5, 8 and 12.5 by tier, and a boss 200. The first two levels are gentler, because nobody has a build yet. No region stays more than three levels behind the players: its monsters level up, while its boss, its shop and its prices stay (`Floors.raised`). The hidden bosses are at level 13 and LADY CLAUDE at 15. Damage is a straight line, as max HP is: it counts on the bosses before a region being beaten, on the 25 max HP that each of them gives, and on a few hearts (`Floors.vigor`). So it takes two to eight hits to bring down somebody who belongs there, by what hits them and on every level alike, and fewer for whoever walks past the bosses. Attacks come sooner with every level, a lot at first and then less and less, up to the city (`Floors.rush`). But that is not what makes a deep region hard. The level is a budget from which every monster builds its power around an attack of its own kind (`game/actors/forge.gd`), so it does not matter which region a random map puts there. Health is exponential, 65% more with every level (`Floors.ramp`), and from the second region on every kind of monster has a signature: a pattern of slow, weak shots with a way through that nobody else has (`game/actors/signs.gd`), and later a few habits on top, like sidesteps (`game/actors/tricks.gd`). How dense the patterns are and how often they come goes by the level too (`Tricks.heat`). They are drawn and judged by an engine of their own (`game/combat/barrage.gd`), and a limit on all other hostile shots (`Combat.FOES`) keeps room for yours.

Elites come in three tiers with two, three and four powers (`EnemyDB.TIER`), and camps in four, from an ordinary pack to one with an elite of the third tier (`Enemies.crew`).

Every region has its own **weather**, and it keeps changing. Rain, thunderstorms, fog, gales and heat waves can turn up almost anywhere; each region also has one kind that happens nowhere else, and not all of those are natural. Weather works on everybody: a thunderstorm strengthens shock for you and for the monsters, and its lightning does not care whom it hits. There are perks and modules to be safe from it, or to use it (`game/world/weather.gd`).

## The silly rule of the day

Every day has one rule that is only there to be funny, the same for everybody (`game/core/daily.gd`): big heads, moon gravity, monsters that hop, or all of them called Kevin. The day begins at midnight UTC, and twelve rules take turns in an order that everybody works out alike. They change how things look, sound and move, never health or damage. A world gets its rule when it is opened, in a room it is the host's, and the settings can turn it off. To try one: `./gd.sh -- --daily=heads`.

## Ascension

A new world gets a level from 0 to 10. Level 0 is the normal game. From 1 to 9 every level adds one rule and keeps those before it, and nothing about the difficulty changes during the run (`game/core/asc.gd`):

| Level | Rule |
|---|---|
| 1 | Monsters and bosses have 25% more HP |
| 2 | Monsters and bosses deal 20% more damage |
| 3 | All healing is 40% weaker |
| 4 | Your dashes come back 25% slower |
| 5 | Elite monsters turn up twice as often |
| 6 | Everything costs 50% more |
| 7 | Bosses have another 40% more HP and act 25% sooner |
| 8 | Everybody has 30% less max HP |
| 9 | Clear skies are over, and the weather hurts twice as much |
| 10 | Endless waves, see below |

### NG+

LADY CLAUDE leaves her book behind, and that is a lift. The host decides when it goes, and it takes everybody to a new world on the same kind of map, with everything they carry (`Game.take_lift`, `Game.follow`). There every place is ten levels higher (`Floors.STRIDE`): NG+1 begins at level 11 and has THE ALGORITHM at 21, the hidden three at 23 and LADY CLAUDE at 25, NG+2 begins at 21, and so on. Damage simply goes on along the same line. Health begins where the first world's city was and grows by a quarter with every level from there (`Floors.ONWARD`), because that is about how fast complete builds still grow. Every boss pays its choice and max HP again. Loot, prices and potentials get better faster than that, see `Floors.peer`.

The name of a world says how many came before it (`Worlds.after`), so a save, the room list and whoever joins later all know. Friends who left before the lift come along with what they had, and everybody gets modules, choices, coins and max HP for the bosses they missed (`Game.make_up`). The next world takes the place of the old save.

### Endless waves

Ascension 10 is a game of its own, and the only one that gets harder while you play (`game/world/waves.gd`, `game/core/floors.gd`):

- Every wave picks a region, brings what lives there and takes everybody to a ring somewhere in it, about 80 m wide. Nobody gets out of it.
- The second and the fourth wave of every five want something else than everybody dead (`game/world/goals.gd`): a circle to stand in for 25 seconds, an elite that only runs and has to be caught in 75, or a machine that has to outlast them. Whoever lets the runner go or the machine break only loses the prize of that wave. Arcades on the map ask for the same three, six times out of ten, and can be played again at once, won or lost, as often as you like. Every second win makes the monsters of that machine one level stronger for the rest of the world (`Pois.WINS`). `./gd.sh -- --goal=hunt` (or `hold`, `guard`) makes every one of them the same.
- Every fifth wave is a world boss in its own arena, in the order of the map, and after the eleventh from the top again, with a partner. Each pays a choice every time. Then everybody goes to the town nearby, where the shop has new goods. The next wave starts when all of them are ready, and the top of the screen shows who is.
- The level rises with every wave until it is that of the city, around wave 27, and then by one every ten waves (`Floors.SLOW`). It sets damage, what monsters build and what they know. Health, loot and prices go on with every wave, a little faster each time (`Floors.far`). The boss of wave 30 is about as tough as the last one on the map. Every boss that falls also adds the next of the nine rules above, and from wave 11 on every five waves have rules and a reward of their own.
- Whoever goes down gets up when a friend helps, or when the others finish the wave. When everybody is down, the run is over, as everywhere. Leaving in the middle of a wave starts that wave again, with the health you had.
- The run then goes on the Pawaboard, see below.
- Friends and strangers can join at any wave. Who is new gets modules, coins, hearts and choices for the waves they missed. The room list shows the wave.

### The Pawaboard

The 30 best runs of Ascension 10, for everybody to see: open it from the title. The furthest wave wins, then the shorter time. A click on a run shows who was there, and the powers, modules and perks each of them had at the end. Runs that came by the lift, when it still led here, count too and say so.

- The room server keeps it (`server/server.js`), in one file next to the counts: `PAWA_BOARD=/some/where/board.json`, or `/var/lib/pawa/board.json` with `rooms/setup.sh`. `node server.js forget <id>` takes an entry out.
- A run needs the server when it starts: it gets a ticket, and the end is only accepted with it and after a believable time. The game runs on the players' computers, so this stops quick fakes, not patient ones.
- What could not be sent at the end goes out the next time the title is open.

## Layout

| Path | What |
|---|---|
| `game/core/mods.gd` | Every module and potential, as data. Add one line to add a module. |
| `game/core/power.gd` | The casting engine |
| `game/core/net.gd` | The connection to a room |
| `game/core/asc.gd` | Ascension rules |
| `game/core/daily.gd` | The silly rule of the day |
| `game/core/floors.gd`, `game/world/waves.gd` | The endless waves: how they grow, and how they are played |
| `game/core/board.gd`, `game/ui/board_ui.gd` | The Pawaboard: sending runs, and its page |
| `game/world/drops.gd`, `game/world/unboxing.gd` | What loot looks like on the ground, and how lootboxes and the gacha open |
| `game/combat/` | Projectiles, elements, explosions, effects |
| `game/core/story.gd`, `game/core/tales/`, `game/actors/cast/` | The cast: what they say and how they fight |
| `game/actors/` | Player, outfits (`look.gd`), rigs, bestiary (`enemy_db.gd`), what monsters build (`forge.gd`) and learn (`tricks.gd`), bosses |
| `game/world/` | Terrain, streaming, sky, weather, shops and chests |
| `game/tools/` | World baker, sound and music synthesiser, playtest bot |
| `game/ui/` | Interface, drawn in code. `kit.gd` has the shared look, `lobby.gd` the room list. |
| `game/i18n/` | Translations. The English text is the key. |
| `server/server.js` | Web and room server, the room list and the Pawaboard |
| `cloudflare/` | The same room protocol for Cloudflare (without the room list and the Pawaboard), and its deploy settings |
| `rooms/setup.sh` | Turns a fresh Ubuntu machine into a room server with HTTPS and automatic updates |

All art, sound and music is generated by code in this repo. The fonts are cut from Noto Sans SC and JP.

## Languages

Wrap text in `Loc.t("...")` or `Loc.f("{0} joined", [name])`, add it to each file in `game/i18n/`, then:

```
python tools/i18n_check.py                   # anything missing or mismatched?
python tools/make_fonts.py <noto folder>     # recut the fonts to the characters used (needs fonttools and brotli)
```

A new language is one more JSON file plus its entry in `game/core/loc.gd`.

## Tests

```
./gd.sh --headless -s tools/test_cast.gd     # casting rules + thousands of random builds
./gd.sh --headless -s tools/test_numbers.gd # mana comes back, levels and health follow the rules of the map, bosses know whom to call
./gd.sh --headless -s tools/test_floors.gd   # difficulty over 20,000 waves, their rules, mergers
./gd.sh --headless -s tools/test_forge.gd    # what monsters build out of the budget of their level
./gd.sh --headless -s tools/test_loot.gd     # 120 hours of drops, boss builds and signatures
./gd.sh --headless -s tools/test_world.gd    # the map: levels, borders, every town and boss reachable
node tools/play.js rules explain modules      # the running game, scene by scene; any engine error or leak fails it (set GODOT to the engine)
node tools/play.js --play=bot museum looks   # the same for the playtest bot's scenes; what needs a picture or a mouse is listed as skipped
node tools/test_net.js                       # two real clients in one room (set GODOT to the engine)
python tools/i18n_check.py                   # translations
node tools/test_tunes.js                     # the page's own music decoder
node tools/test_mouse.js                     # moves of the mouse that no hand made
node server/test.js                          # rooms, list, passwords, relay, host hand-off
./shots.sh econ life victory algorithm       # scripted playtests; contact sheets land in shots/
```

For tuning, not pass or fail: `./gd.sh --headless -s tools/builds.gd` forecasts eleven kinds of build at three stages of a run (`-- --mods=1`: every module), `tools/balance.gd` plays whole simulated runs (`-- --endless=1`: the endless waves from the first one), `tools/climb.gd` takes finished builds through as many waves as you like and compares them with what they meet, and the bot's scenes `ramp`, `waveramp`, `guardtune` and `sky` fight for real. A forecast assumes that every shot hits, so trust the fights more. `tools/economy.gd` takes growth apart: what mergers and potentials each add, and whether the offers of a boss are a choice.

To see for yourself how a late wave plays: `./gd.sh -- --play=try --wave=80` drops you there with a build somebody could have by then, in worlds of its own. It writes down what you choose and what kills you, on your computer only, and `python3 tools/diary.py <file>` sums it up. Every normal save carries the same diary.

To try a boss: `./gd.sh -- --play=arena` lists all of them, at every level that random maps can give them, and puts you in front of the one you choose. It appears when you press F at its sign. You have 10,000 HP, 999 of every drink and a machine gun that takes about 15 seconds to the second phase. F1 brings the list back, F2 starts the same fight over. `--boss=hermit --level=4` skips the list, and `--secs=10` makes the gun three times as strong (30 is normal: the seconds it needs for the whole health bar when every shot hits). The top of `game/tools/arena.gd` says how to check all of them without a window.

The engine compiles about 150 shaders before the title, one after another, which took most of a first visit. So `build.sh` ends with `tools/shaders.js`: it plays the finished build in three windowless Chromes or Edges (set `CHROME` if it is not found) and writes the shaders down in `shaders.json`, with the graphics setting they belong to. The page compiles those of the title side by side while the game downloads, those of a game a few at a time while the title is there, and hands them to the engine, see `warm()` in `game/web/shell.html`. What the tour does not come across (`_tour()` in `game/main.gd`) makes the browser stand still when it first turns up in a game, so new effects belong in there. In the browser console, `pawaWarm` says how many were used and how many the engine had to compile on its own. With every material the engine also makes shaders that it never draws with here, two in five of all. They are marked (128 in `shaders.json`) and not compiled: the engine gets a stand-in, which turns into the real one the moment it is used after all. `pawaWarm.woken` counts those and should stay at 0. To test that turning, set 128 on every program in a build's `shaders.json`: everything must look the same. A build without the list still works, only slower. Firefox compiles one after another, so there the page does it while the game downloads, while nobody touches anything at the title and behind the loading screen, which stays until everything marked as needed early (64 in `shaders.json`) is ready.

The engine would also stand still for every piece of music it decodes, so in the browser a worker does it (`web-extra/tunes.js`, `_at_hand()` in `game/core/sfx.gd`).

While the page holds the mouse, a browser now and then reports a leap that no hand made, and the view or the menu cursor would jump. `web-extra/mouse.js` looks at every move before the engine does and leaves those out. `pawaMouse.lost` in the browser's console says how many there were.

Building the world takes a browser about fifteen seconds of plain computing, and two things keep most of that away from the title. `tools/bake_classic.gd` runs before every export and writes what is slow to find but short to say, such as the course of the trails, to `data/classic.bin`; only an exported game reads it, see `World.once()`. And the regions out of sight of the title roof are added while the menu is up, a few milliseconds per frame, see `World.finish()`. Whoever starts a game before that waits for the rest behind the loading screen, and a new builder that runs there should `await world.breathe()` between two pieces of its work.

After editing the map baker: `./gd.sh --headless -s tools/bake_world.gd`. After editing sounds or music: `node game/tools/make_audio.js`, `node game/tools/make_music.js`. The tune of the title screen ships with the game; `build.sh` puts those of the regions in `music.pck`, which the page fetches in the background. The themes of the bosses and of everybody you can challenge are separate files, each fetched when a player comes near (`game/tools/scores/`, one score each; what the duels share is in `game/tools/duel.js`).

Each boss's theme is a score in `game/tools/scores`, a list of sections over one key and one tempo (`score.js`, which insists on it: more than 150 beats a minute, four to the bar, sections of eight bars, and a bass figure that goes on through all of them), written in a short notation that `band.js` explains and plays on the instruments in `dsp.js`. What each region plays during a fight is in `combat.js`. `node game/tools/scores/hoa.js` composes one theme, `node game/tools/combat.js snow` one of the others. With `CHECK=1` in front, a theme also says how far the tune is above the band, which long notes are outside the chord, and where two held notes rub against each other.

## Contributing

`main` only takes pull requests, and nobody can force-push to it. Fork the repository (or make a branch), run the tests above, and open a pull request; GitHub runs them again and builds the game. New text needs a Chinese and a Japanese line in `game/i18n/`, and it is fine to ask for help with those.

## Releasing

`main` is where changes wait. Merging a pull request into it runs the tests and builds the game, but publishes nothing; the build of every run can be downloaded from its page to try it.

To release, start the `release` workflow by hand on `main`: Actions > release > Run workflow, or `gh workflow run release.yml`. That one run tests and builds `main`, tags it, publishes the zips for the browser and for Windows, and deploys the first it to Cloudflare from `cloudflare/`. It does not wait for the long playtests in the `play` workflow, so look there first.

- **The number** is the top entry of `CHANGELOG.md` or `config/version` in `game/project.godot`, whichever is higher. When neither is above the latest release, the last number goes up by one: after 0.5.0 comes 0.5.1. When nothing has changed for players, the run stops.
- **The notes** are all entries of `CHANGELOG.md` that are newer than the latest release, or a list of the pull requests when there are none.

Co-op rooms run on a small Linux server prepared by `rooms/setup.sh`, which picks up new releases on its own within about ten minutes, once nobody is playing; `/health` on that server shows the version it runs. The Worker can also host rooms in Durable Objects; one line in `cloudflare/prepare.mjs` chooses. To roll back, run the `deploy` workflow with an older version.

To host your own copy, change the name and domains in `cloudflare/wrangler.jsonc`, the room address in `cloudflare/prepare.mjs`, and add `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` to the repository's `production` environment.

## Licence

Code and generated assets: [MIT](LICENSE). Fonts: [SIL Open Font License](game/fonts/OFL.txt).
