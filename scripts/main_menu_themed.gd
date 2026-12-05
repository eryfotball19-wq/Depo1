extends "res://scripts/main_menu_007.gd"
## Code-built main menu. Same public API, actions and touch handling as the
## painted 0.0.7 menu it extends (open_panel, update_profile, buttons[action],
## action_requested ...), but the layout, colours and motion come from
## ui_theme.gd. The painted icons of the old menu art are reused as cut-outs.
## Coordinates use the same 864x1536 board, scaled to fit by _layout().

const UITheme = preload("res://scripts/ui_theme.gd")
const MENU_ART := "res://assets/art/ana_menu_007.png"
const BOARD_W := 864.0

## action, label, icon region on the old menu art.
const LEFT_RAIL := [
	["events", "Etkinlikler", Rect2(40, 240, 80, 80)],
	["quests", "Görevler", Rect2(40, 404, 80, 80)],
	["achievements", "Başarılar", Rect2(40, 566, 80, 80)],
]
const RIGHT_RAIL := [
	["daily", "Günlük", Rect2(749, 235, 80, 80)],
	["chance", "Şans Kutusu", Rect2(746, 410, 90, 90)],
	["season", "Sezon", Rect2(753, 587, 76, 76)],
]
const MODES := [
	["chapters", "BÖLÜMLER", Rect2(34, 1128, 254, 108)],
	["boss", "BOSS", Rect2(307, 1128, 250, 108)],
	["endless", "SONSUZ", Rect2(577, 1128, 255, 108)],
]
const NAV := [
	["character", "Karakter", Rect2(56, 1346, 80, 80)],
	["mastery", "Geliştirme", Rect2(225, 1350, 80, 80)],
	["perks", "Yetenek", Rect2(390, 1348, 88, 88)],
	["inventory", "Envanter", Rect2(561, 1352, 80, 80)],
	["shop", "Mağaza", Rect2(729, 1352, 80, 80)],
]
const BADGES := ["events", "quests", "daily", "character"]

