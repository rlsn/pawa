class_name Tale
extends RefCounted
## The story of one of the cast (core/tales/<name>.gd), and what the game has to know about the fight against them. Story reads the constants of the file once:
##   WHO     who speaks in it: id -> {n name, title, sub what they stand for, c colour, pitch, guise (their model, see Guise), hint where to find them, big size as a boss}
##   SCENES  id -> {at, say: [[who, line], ...], need, mood, echo, first}, see Story
##   PLACE   what the places in "at" are called in The Margins
##   BARKS   who -> {when: [line, ...]}, short things that need not be found
##   WEAR    who -> [[slot, which one, bark], ...], what they remark on
##   END     the scene that brings their story home. After it some runs show them as they are then ("mood": "home")
##   BOSS    boss type -> {file, guest, acts, ink, ammo, info, counter, shared, crew, tune, anger}: only what differs, see Story.wake
## The rest is up to them:
var id := ""                   # the name of the file

func step(_dt: float) -> void: pass                                     # every frame while somebody plays
func tick() -> void: pass                                               # twice a second, on every screen. Net.is_host may cue scenes, see Story.cue
func fell(_b: Boss) -> void: pass                                       # host: a boss is beaten
func lost(_b: Boss) -> void: pass                                       # the run is over. The boss it ended with, or null
func heard(_scene: String) -> void: pass                                # one of their scenes begins, on every screen
func can(_scene: String) -> bool: return true                           # does it make sense now?
func waits(_f: String) -> bool: return false                             # is there something left to say that is only true while that tale has not come home?
func offer(_p: Player, _d: float, near: Dictionary) -> Dictionary: return near      # something to press F for, nearer than _d
func use(_near: Dictionary) -> bool: return false                       # F was pressed. True if it was for them
func ask(_from: int, _op: String, _a: Array) -> void: pass              # host: a player wants something, see Story.ask
func tell(_op: String, _a: Array) -> void: pass                         # everybody: the host says something, see Story.tell_all
func place(who: String, k: String) -> String: return who + "." + k      # where they say it ("dare", "bow"). Whoever changes during a run may have more places than one
func talk(who: String) -> void: Story.chat(who)                         # F on somebody who stands around (Story.visit)
func busy(_who: String) -> bool: return false                            # are they somewhere else, although it is time for them to wait in their arena (Story.BEHIND)?
func clear() -> void: pass                                              # a new page: whatever stood around is gone
