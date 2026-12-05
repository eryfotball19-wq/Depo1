extends SceneTree
## Functional clearance-field scheduling regression. This is not a speed test.
## Run: godot --headless --path . --script tests/navigation_activity_0084.gd
const Flow = preload("res://scripts/flow_field.gd")
const ORIGIN = Vector2(1152, 1628)
const STEP = 1.0 / 60.0
const CLEARANCES = [26.0, 38.0, 48.0]
const FIELD_NAMES = ["normal", "heavy", "guardian"]
const OFFSETS = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var game: Node
var director: Node
var checks: Array = []
var failures: Array = []
var snapshots: Array = []
var references: Array = []
var route: Array[Vector2i] = []

func _initialize() -> void:
	call_deferred("run")

func check(label: String, passed: bool, detail: Dictionary = {}) -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failures.append(label)
		push_error(label)

func fields() -> Array:
	return [director.flow, director.heavy_flow, director.boss_flow]

func counts() -> Array:
	return [director.flow.rebuild_count, director.heavy_flow.rebuild_count, director.boss_flow.rebuild_count]

func cell_center(at: Vector2i) -> Vector2:
	return (Vector2(at) + Vector2.ONE * 0.5) * Flow.CELL

func common_free(at: Vector2i) -> bool:
	for reference in references:
		if not reference.is_free(at):
			return false
	return true

func make_route() -> Array[Vector2i]:
	# Find a connected route on all three clearance maps, rather than guessing
	# positions that may cross a tree or select disconnected meadow islands.
	var start: Vector2i = references[0].cell(ORIGIN)
	var result: Array[Vector2i] = []
	if not common_free(start):
		return result
	var frontier: Array[Vector2i] = [start]
	var previous: Dictionary = {start: start}
	var depth: Dictionary = {start: 0}
	var endpoint: Vector2i = start
	var head: int = 0
	while head < frontier.size():
		var at: Vector2i = frontier[head]
		head += 1
		if depth[at] > depth[endpoint]:
			endpoint = at
		if depth[at] >= 16:
			break
		for offset: Vector2i in OFFSETS:
			var next: Vector2i = at + offset
			if not previous.has(next) and common_free(next):
				previous[next] = at
				depth[next] = depth[at] + 1
				frontier.append(next)
	while endpoint != start:
		result.push_front(endpoint)
		endpoint = previous[endpoint]
	result.push_front(start)
	return result

func original_distances(reference: RefCounted, target: Vector2) -> PackedInt32Array:
	# Independent, fresh cardinal BFS: no director activity flags, cached neighbor
	# lists, requested-cell history or update clock are consulted. The static
	# obstacle raster is built at the original 26/38/48px clearances above.
	var distances := PackedInt32Array()
	distances.resize(Flow.WIDTH * Flow.HEIGHT)
	distances.fill(-1)
	var target_cell: Vector2i = reference.cell(target)
	if not reference.is_free(target_cell):
		return distances
	var queue: Array[Vector2i] = [target_cell]
	distances[target_cell.y * Flow.WIDTH + target_cell.x] = 0
	var head: int = 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		var next_distance: int = distances[at.y * Flow.WIDTH + at.x] + 1
		for offset: Vector2i in OFFSETS:
			var next: Vector2i = at + offset
			if not reference.is_free(next):
				continue
			var index: int = next.y * Flow.WIDTH + next.x
			if distances[index] < 0:
				distances[index] = next_distance
				queue.append(next)
	return distances

func field_fingerprint(distance: PackedInt32Array) -> Dictionary:
	var reachable := PackedByteArray()
	reachable.resize(distance.size())
	var count: int = 0
	for index in distance.size():
		if distance[index] >= 0:
			reachable[index] = 1
			count += 1
	return {"reachable_count": count, "reachable_sha256": reachable.hex_encode().sha256_text(), "distance_sha256": distance.to_byte_array().hex_encode().sha256_text()}

