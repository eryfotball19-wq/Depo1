extends Control

signal action_requested(action: String)

const Ambience = preload("res://scripts/menu_ambience.gd")
const Avatar = preload("res://scripts/menu_avatar.gd")
const ProfileVIP = preload("res://scripts/profile_vip.gd")
const Art = preload("res://scripts/project_art.gd")
const ART_SIZE := Vector2(864, 1536)
const HOTSPOTS := [
	["play", "Savaşa Başla", Rect2(123, 864, 620, 232)],
	["profile", "Profil ve VIP", Rect2(10, 5, 336, 164)],
	["gold", "Altın", Rect2(357, 19, 202, 53)],
	["crystal", "Kristal", Rect2(575, 19, 199, 53)],
	["settings", "Ayarlar", Rect2(793, 16, 60, 57)],
	["events", "Etkinlikler", Rect2(18, 230, 124, 140)],
	["quests", "Görevler", Rect2(18, 394, 124, 145)],
	["achievements", "Başarılar", Rect2(18, 559, 124, 146)],
	["daily", "Günlük", Rect2(727, 230, 124, 140)],
	["chance", "Şans Kutusu", Rect2(729, 410, 124, 158)],
	["season", "Sezon", Rect2(727, 588, 128, 130)],
	["chapters", "Bölümler", Rect2(30, 1124, 262, 166)],
	["boss", "Boss", Rect2(303, 1124, 258, 166)],
	["endless", "Sonsuz", Rect2(573, 1124, 263, 166)],
	["character", "Karakter", Rect2(9, 1343, 172, 154)],
	["mastery", "Geliştirme", Rect2(182, 1343, 167, 154)],
	["perks", "Yetenek", Rect2(351, 1335, 167, 170)],
	["inventory", "Envanter", Rect2(519, 1343, 164, 154)],
	["shop", "Mağaza", Rect2(684, 1343, 171, 154)],
]

var host: CanvasLayer
var balances:Array[Label]=[]
var board: Control
var buttons: Dictionary = {}
var panel: ColorRect
var panel_title: Label
var panel_body: Label
var primary_button: Button
var secondary_button: Button
var back_button: Button
var primary_action: Callable
var secondary_action: Callable
var return_focus: Button
var profile_line: Label
var profile_progress: ProgressBar
var profile_avatar: Avatar
var vip_badge: Label
var profile_panel: ProfileVIP
var ambience: Ambience
var touch_id := -1
var touch_target: Button

