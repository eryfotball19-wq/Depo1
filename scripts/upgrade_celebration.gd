extends Control

const Fantasy = preload("res://scripts/fantasy_menu.gd")
const Icons = preload("res://scripts/menu_icons.gd")
const ORIGIN := Vector2(360, 505)
const DURATION := 1.55

var elapsed := 0.0
var tint := Fantasy.GOLD
var plaque: Panel

func present(host: CanvasLayer, key: String, title: String, comparison: String, rank: int, ink: Color) -> void:
	name = "MasteryCelebration"
	size = Vector2(720, 1280)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint = ink.lerp(Fantasy.GOLD, 0.5)
	plaque = Fantasy.panel(host, self, Rect2(88, 403, 544, 278), Color(0.04, 0.033, 0.085, 0.97), Color(tint, 0.98))
	Fantasy.frame(plaque, Rect2(0, 0, 544, 278), 1.0)
	Fantasy.light(plaque, Rect2(129, -105, 286, 234), Color(tint, 0.69))
	Icons.add(plaque, "forge_crest", Rect2(207, -59, 130, 130), Color.WHITE)
	Fantasy.seal(plaque, key, Rect2(28, 118, 87, 87), tint)
	_centered(host, "USTALIK GÜÇLENDİ", 23, tint, Rect2(30, 79, 484, 35))
	_centered(host, title, 26, Fantasy.IVORY, Rect2(111, 123, 400, 42))
	_centered(host, comparison, 35, tint, Rect2(111, 165, 400, 54))
	_centered(host, "KADEME  %d" % rank, 17, Fantasy.MUTED, Rect2(111, 222, 400, 34))
	plaque.pivot_offset = plaque.size * 0.5
	plaque.modulate.a = 0.0
	plaque.scale = Vector2.ONE * 0.9

func _centered(host: CanvasLayer, value: String, font_size: int, ink: Color, area: Rect2) -> void:
	var item := Fantasy.label(host, plaque, value, font_size, ink, area, true)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		queue_free()
		return
	var arrival := smoothstep(0.0, 0.19, elapsed)
	plaque.modulate.a = arrival * (1.0 - smoothstep(1.10, DURATION, elapsed))
	plaque.scale = Vector2.ONE * (0.89 + 0.11 * arrival + sin(arrival * PI) * 0.07)
	queue_redraw()

func _draw() -> void:
	var wave := minf(elapsed / 0.92, 1.0)
	var energy := pow(1.0 - wave, 1.45)
	var reach := 74.0 + 356.0 * (1.0 - pow(1.0 - wave, 2.15))
	draw_arc(ORIGIN, reach, -0.09 + wave, TAU - 0.09 + wave, 80, Color(tint, energy * 0.8), 3.0, true)
	draw_arc(ORIGIN, reach * 0.81, -wave, TAU - wave, 72, Color("fff1c7", energy * 0.48), 1.5, true)
	for i in 34:
		var angle := i * 2.399963
		var direction := Vector2.from_angle(angle)
		var distance := (reach - 28.0) * (0.72 + 0.33 * sin(i * 4.6)) + 60.0
		var point := ORIGIN + direction * distance + Vector2(0, elapsed * -34.0)
		var core := Color(tint.lightened(0.3), energy * (0.52 + 0.43 * sin(i * 0.73) ** 2))
		draw_line(point - direction * (13.0 + 9.0 * energy), point, Color(tint, core.a * 0.54), 2.0, true)
		draw_circle(point, 1.5 + (i % 4) * 0.65, core, true, -1, true)
