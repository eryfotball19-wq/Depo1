extends RefCounted

const Art = preload("res://scripts/project_art.gd")
const GROUP_COLORS := [Color("ffc990"), Color("a8e4bb"), Color("a1dbf1")]

static func add(parent: Control, key: String, area: Rect2, ink: Color) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = key.capitalize() + "Icon"
	icon.texture = Art.texture("res://assets/ui/%s.svg" % key)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = area.position
	icon.size = area.size
	icon.self_modulate = ink
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon
