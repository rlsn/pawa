class_name ShopUi
extends CardUi
## What stands on the shelf in front of you, or in the window of the drink machine: the same card the bag shows, and under it the price. The shop goes by where you stand (Pois.near).

const PAY := 50.0              # height of the price under the card

func _ready() -> void: super(); find = _here
func _here() -> Array:
	var n: Dictionary = Game.poi.near if Game.playing and Game.poi != null else {}
	return [n.it, n.buy, Rect2()] if n.has("buy") and not Game.ui_open and Game.player != null and not Game.player.down else []

func _tip_at(w: float, h: float, _dock: float) -> Vector2:
	## Beside the middle, so the thing itself stays in sight.
	card = Rect2(Vector2(minf(size.x * 0.5 + 110.0, size.x - w - 12.0), clampf((size.y - h - PAY) * 0.5, 10.0, maxf(size.y - h - PAY - 18.0, 10.0))), Vector2(w, h)); return card.position

func _draw() -> void:
	if it == null or not Game.poi.near.has("buy"): return
	var S := Vector2(size.x, size.y - PAY - 8.0)
	if it is Dictionary: tip = {"pot": it.pot}; _tooltip(S, 0.0)
	elif it.begins_with("m:"): tip = {"id": it.substr(2)}; _tooltip(S, 0.0)
	else: _plain()
	_price(int(Game.poi.near.cost))

func _plain() -> void:
	## A drink or a heart.
	var q := Pois.info(it); var heart: bool = Game.HEARTS.has(it); var rar := Drops.rank(it); var w := 330.0; var d := Loc.t(q[1]); var dh := Kit.wrap_h(d, w - 44, 17, "body")
	var ls := [["Your max HP", Kit.num(Game.max_hp())]] if heart else [["You have", str(Game.drinks[it])], ["Key", Game.key_name("d%d" % Game.DRINK_KEYS.find(it))]]
	var cells := _cells(ls, w - 44); var h: float = 110.0 + dh + cells[1]; var o := _tip_at(w, h, 0.0); var col: Color = Mods.RARITY_COLOR[rar]
	_tip_box(o, w, h, it, Loc.t(q[0]), col, [[Loc.t(Mods.RARITY_NAME[rar]), col], [Loc.t("Works at once") if heart else Loc.t("Consumable"), q[2] if not heart else Kit.HOT]], d); _grid(o + Vector2(22, 98 + dh), cells[0])

func _price(cost: int) -> void:
	var r := Rect2(card.position + Vector2(0, card.size.y + 8.0), Vector2(card.size.x, PAY)); var can: bool = Game.gold >= cost; var room := Game.can_hold(it); var y := r.get_center().y
	Kit.box(self, r, Color("1b1633"), Kit.q(Drops.rarity(it)), 2, 12); var x := r.position.x + 16.0; x += Kit.key(self, Vector2(x, y), Game.key_name("use"), 1.0, 17) + 12.0
	var t := Kit.num(cost); var tw := Kit.width(t, 24, "num"); Kit.text(self, Vector2(r.end.x - 18, y + 9), t, 24, Kit.SUN if can else Kit.RED, "num", 2); draw_texture_rect(Icons.tex("coin"), Rect2(r.end.x - 18 - tw - 34, y - 13, 26, 26), false)
	Kit.text(self, Vector2(x, y + 7), Loc.t("Buy") if room else Loc.t("Your bag is full"), 20, Color.WHITE if can and room else Kit.DIM, "bold", 0, r.end.x - 18 - tw - 44 - x)
