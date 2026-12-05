extends Control
## "SEVİYE ATLADIN" perk choice: three cards over a darkened battlefield.
## Entrance (title pop, medallion burst, cards sliding in) stays under 0.45 s
## and taps are ignored until the cards have settled.
const Card = preload("res://scripts/perk_card.gd")
const RunBuild = preload("res://scripts/run_build.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const MEDALLION := Vector2(360, 232)
var host: CanvasLayer
var game: Node
var veil: Control
var content: Control
var title: Label
var cards: Array[Button] = []
var busy: bool = false
var entrance: Tween
var clock: float = 0.0
var touch_id: int = -1
var touch_origin := Vector2.ZERO
## 0 -> 1 while the medallion rays unfold.
var reveal: float = 1.0
## 0 -> 1 ring expanding from the picked card.
var burst: float = 1.0
var burst_at := Vector2.ZERO

func setup(ui: CanvasLayer, controller: Node) -> void:
	host = ui; game = controller; z_index = 18; mouse_filter = Control.MOUSE_FILTER_STOP; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(layout); hide()

func open() -> void:
	if game.run_build.pending <= 0: return
	var fresh: bool = not visible
	show(); rebuild(fresh); host.refresh_visibility()

func dismiss() -> void:
	if is_instance_valid(entrance): entrance.kill()
	hide(); busy = false; touch_id = -1

func text(value: String, size_px: int, color: Color, at: Vector2, extent: Vector2, bold: bool = true, spacing: int = 0) -> Label:
	var label: Label = UITheme.label(value, size_px, color, bold, spacing)
	label.position = at; label.size = extent
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(label); return label

static func _seed_meta(node: Object) -> void:
	# ui_theme.gd reads these with get_meta(key, null), which logs an error when absent.
	for key in ["enter_tween", "press_tween"]:
		if not node.has_meta(key): node.set_meta(key, false)

func rebuild(fresh: bool = false) -> void:
	if is_instance_valid(entrance): entrance.kill()
	for child in get_children(): remove_child(child); child.queue_free()
	cards.clear(); busy = true; touch_id = -1; clock = 0; burst = 1.0
	var p := UITheme.palette()
	veil = Control.new(); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(veil); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.draw.connect(draw_veil)
	content = Control.new(); content.size = Vector2(720, 1280); content.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(content); content.draw.connect(draw_ornament)
	var eyebrow := text("YENİ BİR GÜÇ", 16, p.accent, Vector2(80, 34), Vector2(560, 28), true, 6)
	title = text("SEVİYE ATLADIN", 48, p.accent_hot, Vector2(36, 62), Vector2(648, 72), true, 2)
	title.add_theme_color_override("font_outline_color", Color(p.bg_bottom, .85)); title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(p.glow, .35)); title.add_theme_constant_override("shadow_offset_y", 0); title.add_theme_constant_override("shadow_outline_size", 18)
	title.pivot_offset = title.size * .5
	var portrait := TextureRect.new(); portrait.texture = host.make_portrait(host.catalog[host.current], false); host.setup_image(portrait)
	portrait.position = MEDALLION - Vector2(49, 62); portrait.size = Vector2(98, 120); content.add_child(portrait)
	var level_text := text("SEVİYE  %d" % game.run_build.level, 22, p.accent_hot, Vector2(215, 300), Vector2(290, 42), true, 3)
	var subtitle := text("Üç yetenekten birini seç, savaşa daha güçlü dön.", 19, p.text.lerp(p.muted, .35), Vector2(40, 354), Vector2(640, 34), false)
	entrance = create_tween().set_parallel(true)
	if fresh:
		veil.modulate.a = 0.0; entrance.tween_property(veil, "modulate:a", 1.0, .14)
	title.modulate.a = 0.0; title.scale = Vector2.ONE * .55
	entrance.tween_property(title, "modulate:a", 1.0, .12)
	entrance.tween_property(title, "scale", Vector2.ONE, .30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal = 0.0; entrance.tween_property(self, "reveal", 1.0, .36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in game.run_build.offer.size():
		var id: String = game.run_build.offer[i]; var card := Card.new(); card.configure(host, id, RunBuild.PERKS[id], int(game.run_build.owned.get(id, 0)) + 1)
		var at := Vector2(44, 408 + i * 226); card.position = at + Vector2(80, 0); card.modulate.a = 0; card.scale = Vector2.ONE * .94
		content.add_child(card); cards.append(card)
		card.pressed.connect(func(): choose(id, card))
		var delay: float = .08 + i * .05
		entrance.tween_property(card, "position", at, .24).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entrance.tween_property(card, "modulate:a", 1.0, .16).set_delay(delay)
		entrance.tween_property(card, "scale", Vector2.ONE, .26).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrance.chain().tween_callback(func(): busy = false)
	var footer := text("BİR SEÇİM YAP  ·  SAVAŞ DURAKLATILDI", 15, p.accent, Vector2(40, 1108), Vector2(640, 32), true, 3)
	var queued: int = game.run_build.pending - 1
	var note := text("%d ek seçim sırada" % queued if queued > 0 else "Topladığın EXP yeni yetenekler kazandırır.", 16, p.muted, Vector2(40, 1146), Vector2(640, 32), false)
	layout()
	var risers: Array = [eyebrow, portrait, level_text, subtitle, footer, note]
	for node in risers: _seed_meta(node)
	UITheme.stagger_in(risers, .035, 16.0, .24)

func choose(id: String, card: Button) -> void:
	if busy or not visible or not id in game.run_build.offer: return
	busy = true; touch_id = -1
	if is_instance_valid(entrance): entrance.kill()
	for other in cards: other.disabled = true
	var press = card.get_meta("press_tween") if card.has_meta("press_tween") else null
	if press is Tween and press.is_valid(): press.kill()
	card.mark_selected(); card.move_to_front()
	burst_at = card.position + card.size * .5; burst = 0.0
	var selected := create_tween().set_parallel(true)
	selected.tween_property(card, "scale", Vector2.ONE * 1.06, .12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	selected.tween_property(self, "burst", 1.0, .34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for other in cards:
		if other == card: continue
		selected.tween_property(other, "modulate:a", .25, .16)
		selected.tween_property(other, "scale", Vector2.ONE * .95, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	selected.chain().tween_property(card, "scale", Vector2.ONE, .10).set_trans(Tween.TRANS_QUAD)
	selected.chain().tween_interval(.06)
	selected.chain().tween_callback(func():
		if not game.pick_perk(id): busy = false; return
		if game.run_build.pending > 0: rebuild()
		else: dismiss(); host.refresh_visibility(); game.finish_queued_victory())

func _process(delta: float) -> void:
	if not visible or not is_instance_valid(content): return
	clock += delta; content.queue_redraw()

func draw_veil() -> void:
	var p := UITheme.palette(); var s: Vector2 = veil.size
	veil.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * .5), Vector2(0, s.y * .5)]),
		PackedColorArray([Color(p.bg_top, .93), Color(p.bg_top, .93), Color(p.bg_top.lerp(p.bg_bottom, .5), .90), Color(p.bg_top.lerp(p.bg_bottom, .5), .90)]))
	veil.draw_polygon(PackedVector2Array([Vector2(0, s.y * .5), Vector2(s.x, s.y * .5), s, Vector2(0, s.y)]),
		PackedColorArray([Color(p.bg_top.lerp(p.bg_bottom, .5), .90), Color(p.bg_top.lerp(p.bg_bottom, .5), .90), Color(p.bg_bottom, .97), Color(p.bg_bottom, .97)]))

func draw_ornament() -> void:
	var p := UITheme.palette(); var center := MEDALLION
	# Warm halo behind the title and medallion.
	for i in 6:
		content.draw_circle(center + Vector2(0, -30), 250.0 - i * 38.0, Color(p.glow, .025 + i * .006), true, -1, true)
	# Slowly turning rays unfold with the entrance.
	var r: float = ease(reveal, .4)
	for i in (20 if r > .02 else 0):
		var angle: float = float(i) * TAU / 20 + clock * .12
		var d := Vector2.RIGHT.rotated(angle); var side := d.orthogonal() * 7.0
		var reach: float = (118.0 + sin(float(i) * 2.7) * 22.0) * r
		content.draw_colored_polygon(PackedVector2Array([center + d * 76 + side, center + d * 76 - side, center + d * (76 + reach)]), Color(p.glow, .10 * r))
	content.draw_circle(center, 72, Color(p.bg_bottom, .75), true, -1, true)
	content.draw_circle(center, 72, Color(p.accent, .06), true, -1, true)
	content.draw_arc(center, 72, 0, TAU, 72, Color(p.accent, .9), 2.0, true)
	content.draw_arc(center, 80, -PI + clock * .6, -PI + clock * .6 + PI * .55, 32, Color(p.accent_hot, .45 * r), 1.6, true)
	content.draw_arc(center, 80, clock * .6, clock * .6 + PI * .55, 32, Color(p.accent_hot, .45 * r), 1.6, true)
	# Level badge.
	var badge := PackedVector2Array([Vector2(222, 299), Vector2(498, 299), Vector2(514, 321), Vector2(498, 343), Vector2(222, 343), Vector2(206, 321)])
	content.draw_colored_polygon(badge, p.primary.darkened(.25)); badge.append(badge[0]); content.draw_polyline(badge, p.primary_border, 1.8, true)
	content.draw_line(Vector2(120, 321), Vector2(198, 321), Color(p.accent, .45), 1.2, true)
	content.draw_line(Vector2(522, 321), Vector2(600, 321), Color(p.accent, .45), 1.2, true)
	# Footer divider.
	content.draw_line(Vector2(150, 1100), Vector2(570, 1100), Color(p.border, .55), 1, true)
	var diamond := Vector2(360, 1100)
	content.draw_colored_polygon(PackedVector2Array([diamond + Vector2(0, -5), diamond + Vector2(5, 0), diamond + Vector2(0, 5), diamond + Vector2(-5, 0)]), p.accent)
	# Drifting embers.
	for i in 18:
		var at := Vector2(40 + fposmod(float(i) * 137., 640.), fposmod(float(i) * 197. - clock * (14. + i % 4 * 6.), 1280.))
		content.draw_circle(at, 1.2 + (i % 3) * .5, Color(p.spark, .14 + .12 * sin(clock * 2. + float(i))), true, -1, true)
	# Pick burst.
	if burst < 1.0:
		var b: float = burst
		content.draw_arc(burst_at, lerpf(140, 460, b), 0, TAU, 96, Color(p.accent_hot, .55 * (1. - b)), lerpf(6, 1, b), true)
		content.draw_circle(burst_at, lerpf(120, 360, b), Color(p.glow, .10 * (1. - b)), true, -1, true)

func layout() -> void:
	if not is_instance_valid(content): return
	var extent: Vector2 = get_viewport_rect().size; var factor: float = minf(extent.x / 720., extent.y / 1280.)
	content.scale = Vector2.ONE * factor; content.position = (extent - Vector2(720, 1280) * factor) * .5

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id < 0: touch_id = event.index; touch_origin = event.position
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			if event.position.distance_to(touch_origin) < 18:
				for card in cards:
					if card.get_global_rect().has_point(event.position): card.pressed.emit(); break
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag: get_viewport().set_input_as_handled()
