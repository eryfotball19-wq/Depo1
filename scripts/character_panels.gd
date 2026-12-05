extends Control

const Catalog = preload("res://scripts/stat_catalog.gd")
const RunBuild = preload("res://scripts/run_build.gd")
const Stats = preload("res://scripts/character_stats.gd")
const Icons = preload("res://scripts/menu_icons.gd")
const Fantasy = preload("res://scripts/fantasy_menu.gd")
const Celebration = preload("res://scripts/upgrade_celebration.gd")
const DESIGN_SIZE := Vector2(720, 1280)
const GROUP_NAMES := ["GÜÇ", "DAYANIKLILIK", "HAREKET & SİLAH"]
const PAGE_NAMES := {"stats": "ÖZELLİKLER", "mastery": "GELİŞTİR", "perks": "YETENEKLER"}
const PAGE_ICONS := {"stats": "hero_crest", "mastery": "forge_crest", "perks": "passive"}
const PAGE_KICKERS := {"stats": "KALICI ÖZELLİKLER", "mastery": "KAHRAMAN USTALIĞI", "perks": "BÖLÜM YETENEKLERİ"}

var host: CanvasLayer
var game: Node
var content: Control
var stage: Control
var heading: Label
var scroll: ScrollContainer
var list: VBoxContainer
var battle_button: Button
var buttons: Array[Button] = []
var mode := "stats"
var group := 0
var character_index := -1
var feedback := ""
var saved_scroll := 0
var entrance: Tween
var touch_id := -1
var touch_origin := Vector2.ZERO
var touch_scroll := 0
var dragged := false
var touched_button: Button

func setup(ui: CanvasLayer, controller: Node) -> void:
	host = ui
	game = controller
	name = "CharacterDetails"
	z_index = 8
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var matte := ColorRect.new()
	matte.color = Color("080c18")
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = Control.new()
	content.name = "DetailsBoard"
	content.size = DESIGN_SIZE
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	stage = Fantasy.stage(content, DESIGN_SIZE, 0.92)
	get_viewport().size_changed.connect(layout)
	hide()

func open(next_mode: String, index := -1) -> void:
	mode = next_mode
	character_index = index
	if next_mode != "perks" and character_index < 0:
		character_index = host.current
	group = 0
	saved_scroll = 0
	feedback = ""
	show()
	rebuild()
	_animate_board()
	host.refresh_visibility()

func close() -> void:
	hide()
	touch_id = -1
	touched_button = null
	host.refresh_visibility()

func rebuild() -> void:
	for child in content.get_children():
		if child == stage:
			continue
		content.remove_child(child)
		child.queue_free()
	buttons.clear()
	battle_button = null
	var index: int = host.current if mode == "perks" else character_index
	var entry: Dictionary = host.catalog[index]
	var progress: Dictionary = game.progression.for_id(str(entry["id"]))
	var stats: Dictionary = game.stats_for_index(index, mode == "perks")
	_build_header(entry, progress, stats)
	_build_tabs()
	var top := 514.0 if mode != "perks" else 442.0
	scroll = ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.position = Vector2(42, top)
	scroll.size = Vector2(636, 1130 - top)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	match mode:
		"stats": build_stats(stats)
		"mastery": build_mastery(progress, stats)
		"perks": build_perks()
	scroll.set_deferred("scroll_vertical", saved_scroll)
	_build_footer()
	layout()

