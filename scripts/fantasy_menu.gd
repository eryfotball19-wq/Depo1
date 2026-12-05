extends RefCounted

const Art = preload("res://scripts/project_art.gd")
const Icons = preload("res://scripts/menu_icons.gd")
const Ambience = preload("res://scripts/menu_ambience.gd")
const GalleryShader = preload("res://assets/ui/gallery_light.gdshader")
const GOLD := Color("ffdda0")
const IVORY := Color("fff4db")
const MUTED := Color("c2c6dd")
const INK := Color("101426")
const GROUPS := [Color("ffd187"), Color("88edcf"), Color("b5b4ff")]
const GROUP_ICONS := ["attack", "armor_pen", "move"]

static var glow_texture: GradientTexture2D

static func stage(parent: Control, extent: Vector2, exposure := 1.0) -> Control:
	var scene := Control.new()
	scene.name = "MoonGallery"
	scene.size = extent
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(scene)
	var image := TextureRect.new()
	image.texture = Art.texture("res://assets/art/menu_moon_gallery.webp")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.size = extent
	var material := ShaderMaterial.new()
	material.shader = GalleryShader
	material.set_shader_parameter("exposure", exposure)
	image.material = material
	scene.add_child(image)
	var ambience := Ambience.new()
	ambience.use_gallery()
	ambience.scale = extent / Vector2(864, 1536)
	scene.add_child(ambience)
	return scene

static func frame(parent: Control, area: Rect2, opacity := 0.84) -> Panel:
	var ornament := Panel.new()
	ornament.position = area.position
	ornament.size = area.size
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := StyleBoxTexture.new()
	border.texture = Art.texture("res://assets/ui/ornate_frame.svg")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		border.set_texture_margin(side, 26.0)
	border.draw_center = false
	border.modulate_color = Color(1.0, 1.0, 1.0, opacity)
	ornament.add_theme_stylebox_override("panel", border)
	parent.add_child(ornament)
	return ornament

static func panel(host: CanvasLayer, parent: Control, area: Rect2, fill: Color, edge: Color) -> Panel:
	var item := Panel.new()
	item.position = area.position
	item.size = area.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface: StyleBoxFlat = host.style(fill, edge, 12)
	surface.shadow_color = Color(0, 0, 0.025, 0.55)
	surface.shadow_size = 7
	surface.shadow_offset = Vector2(0, 4)
	item.add_theme_stylebox_override("panel", surface)
	parent.add_child(item)
	return item

static func label(host: CanvasLayer, parent: Control, value: String, font_size: int, ink: Color, area: Rect2, bold := false) -> Label:
	var item: Label = host.make_label(value, font_size, ink, bold)
	item.position = area.position
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.size = area.size
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_color_override("font_shadow_color", Color(0.02, 0.015, 0.04, 0.92))
	item.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(item)
	return item

static func skin_button(host: CanvasLayer, item: Button, ink: Color = GOLD, highlight := false) -> void:
	var base := Color("49302d") if highlight else Color("1b2139")
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_color_override("font_color", IVORY)
	item.add_theme_color_override("font_hover_color", Color.WHITE)
	item.add_theme_color_override("font_pressed_color", GOLD)
	item.add_theme_color_override("font_disabled_color", Color("9c9bad"))
	item.add_theme_stylebox_override("normal", host.style(base, ink.darkened(0.30), 11, 2 if highlight else 1))
	item.add_theme_stylebox_override("hover", host.style(base.lightened(0.16), ink, 11, 2))
	item.add_theme_stylebox_override("pressed", host.style(base.darkened(0.24), ink.lightened(0.28), 11, 2))
	item.add_theme_stylebox_override("disabled", host.style(Color("191c2c"), Color("404055"), 11))
	item.add_theme_stylebox_override("focus", host.style(Color.TRANSPARENT, Color(ink, 0.77), 11, 2))

static func button(host: CanvasLayer, parent: Control, value: String, area: Rect2, font_size := 20, ink: Color = GOLD, highlight := false) -> Button:
	var item := Button.new()
	item.text = value
	item.position = area.position
	item.size = area.size
	skin_button(host, item, ink, highlight)
	item.add_theme_font_override("font", host.ui_bold)
	item.add_theme_font_size_override("font_size", font_size)
	parent.add_child(item)
	return item

static func light(parent: Control, area: Rect2, tint: Color) -> TextureRect:
	if glow_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.64, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color.TRANSPARENT])
		glow_texture = GradientTexture2D.new()
		glow_texture.width = 96
		glow_texture.height = 96
		glow_texture.gradient = gradient
		glow_texture.fill = GradientTexture2D.FILL_RADIAL
		glow_texture.fill_from = Vector2(0.5, 0.5)
		glow_texture.fill_to = Vector2(1.0, 0.5)
	var light := TextureRect.new()
	light.texture = glow_texture
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.position = area.position
	light.size = area.size
	light.self_modulate = tint
	parent.add_child(light)
	return light

static func seal(parent: Control, key: String, area: Rect2, ink: Color) -> TextureRect:
	light(parent, area.grow(5.0), Color(ink, 0.24))
	Icons.add(parent, "rune_sigil", area, Color(ink, 0.74))
	return Icons.add(parent, key, area.grow(-area.size.x * 0.22), ink)