## Soft circular socket for icons cut from the painted menu, hiding the old
## square tile edges. Keeps the node's modulate so entrance fades still work.
const ROUND_SHADER := """
shader_type canvas_item;
uniform vec2 box_size = vec2(80.0);
varying vec2 local_position;
void vertex() { local_position = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float d = length(local_position * 2.0 / box_size - 1.0);
	COLOR = vec4(c.rgb, c.a * (1.0 - smoothstep(0.9, 1.0, d)));
}
"""
## Character sheets carry a faint matte around the figure; the game removes it
## the same way (alpha remap), so the showcase hero has a clean silhouette.
const MATTE_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(c.rgb, smoothstep(0.38, 0.78, texture(TEXTURE, UV).a) * COLOR.a);
}
"""
static var round_shader: Shader
static var matte_shader: Shader

var backdrop_layer: Control
var skin: Control
var entrance: Array = []
var loops: Array[Tween] = []
var hero_image: TextureRect
var hero_name_label: Label
var hero_weapon_label: Label
var next_label: Label
var play_style: StyleBoxFlat
var last_profile: Array = []
var last_currency: Array = []

func setup(ui: CanvasLayer) -> void:
	host = ui
	name = "HomeMenu"
	z_index = 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop_layer = Control.new()
	backdrop_layer.name = "ThemedBackdrop"
	backdrop_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop_layer)
	backdrop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board = Control.new()
	board.size = ART_SIZE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	_build_skin()
	_build_panel()
	_restyle_panel()
	profile_panel = ProfileVIP.new()
	board.add_child(profile_panel)
	profile_panel.setup(host)
	profile_panel.back_button.pressed.connect(close_panel)
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(_cancel_touch)
	visibility_changed.connect(_on_visibility_changed)
	_layout()
	_play_entrance.call_deferred()

# ---------------------------------------------------------------- building

func _build_skin() -> void:
	for tween in loops:
		if tween.is_valid(): tween.kill()
	loops.clear()
	for child in backdrop_layer.get_children(): child.queue_free()
	if is_instance_valid(skin): skin.queue_free()
	skin = Control.new()
	skin.name = "ThemedSkin"
	skin.size = ART_SIZE
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(skin)
	board.move_child(skin, 0)
	entrance.clear()
	buttons.clear()
	balances.clear()
	var p := UITheme.palette()
	_build_backdrop(p)
	_build_embers(p)
	_build_top_bar(p)
	_build_title(p)
	_build_showcase(p)
	_build_rails(p)
	_build_play(p)
	_build_modes(p)
	_build_nav(p)

func _art(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = Art.texture(MENU_ART)
	texture.region = region
	texture.filter_clip = true
	return texture

func _rect(parent: Control, area: Rect2) -> Control:
	var node := Control.new()
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _panel(parent: Control, area: Rect2, style: StyleBox) -> Panel:
	var node := Panel.new()
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", style)
	parent.add_child(node)
	return node

func _text(parent: Control, value: String, size_px: int, ink: Color, area: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER, spacing := 0, bold := true) -> Label:
	var l := UITheme.label(value, size_px, ink, bold, spacing)
	l.position = area.position
	l.size = area.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

func _icon(parent: Control, region: Rect2, area: Rect2, round := true) -> TextureRect:
	var image := TextureRect.new()
	image.texture = _art(region)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	var side := minf(area.size.x, area.size.y)
	image.position = area.position + (area.size - Vector2(side, side)) * 0.5
	image.size = Vector2(side, side)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if round:
		if round_shader == null:
			round_shader = Shader.new(); round_shader.code = ROUND_SHADER
		var mask := ShaderMaterial.new()
		mask.shader = round_shader
		mask.set_shader_parameter("box_size", Vector2(side, side))
		image.material = mask
	parent.add_child(image)
	return image

func _gradient(colors: PackedColorArray, offsets: PackedFloat32Array, radial := false, to := Vector2(0, 1), from := Vector2.ZERO) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = from if from != Vector2.ZERO else Vector2(0.5, 0.5)
		texture.fill_to = to
	else:
		texture.fill_from = from
		texture.fill_to = to
	return texture

func _full_texture(parent: Control, texture: Texture2D, tint := Color.WHITE, cover := false) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_SCALE
	image.modulate = tint
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return image

## Interactive surface: a Button carrying the action name, themed card style
## and hover/press motion. Added to buttons[] so touch and focus keep working.
func _action_button(parent: Control, action: String, area: Rect2, normal: StyleBox, hover: StyleBox, tooltip := "") -> Button:
	var button := Button.new()
	button.name = action
	button.tooltip_text = tooltip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.position = area.position
	button.size = area.size
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_stylebox_override("focus", UITheme.box(Color.TRANSPARENT, Color(UITheme.color("accent_hot"), 0.7), 18, 2))
	parent.add_child(button)
	UITheme.add_motion(button)
	buttons[action] = button
	button.pressed.connect(_on_button.bind(action, button))
	return button

func _card_styles(p: Dictionary, radius := 18) -> Array:
	var normal := UITheme.box(Color(p.panel, 0.86), Color(p.border, 0.9), radius, 2, Color(0, 0, 0, 0.45), 8)
	var hover := UITheme.box(Color(p.panel_alt, 0.95), p.accent, radius, 2, Color(p.glow, 0.35), 12)
	return [normal, hover]

func _badge(parent: Control, at: Vector2) -> void:
	var dot := _panel(parent, Rect2(at, Vector2(18, 18)), UITheme.box(Color("e0362c"), Color("ffd0b8"), 9, 2, Color(1, 0.2, 0.1, 0.5), 5))
	dot.name = "Badge"

func _loop(tween: Tween) -> Tween:
	tween.set_loops()
	loops.append(tween)
	return tween

func _build_backdrop(p: Dictionary) -> void:
	_full_texture(backdrop_layer, Art.texture(p.backdrop), Color(p.bg_tint * 0.62, 1.0), true)
	_full_texture(backdrop_layer, _gradient(
		PackedColorArray([Color(p.bg_top, 0.78), Color(p.bg_top, 0.18), Color(p.bg_bottom, 0.35), Color(p.bg_bottom, 0.96)]),
		PackedFloat32Array([0.0, 0.32, 0.62, 1.0])))
	_full_texture(backdrop_layer, _gradient(
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.78)]),
		PackedFloat32Array([0.0, 0.55, 1.0]), true, Vector2(1.08, 0.5), Vector2(0.5, 0.48)))

func _build_embers(p: Dictionary) -> void:
	var embers := CPUParticles2D.new()
	embers.name = "Embers"
	embers.amount = 42
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.position = Vector2(BOARD_W * 0.5, 1330)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(BOARD_W * 0.55, 60)
	embers.direction = Vector2(0, -1)
	embers.spread = 22.0
	embers.gravity = Vector2(0, -4)
	embers.initial_velocity_min = 22.0
	embers.initial_velocity_max = 62.0
	embers.angular_velocity_min = -40.0
	embers.angular_velocity_max = 40.0
	embers.scale_amount_min = 0.12
	embers.scale_amount_max = 0.34
	embers.texture = _gradient(PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]), PackedFloat32Array([0.0, 1.0]), true, Vector2(1.0, 0.5))
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(p.spark, 0), Color(p.spark, 0.85), Color(p.spark, 0.5), Color(p.spark, 0)])
	embers.color_ramp = ramp
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	embers.material = additive
	skin.add_child(embers)

func _build_top_bar(p: Dictionary) -> void:
	var card_area := Rect2(16, 20, 340, 132)
	var styles := _card_styles(p, 22)
	var card := _action_button(skin, "profile", card_area, styles[0], styles[1], "Profil ve VIP")
	profile_avatar = Avatar.new()
	profile_avatar.setup(Rect2(12, 14, 104, 104))
	card.add_child(profile_avatar)
	_text(card, "ERYFOTBALL", 25, p.accent_hot, Rect2(128, 12, 200, 34), HORIZONTAL_ALIGNMENT_LEFT, 1)
	profile_line = _text(card, "", 18, p.text, Rect2(128, 44, 200, 28), HORIZONTAL_ALIGNMENT_LEFT, 0, false)
	profile_progress = ProgressBar.new()
	profile_progress.position = Vector2(128, 80)
	profile_progress.size = Vector2(124, 14)
	profile_progress.show_percentage = false
	profile_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_progress.add_theme_stylebox_override("background", UITheme.box(Color(0, 0, 0, 0.55), Color(p.border, 0.8), 7, 1))
	profile_progress.add_theme_stylebox_override("fill", UITheme.box(p.accent, p.accent_hot, 7, 1, Color(p.glow, 0.4), 4))
	for style_name in ["background", "fill"]:
		var style: StyleBoxFlat = profile_progress.get_theme_stylebox(style_name)
		style.content_margin_top = 0; style.content_margin_bottom = 0; style.content_margin_left = 0; style.content_margin_right = 0
	card.add_child(profile_progress)
	_panel(card, Rect2(262, 74, 66, 28), UITheme.box(Color(p.primary, 0.95), p.primary_border, 14, 2))
	vip_badge = _text(card, "", 16, p.accent_hot, Rect2(262, 74, 66, 28), HORIZONTAL_ALIGNMENT_CENTER, 1)
	entrance.append(card)
	var pill_styles := [UITheme.box(Color(p.panel, 0.9), Color(p.border, 0.9), 29, 2, Color(0, 0, 0, 0.4), 6), UITheme.box(Color(p.panel_alt, 0.95), p.accent, 29, 2, Color(p.glow, 0.3), 10)]
	for spec in [["gold", "Altın", Rect2(370, 34, 180, 58), Rect2(362, 26, 42, 42)], ["crystal", "Kristal", Rect2(562, 34, 172, 58), Rect2(583, 26, 44, 42)]]:
		var pill := _action_button(skin, spec[0], spec[2], pill_styles[0], pill_styles[1], spec[1])
		_icon(pill, spec[3], Rect2(8, 7, 44, 44))
		var amount := _text(pill, "—", 24, p.text, Rect2(54, 0, pill.size.x - 66, 58), HORIZONTAL_ALIGNMENT_CENTER, 1)
		balances.append(amount)
		entrance.append(pill)
	var gear := _action_button(skin, "settings", Rect2(748, 30, 98, 64), styles[0], styles[1], "Ayarlar")
	_icon(gear, Rect2(798, 21, 50, 47), Rect2(24, 8, 50, 48))
	entrance.append(gear)
	var theme_button := _action_button(skin, "theme", Rect2(748, 102, 98, 46), styles[0], styles[1], "Temayı değiştir")
	_text(theme_button, "TEMA", 17, p.accent, Rect2(0, 0, 98, 46), HORIZONTAL_ALIGNMENT_CENTER, 3)
	entrance.append(theme_button)

func _build_title(p: Dictionary) -> void:
	var holder := _rect(skin, Rect2(0, 168, BOARD_W, 130))
	var floater := _rect(holder, Rect2(0, 0, BOARD_W, 130))
	var title := _text(floater, "CANAVAR KULESİ", 64, p.accent_hot, Rect2(0, 0, BOARD_W, 86), HORIZONTAL_ALIGNMENT_CENTER, 6)
	title.add_theme_color_override("font_outline_color", Color(p.bg_bottom, 0.95))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(p.glow, 0.55))
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 18)
	title.clip_text = false
	var line_color := Color(p.accent, 0.7)
	for x in [110.0, 626.0]:
		var rule := TextureRect.new()
		rule.texture = _gradient(PackedColorArray([Color(line_color, 0), line_color]) if x < 400 else PackedColorArray([line_color, Color(line_color, 0)]), PackedFloat32Array([0.0, 1.0]), false, Vector2(1, 0))
		rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rule.stretch_mode = TextureRect.STRETCH_SCALE
		rule.position = Vector2(x, 103)
		rule.size = Vector2(128, 2)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		floater.add_child(rule)
	_text(floater, "20 KULE  ·  200 BÖLÜM", 19, p.muted, Rect2(0, 88, BOARD_W, 32), HORIZONTAL_ALIGNMENT_CENTER, 6)
	var drift := _loop(floater.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	drift.tween_property(floater, "position:y", -5.0, 2.4)
	drift.tween_property(floater, "position:y", 0.0, 2.4)
	entrance.append(holder)

func _build_showcase(p: Dictionary) -> void:
	var stage := _rect(skin, Rect2(152, 318, 560, 600))
	var halo := TextureRect.new()
	halo.texture = _gradient(PackedColorArray([Color(p.glow, 0.55), Color(p.glow, 0.16), Color(p.glow, 0)]), PackedFloat32Array([0.0, 0.45, 1.0]), true, Vector2(1.0, 0.5))
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.position = Vector2(20, 20)
	halo.size = Vector2(520, 500)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(halo)
	var breathe := _loop(halo.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	breathe.tween_property(halo, "modulate:a", 0.55, 2.2)
	breathe.tween_property(halo, "modulate:a", 1.0, 2.2)
	var pedestal := TextureRect.new()
	pedestal.texture = _gradient(PackedColorArray([Color(p.accent, 0.55), Color(p.accent, 0.12), Color(p.accent, 0)]), PackedFloat32Array([0.0, 0.5, 1.0]), true, Vector2(1.0, 0.5))
	pedestal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pedestal.position = Vector2(90, 452)
	pedestal.size = Vector2(380, 92)
	pedestal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pedestal)
	var contact := TextureRect.new()
	contact.texture = _gradient(PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0)]), PackedFloat32Array([0.0, 1.0]), true, Vector2(1.0, 0.5))
	contact.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	contact.position = Vector2(170, 478)
	contact.size = Vector2(220, 44)
	contact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(contact)
	var bob := _rect(stage, Rect2(100, 60, 360, 440))
	hero_image = TextureRect.new()
	hero_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_image.size = Vector2(360, 440)
	hero_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if matte_shader == null:
		matte_shader = Shader.new(); matte_shader.code = MATTE_SHADER
	var matte := ShaderMaterial.new()
	matte.shader = matte_shader
	hero_image.material = matte
	bob.add_child(hero_image)
	var idle := _loop(bob.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	idle.tween_property(bob, "position:y", 52.0, 1.7)
	idle.tween_property(bob, "position:y", 60.0, 1.7)
	hero_name_label = _text(stage, "", 32, p.accent_hot, Rect2(0, 518, 560, 42), HORIZONTAL_ALIGNMENT_CENTER, 4)
	hero_name_label.add_theme_color_override("font_outline_color", Color(p.bg_bottom, 0.9))
	hero_name_label.add_theme_constant_override("outline_size", 8)
	hero_weapon_label = _text(stage, "", 19, p.muted, Rect2(0, 558, 560, 28), HORIZONTAL_ALIGNMENT_CENTER, 2, false)
	entrance.append(stage)

func _build_rails(p: Dictionary) -> void:
	var styles := _card_styles(p, 20)
	for side in [[LEFT_RAIL, 22.0], [RIGHT_RAIL, 722.0]]:
		var y := 330.0
		for spec in side[0]:
			var button := _action_button(skin, spec[0], Rect2(side[1], y, 120, 132), styles[0], styles[1], spec[1])
			_icon(button, spec[2], Rect2(14, 10, 92, 82))
			_text(button, spec[1], 16, p.text, Rect2(2, 94, 116, 30), HORIZONTAL_ALIGNMENT_CENTER, 0)
			if spec[0] in BADGES: _badge(button, Vector2(100, -6))
			entrance.append(button)
			y += 146.0

func _build_play(p: Dictionary) -> void:
	var play := Button.new()
	play.name = "play"
	play.text = "SAVAŞA BAŞLA"
	play.position = Vector2(122, 930)
	play.size = Vector2(620, 136)
	play.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skin.add_child(play)
	UITheme.style_button(play, true, 30, 50)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = play.get_theme_stylebox(state)
		style.content_margin_bottom = 34
		style.border_width_bottom = 6
	play.add_theme_constant_override("outline_size", 10)
	play.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.0, 0.85))
	play_style = play.get_theme_stylebox("normal")
	var shine := TextureRect.new()
	shine.texture = _gradient(PackedColorArray([Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)]), PackedFloat32Array([0.0, 1.0]))
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.stretch_mode = TextureRect.STRETCH_SCALE
	shine.position = Vector2(10, 8)
	shine.size = Vector2(600, 52)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(shine)
	next_label = _text(play, "", 19, Color(p.accent_hot, 0.9), Rect2(0, 88, 620, 32), HORIZONTAL_ALIGNMENT_CENTER, 2)
	buttons["play"] = play
	play.pressed.connect(_on_button.bind("play", play))
	var pulse := _loop(play.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	pulse.tween_property(play_style, "shadow_size", 26, 1.1)
	pulse.tween_property(play_style, "shadow_size", 10, 1.1)
	entrance.append(play)

func _build_modes(p: Dictionary) -> void:
	var x := 30.0
	for spec in MODES:
		var normal := UITheme.box(Color(p.panel, 0.9), Color(p.border, 0.95), 18, 2, Color(0, 0, 0, 0.5), 8)
		var hover := UITheme.box(Color(p.panel_alt, 0.95), p.accent_hot, 18, 3, Color(p.glow, 0.4), 14)
		var card := _action_button(skin, spec[0], Rect2(x, 1096, 256, 196), normal, hover, spec[1])
		card.clip_contents = true
		var art := TextureRect.new()
		art.texture = _art(spec[2])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.position = Vector2(4, 4)
		art.size = Vector2(248, 136)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(art)
		var fade := TextureRect.new()
		fade.texture = _gradient(PackedColorArray([Color(p.panel, 0), Color(p.panel, 1)]), PackedFloat32Array([0.0, 1.0]))
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.position = Vector2(4, 90)
		fade.size = Vector2(248, 52)
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(fade)
		_text(card, spec[1], 23, p.accent_hot, Rect2(0, 142, 256, 46), HORIZONTAL_ALIGNMENT_CENTER, 4)
		entrance.append(card)
		x += 274.0

func _build_nav(p: Dictionary) -> void:
	var bar_style := UITheme.box(Color(p.panel, 0.96), Color(p.border, 0.9), 0, 0, Color(0, 0, 0, 0.6), 18)
	bar_style.border_width_top = 3
	bar_style.border_color = Color(p.accent, 0.75)
	var bar := _panel(skin, Rect2(-40, 1316, BOARD_W + 80, 260), bar_style)
	entrance.append(bar)
	var width := BOARD_W / NAV.size()
	for i in NAV.size():
		var spec: Array = NAV[i]
		var center: bool = spec[0] == "perks"
		var normal := UITheme.box(Color(p.panel_alt, 0.55) if center else Color(0, 0, 0, 0), Color(p.accent, 0.6) if center else Color(0, 0, 0, 0), 20, 2)
		var hover := UITheme.box(Color(p.panel_alt, 0.95), p.accent, 20, 2, Color(p.glow, 0.3), 10)
		var area := Rect2(i * width + 6, 1326 - (16 if center else 0), width - 12, 196 + (16 if center else 0))
		var button := _action_button(skin, spec[0], area, normal, hover, spec[1])
		_icon(button, spec[2], Rect2((area.size.x - 104) * 0.5, 14, 104, 92))
		_text(button, spec[1], 19, p.accent_hot if center else p.text, Rect2(0, 112 + (16 if center else 0), area.size.x, 32), HORIZONTAL_ALIGNMENT_CENTER, 1)
		if spec[0] in BADGES: _badge(button, Vector2(area.size.x - 30, 8))
		entrance.append(button)

func _restyle_panel() -> void:
	var p := UITheme.palette()
	panel.color = Color(p.bg_bottom, 0.86)
	var box := panel.get_child(0) as Panel
	if box != null:
		box.add_theme_stylebox_override("panel", UITheme.box(p.panel, p.border, 24, 2, Color(0, 0, 0, 0.65), 18))
	UITheme.style_button(primary_button, true, 16, 24)
	UITheme.style_button(secondary_button, false, 16, 22)
	UITheme.style_button(back_button, false, 16, 22)

# ---------------------------------------------------------------- behaviour

func update_profile(entry: Dictionary, progress: Dictionary, threshold: int, rank: int, ink: Color) -> void:
	last_profile = [entry, progress, threshold, rank, ink]
	profile_avatar.character_id = ""
	super.update_profile(entry, progress, threshold, rank, ink)
	var region: Array = entry["regions"][0]
	var body := AtlasTexture.new()
	body.atlas = Art.texture(str(entry["texture"]))
	body.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
	body.filter_clip = true
	hero_image.texture = body
	hero_name_label.text = str(entry["name"]).to_upper()
	var controller = host.get("controller")
	var weapon := ""
	if controller != null and controller.has_method("stats_for_index"):
		var index: int = int(host.get("current"))
		weapon = str(controller.stats_for_index(index, false)["profile"]["name"])
		var chapter: int = maxi(1, int(controller.expansion.data.get("selected", 1)))
		var tower: Dictionary = controller.content.tower((chapter - 1) / 10 + 1)
		next_label.text = "BÖLÜM %03d  ·  %s" % [chapter, str(tower.get("name", "")).to_upper()]
	hero_weapon_label.text = weapon

func update_currency(gold: int, gems: int) -> void:
	last_currency = [gold, gems]
	super.update_currency(gold, gems)

func _on_button(action: String, button: Button) -> void:
	if action == "theme":
		_switch_theme()
		return
	super._on_button(action, button)

## Next palette with a short crossfade; the menu is rebuilt under the cover.
func _switch_theme() -> void:
	UITheme.cycle()
	UITheme.fade_cover(self, 0.14, 0.04, 0.26, func():
		_build_skin()
		_restyle_panel()
		if not last_profile.is_empty(): callv("update_profile", last_profile)
		if not last_currency.is_empty(): update_currency(last_currency[0], last_currency[1])
		_layout()
		_play_entrance())

func _on_visibility_changed() -> void:
	if is_visible_in_tree(): _play_entrance()

func _play_entrance() -> void:
	if is_visible_in_tree(): UITheme.stagger_in(entrance, 0.035, 22.0, 0.34)
