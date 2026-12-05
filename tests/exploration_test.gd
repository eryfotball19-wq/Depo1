extends SceneTree

var game: Node2D
var checks: Array = []
var failures: Array = []

func _initialize() -> void:
	call_deferred("run")

func check(label: String, condition: bool) -> void:
	checks.append({"name": label, "passed": condition})
	if not condition:
		failures.append(label)
		push_error(label)

func wait_frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.interface.set_open(false)
	game.combat.auto_enabled = false
	game.combat.director.set_physics_process(false)
	game.hero.cancel_attack()
	game.combat.clear_transients()
	await wait_frames(4)
	check("Başlangıç sahnesi hazır", game.ready_for_play)
	if not game.ready_for_play:
		finish()
		return
	var hero = game.hero
	var spawn: Vector2 = hero.position
	check("Sekiz karakter var", game.catalog.size() == 8)
	check("Başlangıç karakteri Büyücü", game.catalog[hero.current_index]["id"] == "buyucu")
	check("Harita 2304 × 3072", game.world.WORLD_SIZE == Vector2(2304, 3072))
	check("Statik çevre çarpışmaları var", game.world.obstacle_count >= 15)
	check("Tek oyuncu ve sabit canavar havuzu", count_bodies(game) == 43)
	var physical_key := InputEventKey.new()
	physical_key.physical_keycode = KEY_D
	physical_key.keycode = KEY_D
	physical_key.pressed = true
	Input.parse_input_event(physical_key)
	await wait_frames(20)
	physical_key.pressed = false
	Input.parse_input_event(physical_key)
	await wait_frames(2)
	check("Fiziksel D tuşu bağlı ve çalışır", hero.position.x > spawn.x + 50)
	hero.position = spawn
	hero.reset_physics_interpolation()
	var tab_key := InputEventKey.new()
	tab_key.keycode = KEY_TAB
	tab_key.physical_keycode = KEY_TAB
	tab_key.pressed = true
	Input.parse_input_event(tab_key)
	await wait_frames(2)
	check("Oyun içinde Tab karakter değiştirmez", hero.current_index == 1)
	tab_key.pressed = false
	Input.parse_input_event(tab_key)
	game.select_character(1)
	for i in game.catalog.size():
		game.interface.set_open(true)
		check("Seçimde hareket durur %d" % i, hero.frozen and not game.joystick.enabled)
		game.interface.home.buttons["character"].pressed.emit()
		game.interface.cards[i].pressed.emit()
		check("Seçim ayrıntıları açar %d" % i, game.interface.is_open and game.interface.panels.visible)
		game.interface.panels.battle_button.pressed.emit()
		await wait_frames(2)
		check("Karakter düğmesi seçer %d" % i, hero.current_index == i and not game.interface.is_open)
		check("Seçim konumu korur %d" % i, hero.position.distance_to(spawn) < 0.1)
		check("On iki animasyon karesi %d" % i, hero.frames.size() == 12 and hero.anchors.size() == 12)
		var entry: Dictionary = game.catalog[i]
		var image: Image = hero.current_sheet.get_image()
		check("Gerçek alfa kanalı %d" % i, image.detect_alpha() != Image.ALPHA_NONE)
		var ids: Dictionary = {}
		for frame in range(12):
			hero.show_frame(frame)
			var region: Rect2 = hero.frames[frame].region
			check("Atlas sınırları %d/%d" % [i, frame], Rect2(Vector2.ZERO, image.get_size()).encloses(region) and region.size.x > 40 and region.size.y > 100)
			var crop := image.get_region(Rect2i(region))
			ids[hash(crop.get_data())] = true
		check("Yürüme pozları birbirinden farklı %d" % i, ids.size() >= 10)
	game.select_character(1)
	hero.position = spawn
	hero.reset_physics_interpolation()
	Input.action_press("move_right")
	await wait_frames(32)
	Input.action_release("move_right")
	var straight: float = hero.position.distance_to(spawn)
	check("Klavye sağ hareket", straight > 100 and straight < 145)
	check("Sağa dönük animasyon", hero.facing_row == 2 and not hero.body_sprite.flip_h)
	await wait_frames(8)
	check("Tuş bırakınca durur", hero.velocity.length() < 0.01 and hero.animated_frame == 8)
	hero.position = spawn
	Input.action_press("move_right")
	Input.action_press("move_down")
	await wait_frames(32)
	Input.action_release("move_right")
	Input.action_release("move_down")
	check("Çapraz hız eşit", absf(hero.position.distance_to(spawn) - straight) < 10)
	hero.position = spawn
	Input.action_press("move_up")
	await wait_frames(8)
	Input.action_release("move_up")
	check("Yukarı giderken arka görünüm", hero.facing_row == 1)
	Input.action_press("move_left")
	await wait_frames(8)
	Input.action_release("move_left")
	check("Sola dönük animasyon", hero.facing_row == 2 and hero.body_sprite.flip_h)
	hero.position = spawn
	await wait_frames(3)
	var size: Vector2 = root.get_visible_rect().size
	var base := Vector2(120, size.y - 160)
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = base
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = base + Vector2(74, 0)
	root.push_input(drag, true)
	await wait_frames(28)
	check("Dokunmatik joystick hareket ettirir", hero.position.x > spawn.x + 75)
	touch.pressed = false
	root.push_input(touch, true)
	await wait_frames(3)
	check("Dokunma bitince durur", game.joystick.direction == Vector2.ZERO and hero.velocity.length() < 0.01)
	game.interface.set_open(true)
	check("Seçim ekranında joystick gizli", not game.joystick.visible)
	var paused_position: Vector2 = hero.position
	Input.action_press("move_right")
	await wait_frames(12)
	Input.action_release("move_right")
	check("Karakter seçimi açıkken yürümez", hero.position.distance_to(paused_position) < 0.1)
	game.interface.set_open(false)
	hero.test_input_enabled = true
	for data in [[Vector2(160, 1250), Vector2.LEFT, 0], [Vector2(2144, 1500), Vector2.RIGHT, 1], [Vector2(960, 170), Vector2.UP, 2], [Vector2(1152, 2902), Vector2.DOWN, 3]]:
		hero.position = data[0]
		hero.test_direction = data[1]
		hero.reset_physics_interpolation()
		await wait_frames(50)
		check("Harita dışına çıkmaz %d" % data[2], game.world.walk_rect.has_point(hero.position))
		hero.test_direction = Vector2.ZERO
		game.camera.reset_smoothing()
		await wait_frames(3)
		var center: Vector2 = game.camera.get_screen_center_position()
		var half: Vector2 = root.get_visible_rect().size / game.camera.zoom / 2.0
		check("Kamera ekran dışı boşluk göstermez %d" % data[2], center.x - half.x >= -1 and center.y - half.y >= -1 and center.x + half.x <= 2305 and center.y + half.y <= 3073)
	hero.position = spawn
	hero.test_direction = Vector2.ZERO
	await wait_frames(3)
	check("Son konumda hız sıfır", hero.velocity == Vector2.ZERO)
	finish()

func count_bodies(node: Node) -> int:
	var result: int = 1 if node is CharacterBody2D else 0
	for child in node.get_children(): result += count_bodies(child)
	return result

func finish() -> void:
	var report := {"engine": Engine.get_version_info()["string"], "checks": checks, "failures": failures, "passed": checks.size() - failures.size(), "total": checks.size(), "android_device_tested": false}
	var file := FileAccess.open("user://exploration_validation.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("EXPLORATION_TEST ", checks.size() - failures.size(), "/", checks.size(), " failures=", failures)
	if is_instance_valid(game):
		await game.combat.audio.drain()
		game.queue_free()
		await process_frame
	quit(0 if failures.is_empty() else 1)
