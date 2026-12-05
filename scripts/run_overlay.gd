extends Control
## Pause and defeat modal. A run stays in the world until the player explicitly
## chooses the main menu.
const UITheme = preload("res://scripts/ui_theme.gd")
const PANEL_SIZE := Vector2(620, 612)
const DEFEAT_INK := Color("ff6a55")
var host: CanvasLayer
var game: Node
var mode: String = ""
var reason: String = ""
var veil: ColorRect
var panel: Panel
var eyebrow: Label
var heading: Label
var detail: Label
var stats_row: Control
var stat_values: Array[Label] = []
var stat_captions: Array[Label] = []
var stat_tiles: Array[Panel] = []
var primary: Button
var secondary: Button
var touch_id: int = -1
var touch_target: Button
var touch_origin := Vector2.ZERO
var fit_scale: float = 1.0
var opening: Tween

func setup(ui: CanvasLayer, controller: Node) -> void:
	host = ui; game = controller; name = "RunOverlay"; z_index = 24
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil = ColorRect.new(); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = Panel.new(); panel.size = PANEL_SIZE; panel.pivot_offset = PANEL_SIZE * .5; add_child(panel)
	panel.draw.connect(draw_panel)
	eyebrow = _label(15, true, 6, Vector2(30, 118), Vector2(560, 24))
	heading = _label(38, true, 2, Vector2(20, 140), Vector2(580, 60))
	heading.pivot_offset = heading.size * .5; heading.add_theme_constant_override("outline_size", 8)
	detail = _label(20, false, 0, Vector2(50, 226), Vector2(520, 130))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_row = Control.new(); stats_row.position = Vector2(60, 230); stats_row.size = Vector2(500, 96); stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(stats_row)
	for i in 2:
		var tile := Panel.new(); tile.position = Vector2(i * 256, 0); tile.size = Vector2(244, 96); tile.mouse_filter = Control.MOUSE_FILTER_IGNORE; stats_row.add_child(tile); stat_tiles.append(tile)
		var caption: Label = UITheme.label("SÜRE" if i == 0 else "YENİLEN CANAVAR", 13, Color.WHITE, true, 2)
		caption.position = Vector2(0, 14); caption.size = Vector2(244, 22); caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tile.add_child(caption); stat_captions.append(caption)
		var value: Label = UITheme.label("", 34, Color.WHITE, true, 1)
		value.position = Vector2(0, 38); value.size = Vector2(244, 46); value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tile.add_child(value); stat_values.append(value)
	primary = Button.new(); primary.position = Vector2(50, 398); primary.size = Vector2(520, 88); panel.add_child(primary); primary.pressed.connect(activate_primary)
	secondary = Button.new(); secondary.text = "ANA MENÜ"; secondary.position = Vector2(50, 504); secondary.size = Vector2(520, 70); panel.add_child(secondary); secondary.pressed.connect(activate_menu)
	for button in [primary, secondary]:
		for key in ["press_tween", "enter_tween"]: button.set_meta(key, false) # ui_theme reads them with get_meta(key, null)
	apply_theme()
	get_viewport().size_changed.connect(layout); layout(); hide()

func _label(font_size: int, bold: bool, spacing: int, at: Vector2, extent: Vector2) -> Label:
	var l: Label = UITheme.label("", font_size, Color.WHITE, bold, spacing)
	l.position = at; l.size = extent; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(l); return l

## Re-reads the active palette, so a theme picked in the menu applies here too.
func apply_theme() -> void:
	var p := UITheme.palette()
	veil.color = Color(p.bg_bottom, .80)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(p.panel, .98), p.border, 24, 2, Color(0, 0, 0, .55), 28))
	eyebrow.add_theme_color_override("font_color", p.muted)
	heading.add_theme_color_override("font_outline_color", Color(p.bg_bottom, .9))
	detail.add_theme_color_override("font_color", p.text.lerp(p.muted, .3))
	for i in 2:
		stat_tiles[i].add_theme_stylebox_override("panel", UITheme.box(Color(p.bg_bottom, .65), Color(p.border, .7), 14, 1))
		stat_captions[i].add_theme_color_override("font_color", p.muted)
		stat_values[i].add_theme_color_override("font_color", p.accent_hot)
	UITheme.style_button(primary, true, 18, 27)
	UITheme.style_button(secondary, false, 16, 21)

func open_pause(cause: String) -> void:
	if mode == "defeat" or game.run_ended: return
	mode = "pause"; reason = cause; heading.text = "OYUN DURAKLATILDI"; primary.text = "DEVAM ET"; eyebrow.text = "MOLA"
	detail.text = ("Uygulama odağını kaybetti.\n" if cause == "focus_lost" else ("Uygulama arka plana geçti.\n" if cause == "background" else "")) + "Koşun korunuyor. Hazır olduğunda kaldığın yerden devam et."
	detail.position = Vector2(50, 222); detail.size = Vector2(520, 150); stats_row.hide()
	touch_id = -1; touch_target = null; _present(.14, false); host.refresh_visibility(); primary.grab_focus()

func open_defeat(seconds: float, kills: int) -> void:
	mode = "defeat"; reason = "health_zero"; heading.text = "KAHRAMANIN YENİLDİ"; primary.text = "YENİDEN OYNA"; eyebrow.text = "CANIN TÜKENDİ"
	stat_values[0].text = "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]; stat_values[1].text = str(kills)
	detail.text = "Ustalık gelişimin kaydedildi."
	detail.position = Vector2(50, 334); detail.size = Vector2(520, 44); stats_row.show()
	touch_id = -1; touch_target = null; _present(.30, true); host.refresh_visibility(); primary.grab_focus()