func _build_header(entry: Dictionary, progress: Dictionary, stats: Dictionary) -> void:
	_button("‹ GERİ", Rect2(42, 36, 142, 52), close, 18)
	var eyebrow := Fantasy.label(host, content, PAGE_KICKERS[mode], 18, Fantasy.GOLD, Rect2(198, 36, 477, 52), true)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var ink: Color = stats["profile"]["color"]
	var banner := Fantasy.panel(host, content, Rect2(42, 105, 636, 249), Color(0.049, 0.055, 0.113, 0.81), Color(ink, 0.47))
	Fantasy.frame(banner, Rect2(0, 0, 636, 249))
	Fantasy.light(banner, Rect2(338, -27, 304, 268), Color(ink, 0.31))
	Icons.add(banner, "rune_sigil", Rect2(382, -4, 238, 238), Color(ink, 0.34))
	Fantasy.light(banner, Rect2(392, 207, 205, 31), Color(ink, 0.44))
	var hero := TextureRect.new()
	hero.position = Vector2(386, 5)
	hero.size = Vector2(228, 222)
	host.setup_image(hero)
	hero.texture = host.make_portrait(entry, false)
	banner.add_child(hero)
	Icons.add(banner, PAGE_ICONS[mode], Rect2(18, 21, 89, 89), Color.WHITE)
	heading = Fantasy.label(host, banner, str(entry["name"]), 37, Fantasy.IVORY, Rect2(114, 20, 366, 53), true)
	heading.add_theme_font_override("font", host.title_font)
	Fantasy.label(host, banner, str(stats["profile"]["name"]), 17, ink.lightened(0.34), Rect2(118, 75, 264, 31), true)
	var summary := "%d GELİŞİM PUANI" % progress["points"] if mode == "mastery" else str(stats["role"])
	if mode == "perks":
		summary = "KOŞU SV. %d  ·  %d SEÇİM HAKKI" % [game.run_build.level, game.run_build.pending]
	var line := Fantasy.label(host, banner, summary, 19, Fantasy.GOLD, Rect2(25, 125, 374, 37), true)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var threshold: int = game.progression.threshold(progress["level"])
	Fantasy.label(host, banner, "USTALIK SV. %d   ·   %d / %d TP" % [progress["level"], progress["xp"], threshold], 16, Fantasy.MUTED, Rect2(26, 164, 351, 29), true)
	var bar := ProgressBar.new()
	bar.position = Vector2(26, 204)
	bar.max_value = threshold
	bar.value = progress["xp"]
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", host.style(Color("0b0b19"), Color("5d505f"), 5))
	bar.add_theme_stylebox_override("fill", host.style(ink.lightened(0.27), Fantasy.GOLD, 5))
	banner.add_child(bar)
	bar.size = Vector2(319, 10)
	var hover := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hover.bind_node(hero)
	hover.tween_property(hero, "position:y", 0.0, 1.55)
	hover.tween_property(hero, "position:y", 5.0, 1.55)

func _build_tabs() -> void:
	var modes := ["stats", "mastery", "perks"] if character_index >= 0 else ["perks"]
	var width := 202.0 if modes.size() > 1 else 636.0
	for i in modes.size():
		var page: String = modes[i]
		var selected := page == mode
		var tab := _button("", Rect2(42 + i * 217, 375, width, 62), _show_mode.bind(page), 17, Fantasy.GOLD, selected)
		tab.name = "Tab_" + page
		tab.tooltip_text = PAGE_NAMES[page]
		Icons.add(tab, PAGE_ICONS[page], Rect2(12, 12, 38, 38), Color.WHITE)
		Fantasy.label(host, tab, PAGE_NAMES[page], 17, Fantasy.GOLD if selected else Fantasy.IVORY, Rect2(58, 0, width - 65.0, 62), true)
	if mode == "perks":
		return
	for i in GROUP_NAMES.size():
		var ink: Color = Fantasy.GROUPS[i]
		var tab := _button("", Rect2(42 + i * 217, 450, 202, 51), _show_group.bind(i), 16, ink, i == group)
		tab.name = "Group_%d" % i
		tab.tooltip_text = GROUP_NAMES[i]
		Icons.add(tab, Fantasy.GROUP_ICONS[i], Rect2(12, 11, 28, 28), ink)
		Fantasy.label(host, tab, GROUP_NAMES[i], 15, Fantasy.IVORY, Rect2(46, 0, 152, 51), true)

func _build_footer() -> void:
	if mode == "perks":
		_button("YENİ KOŞU", Rect2(42, 1150, 264, 63), _new_run, 21)
		var tip := Fantasy.label(host, content, "Yetenekler bu koşuya aittir.", 16, Fantasy.MUTED, Rect2(320, 1150, 354, 63))
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return
	var caption := feedback if not feedback.is_empty() else ("Canavarları yen ve ustalık puanı kazan." if mode == "mastery" else "Bu değerler kalıcı geliştirmeleri içerir.")
	var note := Fantasy.label(host, content, caption, 16, Fantasy.MUTED, Rect2(45, 1141, 365, 76))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var battle_label := "YENİDEN OYNA" if game.run_ended else ("SAVAŞA DÖN" if game.run_active else "BÖLÜM 1’E GİR")
	battle_button = _button(battle_label, Rect2(422, 1151, 256, 67), func(): host.set_open(false), 19, Fantasy.GOLD, true)