func setup(ui: CanvasLayer) -> void:
	host = ui
	name = "HomeMenu"
	z_index = 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("080c17")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	board = Control.new()
	board.size = ART_SIZE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	var art := TextureRect.new()
	art.texture = Art.texture("res://assets/art/ana_menu_007.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.size = ART_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(art)
	ambience = Ambience.new()
	board.add_child(ambience)
	_build_profile_display()

	for item in HOTSPOTS:
		var action: String = item[0]
		var area: Rect2 = item[2]
		var button := Button.new()
		button.name = action
		button.tooltip_text = item[1]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = area.position
		button.size = area.size
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", host.style(Color(1, 0.79, 0.36, 0.09), Color(1, 0.83, 0.53, 0.5), 14, 2))
		button.add_theme_stylebox_override("pressed", host.style(Color(0.03, 0.02, 0.04, 0.23), Color("f5c879"), 14, 2))
		button.add_theme_stylebox_override("focus", host.style(Color.TRANSPARENT, Color(1, 0.87, 0.61, 0.35), 14, 2))
		board.add_child(button)
		buttons[action] = button
		button.pressed.connect(_on_button.bind(action, button))

	_build_panel()
	profile_panel = ProfileVIP.new()
	board.add_child(profile_panel)
	profile_panel.setup(host)
	profile_panel.back_button.pressed.connect(close_panel)
	get_viewport().size_changed.connect(_layout)
	visibility_changed.connect(_cancel_touch)
	_layout()

func _build_profile_display() -> void:
	# Replace the preview's sample numbers with the live game values.
	profile_avatar = Avatar.new()
	profile_avatar.setup(Rect2(23, 20, 100, 100))
	board.add_child(profile_avatar)
	_add_patch(Rect2(141, 22, 190, 65), Color("0d1018"))
	_add_label("ERYFOTBALL", 24, Color("ffe5a1"), Rect2(143, 23, 184, 31))
	profile_line = _add_label("", 17, Color("f6e2ac"), Rect2(143, 55, 184, 31))
	profile_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	profile_progress = ProgressBar.new()
	profile_progress.position = Vector2(139, 90)
	profile_progress.size = Vector2(153, 18)
	profile_progress.show_percentage = false
	profile_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_progress.add_theme_stylebox_override("background", host.style(Color("08090f"), Color("5b482c"), 7))
	profile_progress.add_theme_stylebox_override("fill", host.style(Color("f5ba3b"), Color("e6a933"), 7))
	board.add_child(profile_progress)

	_add_patch(Rect2(165, 119, 91, 32), Color("36153d"))
	vip_badge = _add_label("", 23, Color("ffe1a0"), Rect2(166, 119, 89, 32))
	vip_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for area in [Rect2(412, 28, 99, 35), Rect2(644, 28, 80, 35)]:
		_add_patch(area, Color("0c101a"))
		var balance := _add_label("—", 24, Color("d8d7e0"), area)
		balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		balances.append(balance)

func update_profile(entry: Dictionary, progress: Dictionary, threshold: int, rank: int, ink: Color) -> void:
	profile_avatar.show_character(entry, ink)
	profile_line.text = "Sv. %d · %s" % [int(progress["level"]), entry["name"]]
	profile_progress.max_value = threshold
	profile_progress.value = progress["xp"]
	vip_badge.text = "VIP %d" % rank

func _add_patch(area: Rect2, color: Color) -> void:
	var patch := ColorRect.new()
	patch.position = area.position
	patch.size = area.size
	patch.color = color
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(patch)

func _add_label(value: String, font_size: int, ink: Color, area: Rect2) -> Label:
	var item: Label = host.make_label(value, font_size, ink, true)
	item.position = area.position
	item.size = area.size
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board.add_child(item)
	return item

func _build_panel() -> void:
	panel = ColorRect.new()
	panel.color = Color(0.017, 0.02, 0.041, 0.88)
	panel.size = ART_SIZE
	board.add_child(panel)
	var box := Panel.new()
	box.position = Vector2(66, 476)
	box.size = Vector2(732, 584)
	var plate: StyleBoxFlat = host.style(Color("141826"), Color("b68141"), 20, 3)
	plate.shadow_color = Color(0, 0, 0, 0.65)
	plate.shadow_size = 14
	box.add_theme_stylebox_override("panel", plate)
	panel.add_child(box)
	var kicker: Label = host.make_label("YOSUNLU HARABELER", 17, Color("c6a978"), true)
	kicker.position = Vector2(38, 27)
	box.add_child(kicker)
	panel_title = host.make_label("", 38, Color("ffe4a7"), true)
	panel_title.position = Vector2(37, 62)
	panel_title.size = Vector2(658, 55)
	box.add_child(panel_title)
	var rule := ColorRect.new()
	rule.color = Color("755433")
	rule.position = Vector2(38, 131)
	rule.size = Vector2(656, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	panel_body = host.make_label("", 25, Color("e0e3ee"))
	panel_body.position = Vector2(38, 153)
	panel_body.size = Vector2(656, 204)
	panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(panel_body)
	primary_button = _panel_button(box, "", Rect2(38, 365, 656, 64), true)
	secondary_button = _panel_button(box, "", Rect2(38, 441, 656, 56))
	back_button = _panel_button(box, "GERİ", Rect2(38, 509, 656, 51))
	primary_button.pressed.connect(func(): primary_action.call())
	secondary_button.pressed.connect(func(): secondary_action.call())
	back_button.pressed.connect(close_panel)
	panel.hide()

func _panel_button(parent: Control, label: String, area: Rect2, primary := false) -> Button:
	var button := Button.new()
	button.text = label
	button.position = area.position
	button.size = area.size
	button.add_theme_font_override("font", host.ui_bold)
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_stylebox_override("normal", host.style(Color("74322d") if primary else Color("242b3b"), Color("b68141"), 11, 2))
	button.add_theme_stylebox_override("hover", host.style(Color("8e4232") if primary else Color("333e53"), Color("e6bc7d"), 11, 2))
	button.add_theme_stylebox_override("pressed", host.style(Color("552826") if primary else Color("171e2e"), Color("ffe0a7"), 11, 2))
	button.add_theme_stylebox_override("focus", host.style(Color.TRANSPARENT, Color("ffe4ad"), 11, 2))
	parent.add_child(button)
	host.add_press_feedback(button)
	return button

func open_panel(title: String, body: String, action_label := "", action := Callable(), second_label := "", second := Callable()) -> void:
	_cancel_touch()
	profile_panel.hide()
	panel_title.text = title
	panel_body.text = body
	primary_action = action
	secondary_action = second
	primary_button.text = action_label
	primary_button.visible = action.is_valid()
	secondary_button.text = second_label
	secondary_button.visible = second.is_valid()
	back_button.position.y = 509 if secondary_button.visible else (444 if primary_button.visible else 365)
	panel.show()
	host.fade_in(panel, 0.16)
	_set_hotspots_disabled(true)
	(primary_button if primary_button.visible else back_button).grab_focus()

func open_profile(entry: Dictionary, mastery: Dictionary, vip: Dictionary, ink: Color) -> void:
	_cancel_touch()
	panel.hide()
	_set_hotspots_disabled(true)
	profile_panel.show_profile(entry, mastery, vip, ink)

func close_panel() -> void:
	if not has_open_panel():
		return
	_cancel_touch()
	panel.hide()
	profile_panel.hide()
	primary_action = Callable()
	secondary_action = Callable()
	_set_hotspots_disabled(false)
	if is_visible_in_tree() and is_instance_valid(return_focus):
		return_focus.grab_focus()

func has_open_panel() -> bool:
	return panel.visible or profile_panel.visible

func _set_hotspots_disabled(value: bool) -> void:
	for button: Button in buttons.values():
		button.disabled = value

func focus_primary() -> void:
	if is_visible_in_tree():
		buttons["play"].grab_focus()

func _on_button(action: String, button: Button) -> void:
	return_focus = button
	action_requested.emit(action)

func _layout() -> void:
	var extent := get_viewport_rect().size
	var factor := minf(extent.x / ART_SIZE.x, extent.y / ART_SIZE.y)
	board.scale = Vector2.ONE * factor
	board.position = (extent - ART_SIZE * factor) * 0.5

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and touch_id == -1:
			touch_id = event.index
			touch_target = _button_at(event.position)
		elif not event.pressed and event.index == touch_id:
			var button := touch_target
			_cancel_touch()
			if not event.canceled and is_instance_valid(button) and button == _button_at(event.position):
				button.pressed.emit()
	elif event is InputEventScreenDrag and event.index == touch_id:
		get_viewport().set_input_as_handled()
		if is_instance_valid(touch_target) and not touch_target.get_global_rect().has_point(event.position):
			touch_target = null

func _button_at(at: Vector2) -> Button:
	if profile_panel.visible:
		return profile_panel.button_at(at)
	var candidates := [primary_button, secondary_button, back_button] if panel.visible else buttons.values()
	for button: Button in candidates:
		if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(at):
			return button
	return null

func _cancel_touch() -> void:
	touch_id = -1
	touch_target = null

func update_currency(gold:int,gems:int)->void:
	if balances.size()==2:
		balances[0].text=str(gold);balances[1].text=str(gems)
