extends "res://scripts/interface_0053.gd"

const HomeMenu = preload("res://scripts/main_menu_themed.gd")
const HeroRoster = preload("res://scripts/hero_roster.gd")
const FEATURE_PANELS := {
	"events": ["Etkinlikler", "Etkinlik takvimi tasarım aşamasında."],
	"daily": ["Günlük", "Günlük ödüller tasarım aşamasında."],
	"chance": ["Şans Kutusu", "Şans Kutusu tasarım aşamasında."],
	"season": ["Sezon", "Sezon sistemi tasarım aşamasında."],
	"endless": ["Sonsuz", "Sonsuz Mod tasarım aşamasında. Yosunlu Harabeler’i Bölümler’den oynayabilirsin."],
}

var content_panel:Control
var run_overlay: Control
var pause_button: Button

var home: HomeMenu
var roster: HeroRoster
var roster_open := false
var roster_destination := "stats"

func build_main_menu() -> void:
	roster = HeroRoster.new()
	root.add_child(roster)
	roster.setup(self)
	menu = roster
	menu_content = roster.content
	cards = roster.cards
	roster.back_button.pressed.connect(_show_home)
	roster.hero_requested.connect(_select_roster_character)

func bind_game(game: Node) -> void:
	super.bind_game(game)
	home = HomeMenu.new()
	root.add_child(home)
	home.setup(self)
	home.action_requested.connect(_on_home_action)
	content_panel=preload("res://scripts/expansion/content_panel.gd").new()
	root.add_child(content_panel);content_panel.setup(self,game)
	_update_home_profile()
	run_overlay = preload("res://scripts/run_overlay.gd").new()
	root.add_child(run_overlay)
	run_overlay.setup(self, game)
	pause_button = Button.new()
	pause_button.text = "Ⅱ"
	pause_button.tooltip_text = "Oyunu duraklat"
	pause_button.size = Vector2(48, 44)
	apply_button(pause_button)
	pause_button.add_theme_font_size_override("font_size", 23)
	root.add_child(pause_button)
	pause_button.pressed.connect(pause_run.bind("button"))
	layout()

func is_blocking() -> bool:
	return (is_instance_valid(content_panel) and content_panel.visible) or super.is_blocking() or (is_instance_valid(run_overlay) and run_overlay.visible)

func pause_run(reason: String = "back") -> void:
	if not is_instance_valid(controller) or not controller.run_active or controller.run_ended or is_open:
		return
	# Preserve existing perk/character/result overlays instead of dismissing them.
	if super.is_blocking():
		return
	run_overlay.open_pause(reason)

func show_defeat(seconds: float, kills: int) -> void:
	if is_instance_valid(level_up): level_up.dismiss()
	if is_instance_valid(panels): panels.hide()
	is_open = false
	run_overlay.open_defeat(seconds, kills)

func set_open(value: bool) -> void:
	if is_instance_valid(content_panel):content_panel.hide()
	if is_instance_valid(run_overlay): run_overlay.dismiss()
	roster_open = false
	if is_instance_valid(home):
		home.close_panel()
	super.set_open(value)
	if value and is_instance_valid(home):
		home.focus_primary()

func refresh_visibility() -> void:
	if is_instance_valid(pause_button): pause_button.visible = not is_blocking() and controller.run_active
	var roster_was_visible := menu.visible
	super.refresh_visibility()
	if is_instance_valid(home):
		home.visible = menu.visible and not roster_open
		menu.visible = menu.visible and roster_open
		if home.visible:
			_update_home_profile()
		elif menu.visible and not roster_was_visible:
			cards[current].grab_focus()

func set_current(index: int) -> void:
	current = index
	var entry: Dictionary = catalog[index]
	var stats: Dictionary = controller.stats_for_index(index) if is_instance_valid(controller) else Stats.for_id(str(entry["id"]))
	update_hud_character(entry, stats)
	if is_instance_valid(controller) and controller.hero.current_index == index:
		update_health(controller.hero.current_health, controller.hero.max_health)
	roster.set_selected(index)
	if is_instance_valid(home):
		_update_home_profile()

func back() -> void:
	if is_instance_valid(content_panel) and content_panel.visible:
		content_panel.dismiss();return
	if is_instance_valid(level_up) and level_up.visible:
		return
	if is_instance_valid(run_overlay) and run_overlay.visible:
		if run_overlay.mode == "pause": run_overlay.activate_primary()
		return
	if is_instance_valid(controller) and controller.run_active and not is_blocking():
		pause_run()
		return
	if is_instance_valid(controller.quality) and controller.quality.overlay.visible:
		controller.quality.close_panel()
		return
	if is_instance_valid(home) and home.is_visible_in_tree():
		if home.has_open_panel():
			home.close_panel()
		elif controller.run_active and not controller.run_ended:
			set_open(false)
		return
	if roster_open and menu.is_visible_in_tree():
		_show_home()
		return
	super.back()

func layout() -> void:
	super.layout()
	if is_instance_valid(pause_button):
		pause_button.position = Vector2(get_viewport().get_visible_rect().size.x - 62, 110)

func _input(event: InputEvent) -> void:
	if is_instance_valid(pause_button) and pause_button.visible and event is InputEventScreenTouch and event.pressed and pause_button.get_global_rect().has_point(event.position):
		pause_run("button")
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(run_overlay) and run_overlay.visible:
		return
	if (is_instance_valid(home) and home.is_visible_in_tree()) or menu.is_visible_in_tree():
		return
	super._input(event)