func build_stats(stats: Dictionary) -> void:
	var ink: Color = Fantasy.GROUPS[group]
	for key: String in Catalog.ORDER:
		var spec: Dictionary = Catalog.DEFINITIONS[key]
		if spec["group"] != group:
			continue
		var area := _row(105, ink, "Stat_" + key)
		Fantasy.seal(area, key, Rect2(13, 14, 75, 75), ink)
		Fantasy.label(host, area, str(spec["name"]), 21, Fantasy.IVORY, Rect2(100, 12, 325, 33), true)
		var value := Fantasy.label(host, area, Catalog.value_text(key, stats), 23, ink, Rect2(424, 11, 177, 36), true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var explanation := Fantasy.label(host, area, str(spec["description"]), 16, Fantasy.MUTED, Rect2(100, 49, 500, 45))
		explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if group == 0:
		_story_row("passive", "Pasif · " + str(stats["passive"]), str(stats["passive_text"]), ink)
	_story_row("armor_pen", "Denge noktası", str(stats["weakness"]), ink)

func _story_row(icon: String, title: String, description: String, ink: Color) -> void:
	var area := _row(113, ink)
	Fantasy.seal(area, icon, Rect2(12, 17, 77, 77), ink)
	Fantasy.label(host, area, title, 21, Fantasy.GOLD, Rect2(100, 12, 500, 33), true)
	var label := Fantasy.label(host, area, description, 16, Fantasy.MUTED, Rect2(100, 47, 500, 54))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func build_mastery(progress: Dictionary, stats: Dictionary) -> void:
	var id: String = host.catalog[character_index]["id"]
	var ink: Color = Fantasy.GROUPS[group]
	for key: String in Catalog.ORDER:
		var spec: Dictionary = Catalog.DEFINITIONS[key]
		if spec["group"] != group:
			continue
		var rank: int = progress["ranks"].get(key, 0)
		var maximum: int = spec["max"]
		var cost: int = spec["cost"]
		var complete := rank >= maximum
		var affordable := int(progress["points"]) >= cost
		var area := _row(146, ink, "Mastery_" + key)
		Fantasy.seal(area, key, Rect2(9, 30, 82, 82), ink)
		var title: String = spec["name"] + (" verimi" if spec["mode"] == "power" else "")
		Fantasy.label(host, area, title, 21, Fantasy.IVORY, Rect2(101, 11, 339, 34), true)
		_rank_pips(area, rank, maximum, ink)
		var ranks: Dictionary = progress["ranks"].duplicate()
		ranks[key] = mini(maximum, rank + 1)
		var next: Dictionary = Stats.for_id(id, ranks)
		var before := Catalog.value_text(key, stats)
		var after := Catalog.value_text(key, next)
		var comparison := before if complete or before == after else "%s  →  %s" % [before, after]
		Fantasy.label(host, area, comparison, 21, ink, Rect2(101, 69, 346, 35), true)
		var description := Fantasy.label(host, area, str(spec["description"]), 15, Fantasy.MUTED, Rect2(102, 105, 351, 37))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

		var upgrade := Fantasy.button(host, area, "TAMAMLANDI" if complete else "GELİŞTİR", Rect2(454, 31, 153, 54), 16, ink, affordable and not complete)
		upgrade.name = "Upgrade_" + key
		upgrade.disabled = complete or not affordable
		upgrade.pressed.connect(_purchase_upgrade.bind(key))
		buttons.append(upgrade)
		var price := "MAKSİMUM" if complete else ("%d PUAN" % cost if affordable else "%d PUAN GEREKİR" % cost)
		var cost_label := Fantasy.label(host, area, price, 14, Fantasy.GOLD if affordable else Fantasy.MUTED, Rect2(448, 90, 165, 27), true)
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _rank_pips(area: Control, rank: int, maximum: int, ink: Color) -> void:
	for i in maximum:
		var pip := ColorRect.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.position = Vector2(106 + i * 22, 52)
		pip.size = Vector2(10, 10)
		pip.pivot_offset = Vector2(5, 5)
		pip.rotation = PI * 0.25
		pip.color = ink if i < rank else Color(ink.darkened(0.67), 0.9)
		area.add_child(pip)
	Fantasy.label(host, area, "KADEME %d / %d" % [rank, maximum], 14, Fantasy.MUTED, Rect2(109 + maximum * 22, 42, 175, 28), true)

func _purchase_upgrade(key: String) -> void:
	if mode != "mastery" or character_index != host.current:
		return
	saved_scroll = scroll.scroll_vertical
	var before := Catalog.value_text(key, game.stats_for_index(character_index, false))
	var success: bool = game.buy_upgrade(key, character_index)
	feedback = game.last_notice
	rebuild()
	if not success:
		return
	var after := Catalog.value_text(key, game.stats_for_index(character_index, false))
	var id: String = host.catalog[character_index]["id"]
	var rank: int = game.progression.ranks_for(id)[key]
	var comparison := after if before == after else "%s  →  %s" % [before, after]
	var celebration := Celebration.new()
	content.add_child(celebration)
	celebration.present(host, key, Catalog.DEFINITIONS[key]["name"], comparison, rank, Fantasy.GROUPS[group])

func build_perks() -> void:
	var build = game.run_build
	if build.pending > 0:
		for id in build.offer:
			var perk: Dictionary = RunBuild.PERKS[id]
			var ink := Color(perk["color"])
			var card := Button.new()
			card.custom_minimum_size = Vector2(616, 159)
			Fantasy.skin_button(host, card, ink)
			list.add_child(card)
			Fantasy.frame(card, Rect2(0, 0, 616, 159), 0.6)
			Fantasy.seal(card, "passive", Rect2(15, 38, 75, 75), ink)
			Fantasy.label(host, card, perk["name"], 26, ink, Rect2(104, 11, 484, 40), true)
			var text := Fantasy.label(host, card, perk["description"], 18, Fantasy.MUTED, Rect2(105, 54, 486, 59))
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			Fantasy.label(host, card, "KADEME %d / %d  ·  SEÇ" % [int(build.owned.get(id, 0)) + 1, perk["max"]], 17, Fantasy.GOLD, Rect2(105, 119, 490, 27), true)
			card.pressed.connect(_pick_perk.bind(id))
			buttons.append(card)
		return
	if build.owned.is_empty():
		_story_row("passive", "İlk yeteneğini kazan", "Yerdeki EXP parçalarını topla. Seviye atlayınca üç yetenekten birini seç.", Color("c7afff"))
	for id in build.owned:
		var perk: Dictionary = RunBuild.PERKS[id]
		var title := "%s  ·  %d / %d" % [perk["name"], build.owned[id], perk["max"]]
		_story_row("passive", title, perk["description"], Color(perk["color"]))

func _row(height: float, ink: Color, node_name := "TraitRow") -> Control:
	var row := PanelContainer.new()
	row.name = node_name
	row.custom_minimum_size = Vector2(616, height)
	row.add_theme_stylebox_override("panel", host.style(Color(0.067, 0.075, 0.147, 0.91), Color(ink, 0.35), 10))
	list.add_child(row)
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(area)
	var frame := Fantasy.frame(area, Rect2(0, 0, 616, height), 0.43)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return area

func _button(value: String, area: Rect2, callback: Callable, font_size := 18, ink: Color = Fantasy.GOLD, highlight := false) -> Button:
	var item := Fantasy.button(host, content, value, area, font_size, ink, highlight)
	item.pressed.connect(callback)
	buttons.append(item)
	return item

func _show_mode(page: String) -> void:
	if page == mode:
		return
	mode = page
	saved_scroll = 0
	feedback = ""
	rebuild()
	_animate_board()

func _show_group(next_group: int) -> void:
	group = next_group
	saved_scroll = 0
	rebuild()

func _new_run() -> void:
	game.reset_run()
	close()
	host.set_open(false)

func _pick_perk(id: String) -> void:
	if game.pick_perk(id):
		if game.run_build.pending > 0:
			rebuild()
		else:
			close()

func _animate_board() -> void:
	if entrance != null and entrance.is_running():
		entrance.kill()
	content.modulate.a = 0.55
	entrance = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(content, "modulate:a", 1.0, 0.3)

func layout() -> void:
	var extent := get_viewport_rect().size
	var factor := minf(extent.x / DESIGN_SIZE.x, extent.y / DESIGN_SIZE.y)
	content.scale = Vector2.ONE * factor
	content.position = (extent - DESIGN_SIZE * factor) * 0.5

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(scroll):
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and touch_id < 0:
			touch_id = event.index
			touch_origin = event.position
			touch_scroll = scroll.scroll_vertical
			touched_button = _button_at(event.position)
			dragged = false
		elif not event.pressed and event.index == touch_id:
			var item := touched_button
			touch_id = -1
			touched_button = null
			if not dragged and not event.canceled and is_instance_valid(item) and item == _button_at(event.position):
				item.pressed.emit()
	elif event is InputEventScreenDrag and event.index == touch_id:
		get_viewport().set_input_as_handled()
		if event.position.distance_to(touch_origin) > 12.0:
			dragged = true
		if scroll.get_global_rect().has_point(touch_origin):
			scroll.scroll_vertical = touch_scroll - roundi((event.position.y - touch_origin.y) / content.scale.y)

func _button_at(at: Vector2) -> Button:
	for i in range(buttons.size() - 1, -1, -1):
		var item := buttons[i]
		if not item.is_visible_in_tree() or item.disabled:
			continue
		if scroll.is_ancestor_of(item) and not scroll.get_global_rect().has_point(at):
			continue
		if item.get_global_rect().has_point(at):
			return item
	return null
