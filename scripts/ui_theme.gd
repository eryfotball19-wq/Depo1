extends RefCounted
## Shared visual identity for every menu and overlay: palettes, button and
## panel styles, typography helpers and small animation helpers. Everything is
## built in code so no extra theme resource has to be found or kept in sync.
##
## Typography: the project ships its own UI fonts (assets/fonts/ui_bold.ttf,
## ui_regular.ttf). Recommended free display fonts for this dark-fantasy tower
## theme are "Cinzel Decorative" (logo), "Cinzel" (headings) and "Nunito" (body)
## from Google Fonts; drop them into assets/fonts and point FONT_* below at them.

const Art = preload("res://scripts/project_art.gd")
const FONT_BOLD := "res://assets/fonts/ui_bold.ttf"
const FONT_REGULAR := "res://assets/fonts/ui_regular.ttf"
const SAVE_PATH := "user://ui_theme.cfg"

const ORDER: Array[String] = ["gece", "kor", "orman", "buz"]
const THEMES := {
	"gece": {
		"name": "Gece Kalesi",
		"backdrop": "res://assets/quality_0092/thumbs/golge.png",
		"bg_top": Color("0c1230"), "bg_bottom": Color("04050b"), "bg_tint": Color(0.62, 0.68, 1.0),
		"panel": Color("10162b"), "panel_alt": Color("19213d"), "border": Color("6d5a3a"),
		"accent": Color("f2c46b"), "accent_hot": Color("ffe3a3"), "glow": Color("ffb44a"),
		"primary": Color("9b2320"), "primary_hot": Color("c5372a"), "primary_border": Color("ffd27a"),
		"text": Color("f4ecd8"), "muted": Color("a8aac0"), "spark": Color("ffb35c"),
	},
	"kor": {
		"name": "Kor Ateşi",
		"backdrop": "res://assets/quality_0092/thumbs/lav.png",
		"bg_top": Color("2a0b07"), "bg_bottom": Color("0b0303"), "bg_tint": Color(1.0, 0.66, 0.52),
		"panel": Color("1e0d0b"), "panel_alt": Color("2d1410"), "border": Color("8a4a26"),
		"accent": Color("ffb347"), "accent_hot": Color("ffd68a"), "glow": Color("ff6a2b"),
		"primary": Color("b3301a"), "primary_hot": Color("e04a22"), "primary_border": Color("ffcf73"),
		"text": Color("fbe9d8"), "muted": Color("c3a598"), "spark": Color("ff8a3d"),
	},
	"orman": {
		"name": "Zümrüt Orman",
		"backdrop": "res://assets/quality_0092/thumbs/mantar.png",
		"bg_top": Color("0b2016"), "bg_bottom": Color("030a06"), "bg_tint": Color(0.7, 1.0, 0.75),
		"panel": Color("0e1d16"), "panel_alt": Color("163024"), "border": Color("5f7a45"),
		"accent": Color("d9e58a"), "accent_hot": Color("f2ffb8"), "glow": Color("8be07a"),
		"primary": Color("2f7a3a"), "primary_hot": Color("3f9b4a"), "primary_border": Color("e9f2a4"),
		"text": Color("eef6e4"), "muted": Color("a4b8a2"), "spark": Color("b8ff8a"),
	},
	"buz": {
		"name": "Buz Tahtı",
		"backdrop": "res://assets/quality_0092/thumbs/buz.png",
		"bg_top": Color("0a2236"), "bg_bottom": Color("030912"), "bg_tint": Color(0.72, 0.9, 1.0),
		"panel": Color("0d1b2a"), "panel_alt": Color("142b40"), "border": Color("5a86a8"),
		"accent": Color("9fe3ff"), "accent_hot": Color("dff6ff"), "glow": Color("6fd2ff"),
		"primary": Color("1f5f93"), "primary_hot": Color("2b7cbf"), "primary_border": Color("c9f0ff"),
		"text": Color("eaf6ff"), "muted": Color("9db5c8"), "spark": Color("bfeaff"),
	},
}

static var current_id: String = ""
static var _fonts: Dictionary = {}

## Active palette. Loads the saved choice the first time it is asked for.
static func palette() -> Dictionary:
	if current_id == "":
		var config := ConfigFile.new()
		current_id = str(config.get_value("ui", "theme", "gece")) if config.load(SAVE_PATH) == OK else "gece"
		if not THEMES.has(current_id): current_id = "gece"
	return THEMES[current_id]

static func color(key: String) -> Color:
	return palette()[key]

static func set_theme(id: String) -> void:
	if not THEMES.has(id): return
	current_id = id
	var config := ConfigFile.new()
	config.set_value("ui", "theme", id)
	config.save(SAVE_PATH)

## Advances to the next palette and returns its id.
static func cycle() -> String:
	palette()
	set_theme(ORDER[(ORDER.find(current_id) + 1) % ORDER.size()])
	return current_id

static func font(bold: bool = true) -> Font:
	var path := FONT_BOLD if bold else FONT_REGULAR
	if not _fonts.has(path): _fonts[path] = Art.font(path)
	return _fonts[path]

## A font with extra letter spacing, for logos and section headings.
static func spaced_font(spacing: int, bold: bool = true) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = font(bold)
	variation.spacing_glyph = spacing
	return variation

