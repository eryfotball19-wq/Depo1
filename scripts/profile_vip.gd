extends Control

const Fantasy = preload("res://scripts/fantasy_menu.gd")
const Icons = preload("res://scripts/menu_icons.gd")
const Avatar = preload("res://scripts/menu_avatar.gd")
const DESIGN_SIZE := Vector2(864, 1536)
const TILE_SIZE := Vector2(179, 132)
const RANK_INKS := [
	Color("edb888"), Color("ffd0a0"), Color("ffc393"),
	Color("bad3f6"), Color("c5e6ff"), Color("b7f4ff"),
	Color("a4bdff"), Color("c3a5ff"), Color("e0a4ff"),
	Color("ffcc8f"), Color("ffe1a2"), Color("fff3c2"),
]

var host: CanvasLayer
var back_button: Button
var avatar: Avatar
var hero_label: Label
var mastery_label: Label
var active_label: Label
var rank_label: Label
var rank_state: Label
var preview_crest: TextureRect
var preview_halo: TextureRect
var preview_sigil: TextureRect
var next_label: Label
var progress: ProgressBar
var tiles: Array[Button] = []
var requirements: Array[Label] = []
var status_icons: Array[TextureRect] = []
var lock_icons: Array[TextureRect] = []
var rank_limits: Array = []
var active_rank := 1
var preview_rank := 1
var total_xp := 0
var clock := 0.0
var reveal: Tween
var progress_tween: Tween

func setup(ui: CanvasLayer) -> void:
	host = ui
	name = "VipHall"
	size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Fantasy.stage(self, DESIGN_SIZE, 1.14)
	Fantasy.light(self, Rect2(27, 4, 216, 185), Color(0.75, 0.57, 1.0, 0.31))
	Icons.add(self, "vip_crest", Rect2(44, 32, 126, 108), Color("ffdfa4"))
	var title := Fantasy.label(host, self, "VIP SALONU", 53, Fantasy.GOLD, Rect2(182, 37, 486, 67), true)
	title.add_theme_font_override("font", host.title_font)
	Fantasy.label(host, self, "OYUNCU PROFİLİ VE RÜTBELER", 17, Fantasy.MUTED, Rect2(185, 102, 469, 28), true)
	back_button = Fantasy.button(host, self, "‹ GERİ", Rect2(675, 53, 141, 59), 21)
	_build_profile()
	_build_preview()
	_build_ranks()
	_build_progress()
	visibility_changed.connect(_sync_motion)
	hide()

