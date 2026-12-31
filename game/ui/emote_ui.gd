class_name EmoteUi
extends RingUi
## The wheel of dances and gestures.
## A short press joins whoever is dancing next to you, even in a dance you have not earned yet, or repeats what you did last.
var last := 0

func stock() -> Array: return Emote.mine()
func face(i) -> Array: return ["e_" + Emote.LIST[i][0], Emote.LIST[i][1], Color.WHITE]
func tapped() -> void: var pal := Emote.partner(Game.player); pick(pal.rig.act if pal else last)
func pick(i) -> void:
	shut(); if i < 0 or i >= Emote.LIST.size(): return
	if Game.player.emote(i) and not Feats.locked(Feats.DANCE, i): last = i