static func label(text: String, size: int, ink: Color, bold: bool = true, spacing: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", spaced_font(spacing, bold) if spacing != 0 else font(bold))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func box(bg: Color, border: Color, radius: int = 16, border_width: int = 2, glow: Color = Color.TRANSPARENT, glow_size: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18; s.content_margin_right = 18
	s.content_margin_top = 10; s.content_margin_bottom = 10
	s.anti_aliasing = true
	if glow_size > 0:
		s.shadow_color = glow
		s.shadow_size = glow_size
	return s

## Normal / hover / pressed / focus / disabled styles for a themed button.
## primary = the dominant call to action (Play), otherwise a secondary button.
static func style_button(button: Button, primary: bool = false, radius: int = 16, font_size: int = 24) -> void:
	var p := palette()
	var bg: Color = p.primary if primary else p.panel_alt
	var hot: Color = p.primary_hot if primary else p.panel_alt.lightened(0.12)
	var edge: Color = p.primary_border if primary else p.border
	button.add_theme_stylebox_override("normal", box(bg, edge, radius, 3 if primary else 2, Color(p.glow, 0.35 if primary else 0.0), 14 if primary else 0))
	button.add_theme_stylebox_override("hover", box(hot, p.accent_hot, radius, 3 if primary else 2, Color(p.glow, 0.55 if primary else 0.25), 20 if primary else 8))
	button.add_theme_stylebox_override("pressed", box(bg.darkened(0.2), p.accent_hot, radius, 3, Color(p.glow, 0.3), 6))
	button.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color(p.accent_hot, 0.8), radius, 2))
	button.add_theme_stylebox_override("disabled", box(bg.darkened(0.45), Color(edge, 0.35), radius, 2))
	button.add_theme_font_override("font", spaced_font(2 if primary else 1))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", p.accent_hot if primary else p.text)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", p.accent_hot)
	button.add_theme_color_override("font_disabled_color", p.muted.darkened(0.3))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	button.add_theme_constant_override("outline_size", 4 if primary else 0)
	add_motion(button)

## Hover grows the button slightly, press squeezes it; both ease smoothly.
static func add_motion(button: Control) -> void:
	if button.has_meta("ui_motion"): return
	button.set_meta("ui_motion", true)
	var center := func(): button.pivot_offset = button.size * 0.5
	button.resized.connect(center); center.call()
	button.mouse_entered.connect(func(): tween_scale(button, Vector2.ONE * 1.04, 0.12))
	button.mouse_exited.connect(func(): tween_scale(button, Vector2.ONE, 0.14))
	if button is BaseButton:
		button.button_down.connect(func(): tween_scale(button, Vector2.ONE * 0.95, 0.06))
		button.button_up.connect(func(): tween_scale(button, Vector2.ONE * (1.04 if button.is_hovered() else 1.0), 0.18, Tween.TRANS_BACK))

static func tween_scale(node: Control, target: Vector2, time: float, transition: Tween.TransitionType = Tween.TRANS_QUAD) -> void:
	var previous = node.get_meta("press_tween") if node.has_meta("press_tween") else null
	if previous is Tween and previous.is_valid(): previous.kill()
	if not node.is_inside_tree(): node.scale = target; return
	var tween := node.create_tween().set_trans(transition).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", target, time)
	node.set_meta("press_tween", tween)

## Staggered entrance: each node fades in and rises a little, one after another.
## Nodes remember their resting position, so replaying the entrance is safe.
static func stagger_in(nodes: Array, step: float = 0.045, rise: float = 26.0, time: float = 0.32) -> void:
	for i in nodes.size():
		var node: CanvasItem = nodes[i]
		if not is_instance_valid(node) or not node.is_inside_tree(): continue
		var previous = node.get_meta("enter_tween") if node.has_meta("enter_tween") else null
		if previous is Tween and previous.is_valid(): previous.kill()
		if node is Control:
			if not node.has_meta("rest_position"): node.set_meta("rest_position", node.position)
			var rest: Vector2 = node.get_meta("rest_position")
			node.position = rest + Vector2(0, rise)
		node.modulate.a = 0.0
		var tween := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, "modulate:a", 1.0, time).set_delay(i * step)
		if node is Control:
			tween.tween_property(node, "position", node.get_meta("rest_position"), time + 0.08).set_delay(i * step)
		node.set_meta("enter_tween", tween)

## Full-screen fade used for scene changes (menu -> battle and back).
static func fade_cover(parent: Control, fade_in_time: float, hold: float, fade_out_time: float, on_covered: Callable = Callable()) -> void:
	var cover := ColorRect.new()
	cover.name = "ThemeFade"
	cover.color = Color(0, 0, 0, 1)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.z_index = 60
	cover.modulate.a = 0.0
	parent.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := cover.create_tween()
	tween.tween_property(cover, "modulate:a", 1.0, fade_in_time).set_trans(Tween.TRANS_SINE)
	if on_covered.is_valid(): tween.tween_callback(on_covered)
	tween.tween_interval(hold)
	tween.tween_property(cover, "modulate:a", 0.0, fade_out_time).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(cover.queue_free)