## Fade the veil, pop the panel in, then let the buttons rise into place.
func _present(fade: float, dramatic: bool) -> void:
	apply_theme()
	var p := UITheme.palette()
	heading.add_theme_color_override("font_color", DEFEAT_INK if dramatic else p.accent_hot)
	show(); layout(); panel.queue_redraw()
	if is_instance_valid(opening): opening.kill()
	modulate.a = 0.0; panel.scale = Vector2.ONE * fit_scale * (.86 if dramatic else .92)
	heading.scale = Vector2.ONE * (1.35 if dramatic else 1.0)
	opening = create_tween().set_parallel(true)
	opening.tween_property(self, "modulate:a", 1.0, fade).set_trans(Tween.TRANS_SINE)
	opening.tween_property(panel, "scale", Vector2.ONE * fit_scale, .28 if dramatic else .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dramatic:
		opening.tween_property(heading, "scale", Vector2.ONE, .30).set_delay(.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UITheme.stagger_in([primary, secondary], .05, 18.0, .24)

func dismiss() -> void:
	if is_instance_valid(opening): opening.kill()
	hide(); mode = ""; reason = ""; touch_id = -1; touch_target = null
	modulate.a = 1.0; panel.scale = Vector2.ONE * fit_scale
	primary.release_focus(); secondary.release_focus()

func activate_primary() -> void:
	if not visible: return
	var retry: bool = mode == "defeat"
	dismiss()
	if retry: game.reset_run()
	host.refresh_visibility(); host.present_pending_perks()

func activate_menu() -> void:
	if not visible: return
	dismiss(); host.set_open(true)

func layout() -> void:
	var extent: Vector2 = get_viewport_rect().size
	fit_scale = minf((extent.x - 36.) / PANEL_SIZE.x, (extent.y - 60.) / PANEL_SIZE.y)
	if not (is_instance_valid(opening) and opening.is_running()): panel.scale = Vector2.ONE * fit_scale
	panel.position = (extent - PANEL_SIZE) * .5

func draw_panel() -> void:
	var p := UITheme.palette(); var defeat: bool = mode == "defeat"
	var ink: Color = DEFEAT_INK if defeat else p.accent
	# Inner trim and header wash.
	var trim := StyleBoxFlat.new(); trim.bg_color = Color.TRANSPARENT; trim.border_color = Color(p.accent, .16); trim.set_border_width_all(1); trim.set_corner_radius_all(18); trim.anti_aliasing = true
	panel.draw_style_box(trim, Rect2(10, 10, PANEL_SIZE.x - 20, PANEL_SIZE.y - 20))
	var wash := StyleBoxFlat.new(); wash.bg_color = Color(ink, .06); wash.corner_radius_top_left = 22; wash.corner_radius_top_right = 22; wash.anti_aliasing = true
	panel.draw_style_box(wash, Rect2(2, 2, PANEL_SIZE.x - 4, 206))
	# Emblem: pause bars or crossed, broken blades.
	var c := Vector2(PANEL_SIZE.x * .5, 64)
	panel.draw_circle(c, 46, Color(ink, .07), true, -1, true)
	panel.draw_circle(c, 38, Color(p.bg_bottom, .9), true, -1, true)
	panel.draw_arc(c, 38, 0, TAU, 64, Color(ink, .85), 2.0, true)
	panel.draw_arc(c, 46, -PI * .8, -PI * .2, 24, Color(ink, .4), 1.4, true)
	panel.draw_arc(c, 46, PI * .2, PI * .8, 24, Color(ink, .4), 1.4, true)
	if defeat:
		for s in [-1.0, 1.0]:
			var tip := c + Vector2(16 * s, -19); var hilt := c + Vector2(-14 * s, 16)
			var dir := (hilt - tip).normalized(); var guard := dir.orthogonal() * 8.0
			panel.draw_line(tip, hilt - dir * 6.0, ink, 4.0, true)
			panel.draw_line(hilt - dir * 6.0 + guard, hilt - dir * 6.0 - guard, ink, 3.0, true)
			panel.draw_line(hilt - dir * 6.0, hilt + dir * 4.0, ink.darkened(.25), 3.0, true)
	else:
		panel.draw_rect(Rect2(c + Vector2(-13, -15), Vector2(9, 30)), ink)
		panel.draw_rect(Rect2(c + Vector2(4, -15), Vector2(9, 30)), ink)
	# Divider under the heading.
	var y: float = 210.0
	panel.draw_line(Vector2(110, y), Vector2(PANEL_SIZE.x - 110, y), Color(p.border, .8), 1.2, true)
	var d := Vector2(PANEL_SIZE.x * .5, y)
	panel.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -6), d + Vector2(6, 0), d + Vector2(0, 6), d + Vector2(-6, 0)]), ink)
	for x in [24.0, PANEL_SIZE.x - 24.0]:
		var sx: float = 1.0 if x < 100 else -1.0
		for yy in [24.0, PANEL_SIZE.y - 24.0]:
			var sy: float = 1.0 if yy < 100 else -1.0
			panel.draw_polyline(PackedVector2Array([Vector2(x, yy + 20 * sy), Vector2(x, yy), Vector2(x + 20 * sx, yy)]), Color(p.accent, .45), 1.4, true)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id < 0:
			touch_id = event.index; touch_origin = event.position; touch_target = null
			for button in [primary, secondary]:
				if button.get_global_rect().has_point(event.position): touch_target = button; break
		elif not event.pressed and event.index == touch_id:
			var button: Button = touch_target; touch_id = -1; touch_target = null
			if is_instance_valid(button) and button.get_global_rect().has_point(event.position) and event.position.distance_to(touch_origin) < 24.: button.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag: get_viewport().set_input_as_handled()