func _build_profile() -> void:
	var profile := Fantasy.panel(host, self, Rect2(48, 159, 768, 163), Color(0.055, 0.062, 0.12, 0.91), Color("9e734d"))
	Fantasy.frame(profile, Rect2(0, 0, 768, 163))
	avatar = Avatar.new()
	avatar.setup(Rect2(24, 23, 117, 117))
	profile.add_child(avatar)
	Fantasy.label(host, profile, "ERYFOTBALL", 32, Fantasy.IVORY, Rect2(164, 20, 390, 47), true)
	hero_label = Fantasy.label(host, profile, "", 23, Fantasy.MUTED, Rect2(165, 70, 421, 34), true)
	mastery_label = Fantasy.label(host, profile, "", 17, Fantasy.MUTED, Rect2(166, 109, 441, 30))
	var current := Fantasy.panel(host, profile, Rect2(613, 43, 128, 78), Color("382842"), Color("e5ba78"))
	var cap := Fantasy.label(host, current, "AKTİF", 16, Fantasy.GOLD, Rect2(0, 6, 128, 23), true)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	active_label = Fantasy.label(host, current, "", 29, Fantasy.IVORY, Rect2(0, 28, 128, 44), true)
	active_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_preview() -> void:
	var display := Fantasy.panel(host, self, Rect2(48, 345, 768, 380), Color(0.038, 0.045, 0.097, 0.51), Color(0.63, 0.49, 0.46, 0.44))
	Fantasy.frame(display, Rect2(0, 0, 768, 380), 0.73)
	preview_halo = Fantasy.light(display, Rect2(159, -46, 450, 389), Color("8a6eed", 0.56))
	preview_sigil = Icons.add(display, "rune_sigil", Rect2(214, -3, 340, 340), Color("d5a9ff", 0.46))
	preview_sigil.pivot_offset = preview_sigil.size * 0.5
	preview_crest = Icons.add(display, "vip_crest", Rect2(244, 34, 280, 236), Color.WHITE)
	preview_crest.pivot_offset = preview_crest.size * 0.5
	var kicker := Fantasy.label(host, display, "RÜTBE ARMASI", 16, Fantasy.GOLD, Rect2(31, 21, 205, 30), true)
	kicker.add_theme_constant_override("shadow_offset_y", 3)
	rank_label = Fantasy.label(host, display, "", 49, Fantasy.GOLD, Rect2(20, 251, 728, 68), true)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.add_theme_font_override("font", host.title_font)
	rank_state = Fantasy.label(host, display, "", 20, Fantasy.MUTED, Rect2(18, 320, 732, 43), true)
	rank_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_ranks() -> void:
	Fantasy.label(host, self, "VIP YOLU", 28, Fantasy.GOLD, Rect2(49, 750, 312, 42), true)
	var tip := Fantasy.label(host, self, "ARMAYI GÖRMEK İÇİN RÜTBEYE DOKUN", 15, Fantasy.MUTED, Rect2(373, 753, 440, 39), true)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in RANK_INKS.size():
		var ink: Color = RANK_INKS[i]
		var at := Vector2(48 + (i % 4) * 196, 802 + (i / 4) * 146)
		var tile := Fantasy.button(host, self, "", Rect2(at, TILE_SIZE), 18, ink)
		tile.name = "VIP%d" % (i + 1)
		tiles.append(tile)
		Fantasy.frame(tile, Rect2(Vector2.ZERO, TILE_SIZE), 0.53)
		Fantasy.light(tile, Rect2(25, 1, 128, 83), Color(ink, 0.27))
		Icons.add(tile, "vip_crest", Rect2(47, 5, 85, 72), ink)
		var rank := Fantasy.label(host, tile, "VIP %d" % (i + 1), 22, ink, Rect2(5, 72, 169, 32), true)
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var requirement := Fantasy.label(host, tile, "", 15, Fantasy.MUTED, Rect2(5, 103, 169, 21))
		requirement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		requirements.append(requirement)
		status_icons.append(Icons.add(tile, "check", Rect2(146, 14, 18, 18), Fantasy.GOLD))
		lock_icons.append(Icons.add(tile, "lock", Rect2(145, 14, 19, 19), Color("b6b5d0")))
		tile.pressed.connect(_preview_rank.bind(i + 1))

func _build_progress() -> void:
	var footer := Fantasy.panel(host, self, Rect2(48, 1253, 768, 169), Color(0.048, 0.05, 0.114, 0.9), Color("a87b51"))
	Fantasy.frame(footer, Rect2(0, 0, 768, 169))
	Icons.add(footer, "forge_crest", Rect2(22, 21, 59, 59), Color.WHITE)
	Fantasy.label(host, footer, "RÜTBE İLERLEMESİ", 19, Fantasy.GOLD, Rect2(96, 19, 614, 31), true)
	next_label = Fantasy.label(host, footer, "", 18, Fantasy.IVORY, Rect2(96, 54, 638, 34), true)
	progress = ProgressBar.new()
	progress.position = Vector2(26, 100)
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_theme_stylebox_override("background", host.style(Color("0b0d1b"), Color("5f4e63"), 8))
	progress.add_theme_stylebox_override("fill", host.style(Color("dcaa68"), Color("fff0b6"), 8, 2))
	footer.add_child(progress)
	progress.size = Vector2(716, 16)
	Fantasy.label(host, footer, "Savaşta kazandığın toplam ustalık TP’si rütbeni yükseltir.", 16, Fantasy.MUTED, Rect2(27, 125, 711, 29))