func verify_field(index: int, label: String) -> void:
	var navigation: RefCounted = fields()[index]
	var reference: RefCounted = references[index]
	var expected: PackedInt32Array = original_distances(reference, game.hero.global_position)
	var actual_fingerprint: Dictionary = field_fingerprint(navigation.distance)
	var expected_fingerprint: Dictionary = field_fingerprint(expected)
	var cell: Vector2i = navigation.cell(game.hero.global_position)
	check(label + " target is current", navigation.requested_cell == cell and navigation.target_cell == cell)
	check(label + " clearance raster unchanged", navigation.blocked == reference.blocked)
	check(label + " reachable set matches original BFS", actual_fingerprint.reachable_sha256 == expected_fingerprint.reachable_sha256)
	check(label + " exact route distances match original BFS", navigation.distance == expected)
	snapshots.append({"stage": label, "field": FIELD_NAMES[index], "clearance": CLEARANCES[index], "hero_cell": [cell.x, cell.y], "rebuild_count": navigation.rebuild_count, "actual": actual_fingerprint, "reference": expected_fingerprint})

func settle_at(at: Vector2i) -> void:
	game.hero.position = cell_center(at)
	game.hero.reset_physics_interpolation()
	# A changed cell may intentionally wait for the original 120ms throttle.
	# Ten fixed simulation steps exceed that window without altering its clock.
	for tick in 10:
		director._physics_process(STEP)

func prepare_enemy(enemy: Node) -> void:
	enemy.state = "chase"
	enemy.attack_cooldown = 10000.0
	enemy.set_art_opacity(1.0)

func verify_spawn(enemy: Node, field_index: int, label: String) -> void:
	var reference: RefCounted = references[field_index]
	var expected: PackedInt32Array = original_distances(reference, game.hero.global_position)
	var at: Vector2i = reference.cell(enemy.global_position)
	check(label + " spawned on its own clearance map", reference.position_free(enemy.global_position))
	check(label + " spawn is reachable from current hero cell", reference.inside(at) and expected[at.y * Flow.WIDTH + at.x] >= 0)
	prepare_enemy(enemy)

