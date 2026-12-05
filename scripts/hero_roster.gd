extends Control

signal hero_requested(index: int)

const Fantasy = preload("res://scripts/fantasy_menu.gd")
const CharacterStats = preload("res://scripts/character_stats.gd")
const Icons = preload("res://scripts/menu_icons.gd")
const DESIGN_SIZE := Vector2(720, 1280)
const CARD_SIZE := Vector2(304, 242)

var host: CanvasLayer
var content: Control
var back_button: Button
var notice: Label
var cards: Array[Button] = []
var portraits: Array[TextureRect] = []
var halos: Array[TextureRect] = []
var marks: Array[Control] = []
var inks: Array[Color] = []
var selected := 1
var clock := 0.0
var entrance: Tween
var touch_index := -1
var touch_button: Button

func setup(ui: CanvasLayer) -> void:
	host = ui
	name = "HeroRoster"
	z_index = 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("090d19")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	content = Control.new()
	content.size = DESIGN_SIZE
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	Fantasy.stage(content, DESIGN_SIZE, 1.16)
	Fantasy.light(content, Rect2(11, 12, 200, 175), Color(0.41, 0.55, 1, 0.27))
	Icons.add(content, "hero_crest", Rect2(39, 38, 102, 102), Color.WHITE)
	var title := Fantasy.label(host, content, "KAHRAMANLAR", 40, Fantasy.GOLD, Rect2(153, 42, 374, 56), true)
	title.add_theme_font_override("font", host.title_font)
	Fantasy.label(host, content, "KAHRAMANINI SEÇ", 18, Fantasy.MUTED, Rect2(156, 98, 360, 32), true)
	back_button = Fantasy.button(host, content, "‹ ANA MENÜ", Rect2(541, 54, 140, 56), 17)

	for i in host.catalog.size():
		_build_card(i)
	notice = Fantasy.label(host, content, "", 17, Fantasy.IVORY, Rect2(45, 1220, 630, 40), true)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()

func _build_card(index: int) -> void:
	var entry: Dictionary = host.catalog[index]
	var stats: Dictionary = CharacterStats.for_id(str(entry["id"]))
	var ink: Color = stats["profile"]["color"]
	inks.append(ink)
	var at := Vector2(47 + (index % 2) * 322, 165 + (index / 2) * 258)
	var card := Fantasy.button(host, content, "", Rect2(at, CARD_SIZE), 17, ink)
	card.name = str(entry["id"]).capitalize()
	card.tooltip_text = str(entry["name"])
	cards.append(card)
	Fantasy.frame(card, Rect2(Vector2.ZERO, CARD_SIZE), 0.65)
	var halo := Fantasy.light(card, Rect2(47, 4, 210, 202), Color(ink, 0.38))
	halos.append(halo)
	Icons.add(card, "rune_sigil", Rect2(60, 7, 184, 184), Color(ink.lightened(0.25), 0.38))
	Fantasy.light(card, Rect2(54, 162, 196, 39), Color(ink, 0.31))

	var image := TextureRect.new()
	image.position = Vector2(46, 7)
	image.size = Vector2(212, 183)
	host.setup_image(image)
	image.texture = host.make_portrait(entry, false)
	card.add_child(image)
	portraits.append(image)

	var nameplate := Fantasy.panel(host, card, Rect2(12, 190, 280, 41), Color(0.035, 0.047, 0.098, 0.93), Color(ink, 0.43))
	var title := Fantasy.label(host, nameplate, str(entry["name"]), 22, Fantasy.IVORY, Rect2(6, 0, 268, 40), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mark := Fantasy.panel(host, card, Rect2(210, 13, 80, 28), Color("302532"), Color(Fantasy.GOLD, 0.72))
	Icons.add(mark, "check", Rect2(7, 5, 17, 17), Fantasy.GOLD)
	Fantasy.label(host, mark, "SEÇİLİ", 12, Fantasy.GOLD, Rect2(27, 0, 48, 28), true)
	marks.append(mark)
	card.pressed.connect(func(): hero_requested.emit(index))

func set_selected(index: int) -> void:
	selected = index
	for i in cards.size():
		var active := i == index
		var edge: Color = Fantasy.GOLD if active else inks[i]
		var fill := Color(0.12, 0.15, 0.27, 0.93) if active else Color(0.055, 0.069, 0.13, 0.81)
		cards[i].add_theme_stylebox_override("normal", host.style(fill, Color(edge, 0.92 if active else 0.47), 12, 2 if active else 1))
		marks[i].visible = active

func enter() -> void:
	notice.text = ""
	if entrance != null and entrance.is_running():
		entrance.kill()
	entrance = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in cards.size():
		var card := cards[i]
		card.modulate.a = 0.24
		entrance.tween_property(card, "modulate:a", 1.0, 0.27).set_delay(i * 0.033)
	cards[selected].grab_focus()

func _process(delta: float) -> void:
	clock += delta
	for i in portraits.size():
		var pulse := sin(clock * 1.45 + i * 0.73)
		portraits[i].position.y = 7.0 + pulse * 3.5
		halos[i].self_modulate.a = 0.34 + pulse * 0.074

func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())
	_clear_touch()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and touch_index == -1:
			touch_index = event.index
			touch_button = _button_at(event.position)
		elif not event.pressed and event.index == touch_index:
			var item := touch_button
			_clear_touch()
			if not event.canceled and is_instance_valid(item) and item == _button_at(event.position):
				item.pressed.emit()
	elif event is InputEventScreenDrag and event.index == touch_index:
		get_viewport().set_input_as_handled()
		if is_instance_valid(touch_button) and not touch_button.get_global_rect().has_point(event.position):
			touch_button = null

func _button_at(at: Vector2) -> Button:
	if back_button.get_global_rect().has_point(at):
		return back_button
	for item in cards:
		if item.get_global_rect().has_point(at):
			return item
	return null

func _clear_touch() -> void:
	touch_index = -1
	touch_button = null
