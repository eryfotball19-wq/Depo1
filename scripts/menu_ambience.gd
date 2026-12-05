extends Control

var clock := 0.0
var glow: GradientTexture2D
var sparks: Array[Vector4] = []
var drift_area := Rect2(152, 285, 570, 805)
var lights := [
	[Vector2(648, 167), Vector2(230, 212), Color("87c9ff"), 0.10, 0.046, 0.55, 0.0],
	[Vector2(201, 329), Vector2(98, 125), Color("ff9433"), 0.19, 0.07, 3.4, 0.0],
	[Vector2(119, 848), Vector2(142, 138), Color("ff8730"), 0.24, 0.07, 3.6, 1.4],
	[Vector2(430, 1068), Vector2(252, 119), Color("ffad2b"), 0.22, 0.13, 1.6, 0.0],
]

func use_gallery() -> void:
	drift_area = Rect2(24, 172, 816, 1215)
	lights = [
		[Vector2(672, 202), Vector2(260, 242), Color("90aaff"), 0.09, 0.035, 0.46, 0.0],
		[Vector2(42, 532), Vector2(106, 142), Color("ffaa52"), 0.18, 0.07, 3.7, 0.0],
		[Vector2(825, 532), Vector2(106, 142), Color("ffaa52"), 0.17, 0.06, 3.1, 0.9],
	]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.28, 0.64, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.11), Color(1, 1, 1, 0)])
	glow = GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.gradient = falloff
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var random := RandomNumberGenerator.new()
	random.seed = 71
	for i in 32:
		sparks.append(Vector4(random.randf(), random.randf(), random.randf_range(11, 28), random.randf_range(1.2, 2.9)))
	visibility_changed.connect(_sync_processing)
	_sync_processing()

func _sync_processing() -> void:
	set_process(is_visible_in_tree())

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for light in lights:
		light_at(light[0], light[1], Color(light[2], light[3] + sin(clock * light[5] + light[6]) * light[4]))
	for i in sparks.size():
		var seed := sparks[i]
		var rise := fposmod(seed.y * drift_area.size.y + clock * seed.z, drift_area.size.y) / drift_area.size.y
		var x := drift_area.position.x + seed.x * drift_area.size.x + sin(clock * 0.65 + i) * 20.0
		var at := Vector2(x, drift_area.end.y - rise * drift_area.size.y)
		var intensity := (0.22 + 0.54 * pow(sin(clock * 0.91 + i * 1.4), 2.0)) * sin(rise * PI)
		var ink := Color("ffc279") if i % 3 != 0 else Color("8ecfff")
		light_at(at, Vector2.ONE * seed.w * 9.0, Color(ink, intensity * 0.38))
		draw_circle(at, seed.w * 0.66, Color(ink, intensity), true, -1, true)

func light_at(at: Vector2, diameter: Vector2, ink: Color) -> void:
	if glow != null:
		draw_texture_rect(glow, Rect2(at - diameter * 0.5, diameter), false, ink)