func verify_actor_navigation(enemy: Node, field_index: int, label: String) -> void:
	# Refresh a separate reference field and compare the direction produced by
	# the real director before manual_update moves the actor this step.
	var reference: RefCounted = references[field_index]
	reference.clock = 0.0
	reference.requested_cell = Vector2i(-999, -999)
	reference.update(1.0, game.hero.global_position)
	var expected: Vector2 = reference.direction(enemy.position, game.hero.global_position)
	enemy.nav_clock = 0.0
	director._physics_process(STEP)
	check(label + " navigation uses current correct clearance field", enemy.nav_direction.is_equal_approx(expected), {"expected": [expected.x, expected.y], "actual": [enemy.nav_direction.x, enemy.nav_direction.y]})

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.interface.set_open(true)
	game.reset_run()
	game.interface.set_open(false)
	# All gameplay ticks below are explicit. Timers, spawn cadence, player input
	# and combat callbacks cannot race the scheduling assertions.
	# PROCESS_MODE_DISABLED would remove CollisionObject2D bodies from their
	# physics space. Disable callbacks, not scene participation/collisions.
	disable_callbacks(game)
	await physics_frame
	director = game.combat.director
	director.spawning = false
	director.elapsed = 0.0
	director.mini_boss_spawned = true
	director.boss_spawned = true
	game.hero.position = ORIGIN
	game.hero.current_health = game.hero.max_health
	game.hero.invulnerability = 100000.0
	game.hero.input_direction = Vector2.ZERO
	game.hero.actual_velocity = Vector2.ZERO
	game.combat.auto_enabled = false
	game.combat.clear_transients()
	for enemy in director.enemies:
		enemy.deactivate()
	director.alive_count = 0
	for clearance: float in CLEARANCES:
		var reference: RefCounted = Flow.new()
		reference.build(director.world, clearance)
		references.append(reference)
	route = make_route()
	check("fixture has at least twelve connected cells at all clearances", route.size() >= 12, {"route_cells": route.size()})
	if route.size() < 12:
		await finish()
		return
	for index in 12:
		var kind: String = "thorn_wolf" if index % 3 == 0 else "moss_slime"
		check("small enemy spawn " + str(index + 1), director.spawn_one(kind, true))
	for enemy in director.enemies:
		if enemy.alive:
			prepare_enemy(enemy)
	check("fixture has exactly twelve small enemies", director.alive_count == 12)
	var all_small: bool = true
	for enemy in director.enemies:
		if enemy.alive and (enemy.kind == "thorn_brute" or enemy.is_boss):
			all_small = false
	check("fixture has no active heavy or boss", all_small)
	var before: Array = counts()
	for index in range(1, 5):
		settle_at(route[index])
		verify_field(0, "small crowd cell " + str(index))
	var after: Array = counts()
	check("normal routes refresh while small enemies pursue", after[0] > before[0])
	check("unused heavy field performs no BFS rebuild", after[1] == before[1], {"before": before[1], "after": after[1]})
	check("unused guardian field performs no BFS rebuild", after[2] == before[2], {"before": before[2], "after": after[2]})

	# Spawn without first ticking the director at the new cell: lazy fields must
	# be current before the spawn reachability query, not one tick afterwards.
	game.hero.position = cell_center(route[5])
	before = counts()
	var alpha_spawned: bool = director.spawn_alpha()
	check("director spawns and promotes alpha", alpha_spawned and is_instance_valid(director.mini_boss) and director.mini_boss.boss_role == "alpha")
	if alpha_spawned:
		check("alpha refreshes dormant heavy field before returning", director.heavy_flow.rebuild_count > before[1])
		verify_field(1, "alpha spawn")
		verify_spawn(director.mini_boss, 1, "alpha")
		for index in range(6, 8):
			settle_at(route[index])
			verify_field(1, "alpha moving cell " + str(index))
			verify_actor_navigation(director.mini_boss, 1, "alpha moving cell " + str(index))
	check("guardian field remains dormant during alpha pursuit", director.boss_flow.rebuild_count == before[2])

	game.hero.position = cell_center(route[8])
	before = counts()
	var guardian_spawned: bool = director.spawn_boss()
	check("director spawns and promotes guardian", guardian_spawned and is_instance_valid(director.boss) and director.boss.boss_role == "guardian")
	if guardian_spawned:
		check("guardian refreshes dormant boss field before returning", director.boss_flow.rebuild_count > before[2])
		verify_field(2, "guardian spawn")
		verify_spawn(director.boss, 2, "guardian")
		for index in range(9, 11):
			settle_at(route[index])
			for field_index in 3:
				verify_field(field_index, "both bosses moving cell " + str(index) + " " + FIELD_NAMES[field_index])
			verify_actor_navigation(director.boss, 2, "guardian moving cell " + str(index))
			if alpha_spawned:
				verify_actor_navigation(director.mini_boss, 1, "alpha alongside guardian cell " + str(index))

	# Dead/despawned bosses must stop requesting BFS work again.
	for enemy in director.enemies:
		if enemy.alive and (enemy.is_boss or enemy.kind == "thorn_brute"):
			enemy.deactivate()
	var living: int = 0
	for enemy in director.enemies:
		if enemy.alive:
			living += 1
	director.alive_count = living
	before = counts()
	settle_at(route[11])
	after = counts()
	check("normal pursuit continues after boss deactivation", after[0] > before[0])
	check("heavy field becomes dormant after alpha deactivation", after[1] == before[1])
	check("guardian field becomes dormant after guardian deactivation", after[2] == before[2])
	verify_field(0, "small crowd after bosses")
	await finish()

func disable_callbacks(node:Node)->void:
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children():disable_callbacks(child)

func finish() -> void:
	var route_cells: Array = []
	for at: Vector2i in route:
		route_cells.append([at.x, at.y])
	var report: Dictionary = {"test": "navigation_activity_0084", "version": ProjectSettings.get_setting("application/config/version"), "engine": Engine.get_version_info().string, "display": DisplayServer.get_name(), "android_device_tested": false, "functional_test_only": true, "fixed_delta_seconds": STEP, "clearances_px": CLEARANCES, "reference": "Fresh independent cardinal BFS on separately built original clearance rasters; exact distance arrays and reachable hashes compared", "route_cells": route_cells, "passed": checks.size() - failures.size(), "total": checks.size(), "checks": checks, "failures": failures, "snapshots": snapshots}
	var file := FileAccess.open("res://docs/navigation_activity_0084.json", FileAccess.WRITE)
	if file == null:
		push_error("Cannot write navigation activity report")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("NAVIGATION_ACTIVITY_0084 ", report.passed, "/", report.total, " ", failures)
	game.ready_for_play = false
	game.hero.frozen = true
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