func show_profile(entry: Dictionary, mastery: Dictionary, vip: Dictionary, accent: Color) -> void:
	avatar.show_character(entry, accent)
	hero_label.text = "%s  ·  Ustalık Sv. %d" % [entry["name"], mastery["level"]]
	mastery_label.text = "%d / %d TP  ·  %d gelişim puanı" % [
		mastery["xp"], host.controller.progression.threshold(mastery["level"]), mastery["points"],
	]
	active_rank = vip["rank"]
	total_xp = vip["xp"]
	rank_limits = vip["requirements"]
	active_label.text = "VIP %d" % active_rank
	for i in tiles.size():
		var unlocked := i + 1 <= active_rank
		requirements[i].text = "%d TP" % rank_limits[i]
		status_icons[i].visible = unlocked
		lock_icons[i].visible = not unlocked
	var amount := 1.0
	if active_rank < rank_limits.size():
		var next: int = rank_limits[active_rank]
		var previous: int = rank_limits[active_rank - 1]
		next_label.text = "TOPLAM %d TP   ·   VIP %d İÇİN %d TP DAHA" % [total_xp, active_rank + 1, next - total_xp]
		progress.max_value = next - previous
		amount = float(total_xp - previous)
	else:
		next_label.text = "TOPLAM %d TP   ·   EN YÜKSEK KADEME" % total_xp
		progress.max_value = 1.0
	show()
	_preview_rank(active_rank)
	if progress_tween != null and progress_tween.is_running():
		progress_tween.kill()
	progress.value = 0
	progress_tween = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	progress_tween.tween_property(progress, "value", amount, 0.8)
	back_button.grab_focus()

func _preview_rank(rank: int) -> void:
	preview_rank = rank
	var ink: Color = RANK_INKS[rank - 1]
	preview_crest.self_modulate = ink
	preview_sigil.self_modulate = Color(ink, 0.51)
	preview_halo.self_modulate = Color(ink, 0.61)
	rank_label.text = "VIP %d" % rank
	rank_label.add_theme_color_override("font_color", ink.lightened(0.25))
	var status := "AKTİF RÜTBE" if rank == active_rank else ("AÇILDI" if rank < active_rank else "KİLİTLİ")
	rank_state.text = "%s   ·   %d TP" % [status, rank_limits[rank - 1]]
	for i in tiles.size():
		var inspected := i + 1 == rank
		var current := i + 1 == active_rank
		var tint: Color = RANK_INKS[i]
		var edge := Fantasy.GOLD if current else Color(tint, 0.66 if inspected else 0.33)
		var surface := Color("3b2b46") if inspected else Color(0.069, 0.077, 0.155, 0.91)
		tiles[i].add_theme_stylebox_override("normal", host.style(surface, edge, 12, 2 if inspected or current else 1))
	if reveal != null and reveal.is_running():
		reveal.kill()
	preview_crest.scale = Vector2.ONE * 0.81
	preview_crest.modulate.a = 0.42
	reveal = create_tween().set_parallel(true)
	reveal.tween_property(preview_crest, "scale", Vector2.ONE, 0.43).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.tween_property(preview_crest, "modulate:a", 1.0, 0.31)

func button_at(at: Vector2) -> Button:
	if back_button.get_global_rect().has_point(at):
		return back_button
	for tile in tiles:
		if tile.get_global_rect().has_point(at):
			return tile
	return null

func _sync_motion() -> void:
	set_process(is_visible_in_tree())

func _process(delta: float) -> void:
	clock += delta
	preview_crest.position.y = 34.0 + sin(clock * 1.62) * 7.0
	preview_sigil.rotation = clock * 0.14
	preview_halo.self_modulate.a = 0.52 + sin(clock * 1.68) * 0.12
