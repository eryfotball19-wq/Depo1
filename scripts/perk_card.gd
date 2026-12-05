extends Button
## One perk choice on the level-up screen. Category colour, rank pips, badge,
## card ornament and each perk's emblem are native drawing commands.
const UITheme = preload("res://scripts/ui_theme.gd")
const CATEGORY_COLORS := {
	"SALDIRI": Color("ff7a52"),
	"DAYANIKLILIK": Color("5fd8a2"),
	"HAREKET & SİLAH": Color("6cc2ff"),
}
const DEFENSE := ["vitality", "siphon", "renewal", "evasion"]
const MOBILITY := ["stride", "reach", "flight", "multishot", "expanse", "impact"]

var perk_id: String = "force"
var ink := Color("eec779")
var rank: int = 1
var max_rank: int = 3
var rarity: String = "SALDIRI"
var category := Color("ff7a52")
var badge_text: String = "YENİ"
var chip_width: float = 120.0
var badge_width: float = 80.0
var choose_label: Label
var selected: bool = false
## 1 right after the card is picked, fading to 0: a bright flash over the card.
var flash: float = 0.0:
	set(next):
		flash = next
		queue_redraw()

func configure(_host: CanvasLayer, id: String, perk: Dictionary, next_rank: int) -> void:
	perk_id = id; ink = Color(perk["color"]); rank = next_rank; max_rank = int(perk["max"])
	size = Vector2(632, 208); pivot_offset = size * .5
	rarity = "DAYANIKLILIK" if id in DEFENSE else ("HAREKET & SİLAH" if id in MOBILITY else "SALDIRI")
	category = CATEGORY_COLORS[rarity]
	badge_text = "YENİ" if rank <= 1 else ("SON KADEME" if rank >= max_rank else "GÜÇLENDİR")
	var p := UITheme.palette()
	var base: Color = p.panel.lerp(category, .07)
	add_theme_stylebox_override("normal", _card(base, category.darkened(.30), 2, Color(category, .18), 10))
	add_theme_stylebox_override("hover", _card(base.lightened(.05), category.lightened(.15), 2, Color(category, .38), 16))
	add_theme_stylebox_override("pressed", _card(base.lightened(.09), p.accent_hot, 3, Color(p.glow, .45), 18))
	add_theme_stylebox_override("disabled", _card(base, category.darkened(.30), 2, Color(category, .18), 10))
	add_theme_stylebox_override("focus", UITheme.box(Color.TRANSPARENT, Color(p.accent_hot, .7), 18, 2))
	var chip := add_text(rarity, 13, category.lightened(.30), Vector2(180, 18), Vector2(300, 26), true, 2)
	chip_width = chip.get_minimum_size().x + 26
	var badge := add_text(badge_text, 12, p.accent_hot, Vector2(330, 18), Vector2(270, 26), true, 2)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge_width = badge.get_minimum_size().x + 24
	badge.position.x = 610 - 12 - 270
	add_text(perk["name"], 30, p.text, Vector2(168, 50), Vector2(430, 46), true)
	var info := add_text(perk["description"], 19, p.text.lerp(p.muted, .35), Vector2(168, 100), Vector2(430, 56), false)
	info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_text("KADEME %d / %d" % [rank, max_rank], 13, p.muted, Vector2(176 + max_rank * 22, 170), Vector2(200, 26), true, 1)
	choose_label = add_text("SEÇ  ›", 16, p.accent, Vector2(470, 170), Vector2(130, 26), true, 2)
	choose_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if not has_meta("press_tween"): set_meta("press_tween", false) # ui_theme reads it with get_meta(key, null)
	UITheme.add_motion(self)
	mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)

func _card(bg: Color, edge: Color, width: int, glow: Color, glow_size: int) -> StyleBoxFlat:
	return UITheme.box(bg, edge, 18, width, glow, glow_size)

func add_text(value: String, font_size: int, color: Color, at: Vector2, extent: Vector2, bold: bool, spacing: int = 0) -> Label:
	var item: Label = UITheme.label(value, font_size, color, bold, spacing)
	item.position = at; item.size = extent; item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if font_size >= 19 and not bold else TextServer.AUTOWRAP_OFF
	add_child(item); return item

