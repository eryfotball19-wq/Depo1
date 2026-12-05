extends Control

const Mask = preload("res://assets/ui/profile_portrait.gdshader")
const Art = preload("res://scripts/project_art.gd")

var image: TextureRect
var accent := Color("e4bc7a")
var character_id := ""

func setup(area: Rect2) -> void:
	position = area.position
	size = area.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	image = TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader = Mask
	mask.set_shader_parameter("diameter", size)
	image.material = mask
	add_child(image)

func show_character(entry: Dictionary, ink: Color) -> void:
	if character_id == entry["id"] and accent == ink:
		return
	character_id = str(entry["id"])
	var body: Array = entry["regions"][0]
	var head: Array = entry["head_landmarks"][0]
	var edge := minf(float(body[2]), float(body[3]) * 0.66)
	var x := clampf(float(head[0]) - edge * 0.5, 0, float(body[2]) - edge)
	var y := clampf(float(head[1]) - edge * 0.49, 0, float(body[3]) - edge)
	var crop := AtlasTexture.new()
	crop.atlas = Art.texture(str(entry["texture"]))
	crop.region = Rect2(float(body[0]) + x, float(body[1]) + y, edge, edge)
	crop.filter_clip = true
	image.texture = crop
	accent = ink
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := size.x * 0.5
	draw_circle(center, radius, Color("101825"), true, -1, true)
	draw_circle(center, radius * 0.94, accent.darkened(0.73), true, -1, true)
	draw_arc(center, radius - 1.5, 0, TAU, 64, Color("dbac63"), 2.2, true)