func _select_roster_character(index: int) -> void:
	if not roster_open or not roster.is_visible_in_tree():
		return
	if index != current:
		character_picked.emit(index)
	if index != current:
		roster.notice.text = controller.last_notice
	else:
		roster.notice.text = ""
		panels.open(roster_destination, index)

func _open_roster(destination: String) -> void:
	home.close_panel()
	roster_destination = destination
	roster_open = true
	refresh_visibility()
	roster.enter()

func _show_home() -> void:
	roster_open = false
	refresh_visibility()
	home.focus_primary()

func _update_home_profile() -> void:
	var entry: Dictionary = catalog[current]
	var progress: Dictionary = controller.progression.for_id(str(entry["id"]))
	var vip: Dictionary = controller.progression.vip_status()
	var stats: Dictionary = controller.stats_for_index(current, false)
	home.update_profile(entry, progress, controller.progression.threshold(int(progress["level"])), vip["rank"], stats["profile"]["color"])
	var gem_total:int=0
	for count in controller.expansion.data.gems.values():gem_total+=int(count)
	home.update_currency(int(controller.expansion.data.gold),gem_total)

func _on_home_action(action: String) -> void:
	if action in ["play","chapters","boss","inventory","crystal"]:
		if action=="play":
			# A run in progress resumes; otherwise the chapter select screen is the
			# path into battle (it can start the next chapter in one tap).
			if controller.run_active and not controller.run_ended and not controller.combat.director.completed:set_open(false)
			else:content_panel.open("towers")
		else:content_panel.open("gear" if action=="inventory" else ("gems" if action=="crystal" else "towers"))
		return
	match action:
		"play":
			set_open(false)
		"character":
			_open_roster("stats")
		"mastery":
			_open_roster("mastery")
		"perks":
			panels.open("perks")
		"chapters":
			home.open_panel("Bölümler", "Bölüm 1 · Yosunlu Harabeler\n\nÜç düşman dalgasını geç ve Diken Muhafızı’yla karşılaş.", "BÖLÜME GİR", set_open.bind(false))
		"boss":
			home.open_panel("Diken Muhafızı", "Bölüm 1’in sonunda Diken Muhafızı ortaya çıkar. Kırmızı uyarı alanından zamanında çıkarak ağır saldırısından kaç.", "BÖLÜME GİR", set_open.bind(false))
		"quests":
			home.open_panel("Görevler", "Bölüm hedefi\n\nYosunlu Harabeler’de üç dalgayı geç ve Diken Muhafızı’nı yen.", "BÖLÜME GİR", set_open.bind(false))
		"profile", "achievements":
			_open_profile(action)
		"inventory":
			var stats: Dictionary = controller.stats_for_index(current)
			home.open_panel("Envanter", "Seçili karakter · %s\nBaşlangıç silahı · %s\n\nKarakter ekranından diğer kahramanların silahlarını görebilirsin." % [catalog[current]["name"], stats["profile"]["name"]])
		"settings":
			_open_settings()
		"shop", "gold", "crystal":
			home.open_panel("Mağaza", "Mağaza, altın ve kristal sistemi tasarım aşamasında.")
		_:
			if FEATURE_PANELS.has(action):
				var info: Array = FEATURE_PANELS[action]
				home.open_panel(info[0], info[1])

func _open_profile(action: String) -> void:
	var entry: Dictionary = catalog[current]
	var progress: Dictionary = controller.progression.for_id(str(entry["id"]))
	var body := "%s · Ustalık Sv. %d\n%d / %d TP · %d kullanılabilir puan" % [
		entry["name"], progress["level"], progress["xp"],
		controller.progression.threshold(int(progress["level"])), progress["points"],
	]
	if action == "profile":
		var stats: Dictionary = controller.stats_for_index(current, false)
		home.open_profile(entry, progress, controller.progression.vip_status(), stats["profile"]["color"])
	else:
		home.open_panel("Başarılar", "Karakter gelişimin\n\n" + body, "USTALIĞI AÇ", _open_mastery)

func _open_mastery() -> void:
	_open_roster("mastery")

func _open_settings() -> void:
	controller.quality.open_panel()

func _toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_open_settings()

func show_victory(seconds:float,kills:int)->void:
	super.show_victory(seconds,kills)
	if controller.active_chapter<=0:return
	var box:Control=victory.get_node("VictoryContent")
	var labels:Array=[]
	for node in box.get_children():
		if node is Label:labels.append(node)
	if labels.size()>=2:
		labels[0].text="BÖLÜM %03d TAMAMLANDI"%controller.active_chapter
		var reward:Dictionary=controller.chapter_reward
		labels[1].text="%s\n%02d:%02d · %d yenildi\n+%d altın%s"%[controller.content.tower((controller.active_chapter-1)/10+1).name,int(seconds)/60,int(seconds)%60,kills,int(reward.get("gold",0)),"\nEkipman ve kristal kazanıldı." if reward.get("equipment","")!="" else ""]
	var next:=Button.new();next.text="SONRAKİ BÖLÜM" if controller.active_chapter<200 else "TÜM KULELER TAMAMLANDI";next.position=Vector2(120,960);next.size=Vector2(480,76);apply_button(next);box.add_child(next);victory_buttons.append(next);next.disabled=controller.active_chapter>=200
	next.pressed.connect(func():victory.hide();controller.next_chapter())