## Visual confirmation that this card was the one picked.
func mark_selected() -> void:
	selected = true
	var p := UITheme.palette()
	add_theme_stylebox_override("disabled", _card(p.panel_alt.lerp(category, .16), p.accent_hot, 3, Color(p.glow, .65), 26))
	choose_label.text = "SEÇİLDİ"; choose_label.add_theme_color_override("font_color", p.accent_hot)
	flash = 1.0
	create_tween().tween_property(self, "flash", 0.0, .32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func line(a: Vector2, b: Vector2, width: float = 3.0) -> void: draw_line(a, b, ink.lightened(.2), width, true)
func arrow(a: Vector2, b: Vector2) -> void:
	line(a, b); var d: Vector2 = (a - b).normalized(); line(b, b + d.rotated(.65) * 12); line(b, b + d.rotated(-.65) * 12)

func _pill(rect: Rect2, fill: Color, edge: Color) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = fill; s.border_color = edge; s.set_border_width_all(1)
	s.set_corner_radius_all(int(rect.size.y * .5)); s.anti_aliasing = true
	draw_style_box(s, rect)

func _draw() -> void:
	var p := UITheme.palette()
	# Category strip down the left edge.
	var strip := StyleBoxFlat.new(); strip.bg_color = Color(category, .92)
	strip.corner_radius_top_left = 16; strip.corner_radius_bottom_left = 16; strip.anti_aliasing = true
	draw_style_box(strip, Rect2(2, 2, 7, size.y - 4))
	# Soft category wash behind the header row.
	draw_rect(Rect2(10, 2, size.x - 12, 50), Color(category, .05))
	# Corner inlays.
	var trim := Color(p.accent, .40)
	for x in [24.0, size.x - 12.0]:
		var sx: float = 1.0 if x < 100 else -1.0
		for y in [12.0, size.y - 12.0]:
			var sy: float = 1.0 if y < 100 else -1.0
			draw_polyline(PackedVector2Array([Vector2(x, y + 16 * sy), Vector2(x, y), Vector2(x + 18 * sx, y)]), trim, 1.4, true)
	# Category chip and badge.
	_pill(Rect2(167, 18, chip_width, 26), Color(category, .16), Color(category, .55))
	var badge_color: Color = p.glow if rank >= max_rank and max_rank > 1 else p.accent
	_pill(Rect2(610 - badge_width, 18, badge_width, 26), Color(badge_color, .14), Color(badge_color, .55))
	draw_line(Vector2(168, 158), Vector2(598, 158), Color(category, .20), 1, true)
	# Rank pips: owned ranks, the rank this pick grants (bright), remaining ranks.
	for k in max_rank:
		var c := Vector2(180 + k * 22, 183)
		var diamond := PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)])
		if k < rank - 1:
			draw_colored_polygon(diamond, category)
		elif k == rank - 1:
			draw_circle(c, 11, Color(p.glow, .22), true, -1, true)
			draw_colored_polygon(diamond, p.accent_hot)
		else:
			diamond.append(diamond[0]); draw_polyline(diamond, Color(p.muted, .55), 1.3, true)
	# Emblem seal.
	var center := Vector2(88, 104)
	draw_circle(center, 62, Color(category, .07), true, -1, true)
	draw_arc(center, 57, 0, TAU, 64, Color(category, .30), 1.2, true)
	draw_arc(center, 62, -PI * .85, -PI * .15, 32, Color(p.accent, .35), 1.6, true)
	var seal := PackedVector2Array([center + Vector2(0, -50), center + Vector2(44, -25), center + Vector2(44, 25), center + Vector2(0, 50), center + Vector2(-44, 25), center + Vector2(-44, -25)])
	draw_colored_polygon(seal, p.bg_bottom.lerp(category, .10)); seal.append(seal[0]); draw_polyline(seal, Color(ink, .85), 1.8, true)
	draw_set_transform(center)
	match perk_id:
		"force":
			arrow(Vector2(-24, 22), Vector2(24, -22)); line(Vector2(-17, -2), Vector2(1, 16), 4); line(Vector2(-28, 20), Vector2(-19, 29), 5)
		"haste":
			for x in [-19.0, 4.0]: draw_polyline(PackedVector2Array([Vector2(x - 5, -20), Vector2(x + 13, 0), Vector2(x - 5, 20)]), ink, 4, true)
		"vitality", "siphon", "renewal":
			var heart := PackedVector2Array([Vector2(0, 24), Vector2(-25, -2), Vector2(-25, -15), Vector2(-14, -23), Vector2(-5, -22), Vector2(0, -16), Vector2(5, -22), Vector2(14, -23), Vector2(25, -15), Vector2(25, -2)])
			draw_colored_polygon(heart, ink.darkened(.3)); draw_polyline(heart, ink, 2, true)
			if perk_id == "vitality": line(Vector2(-10, -2), Vector2(10, -2), 4); line(Vector2(0, -12), Vector2(0, 8), 4)
			elif perk_id == "siphon": draw_arc(Vector2.ZERO, 34, .1, PI * 1.9, 36, ink, 2, true); arrow(Vector2(28, 18), Vector2(33, 0))
			else: line(Vector2(-9, 0), Vector2(9, 0), 3); line(Vector2(0, -9), Vector2(0, 9), 3)
		"focus", "execution":
			draw_arc(Vector2.ZERO, 23, 0, TAU, 48, ink, 2, true); draw_circle(Vector2.ZERO, 8, ink, true, -1, true)
			for d in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]: line(d * 16, d * 32, 2)
			if perk_id == "execution": line(Vector2(-22, 22), Vector2(22, -22), 4)
		"breaker":
			var shield := PackedVector2Array([Vector2(-24, -24), Vector2(24, -24), Vector2(21, 10), Vector2(0, 29), Vector2(-21, 10), Vector2(-24, -24)])
			draw_polyline(shield, ink, 3, true); draw_polyline(PackedVector2Array([Vector2(6, -23), Vector2(-6, -5), Vector2(6, 2), Vector2(-6, 25)]), ink.lightened(.4), 3, true)
		"piercing":
			line(Vector2(-12, -29), Vector2(-12, 28), 2); line(Vector2(12, -29), Vector2(12, 28), 2); arrow(Vector2(-31, 10), Vector2(31, -10))
		"evasion", "stride":
			draw_polyline(PackedVector2Array([Vector2(-6, -24), Vector2(-12, 6), Vector2(22, 19), Vector2(27, 26), Vector2(-19, 26), Vector2(-24, 14), Vector2(-18, -24)]), ink, 3, true)
			line(Vector2(-31, 0), Vector2(-17, 0), 2); line(Vector2(-33, 10), Vector2(-21, 10), 2)
		"reach", "flight":
			arrow(Vector2(-28, 0), Vector2(29, 0)); line(Vector2(-23, -13), Vector2(-5, -13), 2); line(Vector2(-25, 13), Vector2(-7, 13), 2)
			if perk_id == "reach": line(Vector2(29, -21), Vector2(29, 21), 2)
		"multishot":
			for y in [-19.0, 0.0, 19.0]: arrow(Vector2(-28, y * .55), Vector2(27, y))
		"expanse":
			draw_circle(Vector2.ZERO, 7, ink, true, -1, true)
			for angle in 6: var d := Vector2.RIGHT.rotated(float(angle) * TAU / 6); arrow(d * 13, d * 33)
		"impact":
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -30), Vector2(15, -30), Vector2(9, 1), Vector2(26, 1), Vector2(-4, 32), Vector2(-1, 9), Vector2(-20, 9)]), ink)
	draw_set_transform(Vector2.ZERO)
	if flash > 0.0:
		var glare := StyleBoxFlat.new(); glare.bg_color = Color(p.accent_hot, .28 * flash); glare.set_corner_radius_all(18); glare.anti_aliasing = true
		draw_style_box(glare, Rect2(Vector2.ZERO, size))
