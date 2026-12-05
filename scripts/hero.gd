extends CharacterBody2D

signal character_changed(index: int)

const MOVE_SPEED: float = 230.0
const ACCELERATION: float = 2800.0
const BRAKING: float = 6200.0
const TURN_ACCELERATION: float = 4200.0
const STRIDE_LENGTH: float = 94.0
const WALK_FRAMES: Array[int] = [1, 2, 3, 2]
const MotionStyles = preload("res://scripts/motion_styles.gd")
const Art = preload("res://scripts/project_art.gd")
var movement_speed: float = MOVE_SPEED
var stride_length: float = STRIDE_LENGTH
var motion_style: Dictionary = {}
var footstep_distance: float = 0.0
var footsteps_total: int = 0
var footfall_side: float = -1.0
var footfalls: Array[Dictionary] = []
var footfall_art: Node2D

var catalog: Array = []
var current_index: int = 1
var frozen: bool = false
var touch_direction: Vector2 = Vector2.ZERO
var test_input_enabled: bool = false
var test_direction: Vector2 = Vector2.ZERO
var facing_direction: Vector2 = Vector2.DOWN
var facing_row: int = 0
var elapsed_walk: float = 0.0
var gait_phase: float = 0.0
var gait_energy: float = 0.0
var idle_time: float = 0.0
var rest_time: float = 0.0
var actual_velocity: Vector2 = Vector2.ZERO
var last_step_distance: float = 0.0
var animated_frame: int = -1
var current_sheet: Texture2D
var frames: Array[AtlasTexture] = []
var anchors: Array[Vector2] = []
var visual_scale: float = 1.0
var pose_scale: Vector2 = Vector2.ONE
var body_sprite: Sprite2D
var visual_root: Node2D
var shadow: Node2D
var travelled_distance: float = 0.0
var input_direction := Vector2.ZERO
var footfalls_visible := false
# One presentation clock for pelvis, torso, feet and weapon. Physics never reads
# a transform that has been moved to a fractional render sample.
var motion_pose_previous:=Transform2D.IDENTITY
var motion_pose_current:=Transform2D.IDENTITY
var motion_root_previous:=Vector2.ZERO
var motion_root_current:=Vector2.ZERO
var presentation_primed:bool=false
var presentation_fraction:float=1.
var presentation_camera:Camera2D

func _ready() -> void:
	# visual_root already samples the previous/current physics snapshots.
	# Interpolating its CharacterBody2D parent again doubles that offset.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = -10
	collision_layer = 2
	collision_mask = 5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 17.0
	shape.shape = circle
	shape.position = Vector2(0, -7)
	add_child(shape)
	shadow = Node2D.new()
	shadow.name = "GroundContact"
	shadow.z_index = -1
	shadow.draw.connect(_draw_shadow)
	add_child(shadow)
	footfall_art = Node2D.new()
	footfall_art.name = "SoftFootContacts"
	footfall_art.z_index = -2
	footfall_art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	footfall_art.draw.connect(_draw_footfalls)
	add_child(footfall_art)
	for i in range(10):
		footfalls.append({"active":false,"position":Vector2.ZERO,"age":0.0})
	visual_root = Node2D.new()
	visual_root.name = "WeightAndBreathing"
	visual_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(visual_root)
	body_sprite = Sprite2D.new()
	body_sprite.centered = false
	# Atlas changes and their compensating anchor must appear in the same frame.
	body_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var cutout := ShaderMaterial.new()
	cutout.shader = preload("res://assets/art/character_cutout.gdshader")
	body_sprite.material = cutout
	visual_root.add_child(body_sprite)
	shadow.queue_redraw()

func configure(entries: Array, index: int) -> void:
	catalog = entries
	set_character(index)

func set_character(index: int) -> void:
	if catalog.is_empty(): return
	current_index = posmod(index, catalog.size())
	var entry: Dictionary = catalog[current_index]
	motion_style = MotionStyles.for_id(str(entry["id"]))
	stride_length = float(motion_style["stride"])
	footstep_distance = 0.0
	footfall_side = -1.0
	for footfall in footfalls: footfall["active"] = false
	current_sheet = Art.texture(str(entry["texture"]))
	frames.clear()
	anchors.clear()
	for region in entry["regions"]:
		var frame := AtlasTexture.new()
		frame.atlas = current_sheet
		frame.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
		frames.append(frame)
	for anchor in entry["anchors"]:
		anchors.append(Vector2(float(anchor[0]), float(anchor[1])))
	visual_scale = float(entry["scale"])
	facing_row = 0
	facing_direction = Vector2.DOWN
	elapsed_walk = 0.0
	gait_phase = 0.0
	gait_energy = 0.0
	rest_time = 0.0
	idle_time = 0.0
	actual_velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	pose_scale = Vector2.ONE
	animated_frame = -1
	body_sprite.flip_h = false
	visual_root.position = Vector2.ZERO
	visual_root.rotation = 0.0
	presentation_primed=false
	motion_pose_current=Transform2D.IDENTITY
	motion_pose_previous=motion_pose_current
	show_frame(0)
	sync_presentation()
	character_changed.emit(current_index)

func movement_input() -> Vector2:
	var direction: Vector2 = test_direction if test_input_enabled else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not test_input_enabled and touch_direction.length_squared() > 0.0025:
		direction = touch_direction
	direction = direction.limit_length(1.0)
	return Vector2.ZERO if direction.length_squared() < 0.0009 else direction

func _physics_process(delta: float) -> void:
	if frozen:
		velocity=Vector2.ZERO;actual_velocity=Vector2.ZERO;last_step_distance=0.;return
	visual_root.transform=motion_pose_current
	if not presentation_primed or global_position.distance_squared_to(motion_root_current)>10000.:
		motion_root_previous=global_position;motion_root_current=global_position
		motion_pose_previous=motion_pose_current;presentation_primed=true
	motion_root_previous=motion_root_current
	motion_pose_previous=motion_pose_current
	input_direction = movement_input()
	var direction: Vector2 = input_direction
	if direction != Vector2.ZERO:
		facing_direction = direction.normalized()
	var desired_velocity := direction * movement_speed
	velocity = steer_velocity(velocity, desired_velocity, delta)
	var before := global_position
	move_and_slide()
	var movement := global_position - before
	last_step_distance = movement.length()
	actual_velocity = movement / maxf(delta, 0.00001)
	travelled_distance += last_step_distance
	var moving: bool = actual_velocity.length_squared() > 16.0 and last_step_distance > 0.025
	if moving:
		_update_facing(actual_velocity)
		gait_phase = fposmod(gait_phase + last_step_distance / stride_length, 1.0)
		footstep_distance += last_step_distance
		while footstep_distance >= stride_length*0.5:
			footstep_distance -= stride_length*0.5
			_emit_footfall()
		elapsed_walk += delta
		rest_time = 0.0
	else:
		if not frozen and desired_velocity.length() > 8.0:
			_update_facing(desired_velocity)
		rest_time += delta
		if not frozen and gait_energy > 0.12:
			# Finish the current contact rather than snap a raised foot to idle.
			var contact_phase: float = roundf(gait_phase * 2.0) * 0.5
			gait_phase = lerpf(gait_phase, contact_phase, 1.0 - exp(-22.0 * delta))
	var speed_ratio := clampf(actual_velocity.length() / movement_speed, 0.0, 1.0)
	gait_energy = lerpf(gait_energy, speed_ratio if moving else 0.0, 1.0 - exp(-18.0 * delta))
	_update_weight(delta)
	motion_pose_current=visual_root.transform
	motion_root_current=global_position
	if not frozen:
		for footfall in footfalls:
			if footfall["active"]:
				footfall["age"] = float(footfall["age"])+delta
				if float(footfall["age"]) >= 0.30: footfall["active"] = false
	var any_footfalls := false
	for footfall in footfalls:
		if footfall["active"]: any_footfalls = true; break
	if any_footfalls or footfalls_visible: footfall_art.queue_redraw()
	footfalls_visible = any_footfalls
	if moving or rest_time < 0.14 and gait_energy > 0.12:
		var step := mini(int(visible_gait_phase() * 4.0), WALK_FRAMES.size() - 1)
		show_frame(facing_row * 4 + WALK_FRAMES[step])
	else:
		show_frame(facing_row * 4)

## Splits the current velocity into a part along the wanted heading and a sideways
## drift. The drift brakes hard, so pivots carve cleanly instead of sliding wide,
## while the forward part keeps the old start/stop feel and analog speed.
func steer_velocity(current: Vector2, desired: Vector2, delta: float) -> Vector2:
	if desired == Vector2.ZERO:
		return current.move_toward(Vector2.ZERO, BRAKING * delta)
	var heading: Vector2 = desired.normalized()
	var along: float = current.dot(heading)
	var lateral: Vector2 = (current - heading * along).move_toward(Vector2.ZERO, BRAKING * delta)
	var target: float = desired.length()
	var rate: float = ACCELERATION
	if along < 0.0 or along > target:
		rate = BRAKING
	elif current.length_squared() > 0.01 and current.normalized().dot(heading) < 0.98:
		rate = TURN_ACCELERATION
	along = move_toward(along, target, rate * delta)
	return heading * along + lateral

func _update_facing(motion: Vector2) -> void:
	var view:Dictionary=preload("res://scripts/facing_view.gd").choose(motion,facing_row,body_sprite.flip_h)
	facing_row=int(view["row"])
	body_sprite.flip_h=bool(view["mirrored"])

func _update_weight(delta: float) -> void:
	if not frozen: idle_time += delta
	if motion_style.is_empty(): return
	var phase: float = visible_gait_phase()
	var step_wave := sin(phase * TAU)
	var contact := (0.5+0.5*cos(phase * TAU * 2.0)) * gait_energy
	var breath := sin(idle_time * TAU / 3.8) * 0.0017 * (1.0 - gait_energy)
	var squash: float = float(motion_style["squash"])
	var target_pose := Vector2(1.0 + contact * squash*0.60, 1.0 - contact * squash + breath)
	pose_scale = pose_scale.lerp(target_pose, 1.0 - exp(-24.0 * delta))
	var lift := (0.5 - cos(phase * TAU * 2.0)*0.5) * float(motion_style["bob"]) * .60 * gait_energy
	var target_lean := actual_velocity.x / movement_speed * float(motion_style["lean"]) + step_wave * float(motion_style["sway"]) * gait_energy
	visual_root.position.x = lerpf(visual_root.position.x, step_wave*.45*gait_energy, 1.0-exp(-20.0*delta))
	visual_root.position.y = lerpf(visual_root.position.y, -lift, 1.0 - exp(-22.0 * delta))
	visual_root.rotation = lerp_angle(visual_root.rotation, target_lean, 1.0 - exp(-18.0 * delta))

func _process(_delta:float)->void:
	if not presentation_primed:return
	if not frozen:presentation_fraction=Engine.get_physics_interpolation_fraction() if ProjectSettings.get_setting("physics/common/physics_interpolation",false) else 1.
	render_presentation(presentation_fraction)

func sync_presentation(reset_pose:bool=false)->void:
	if reset_pose:
		gait_phase=0.;gait_energy=0.;footstep_distance=0.;last_step_distance=0.
		motion_pose_current=Transform2D.IDENTITY
	motion_root_previous=global_position;motion_root_current=global_position
	motion_pose_previous=motion_pose_current
	presentation_fraction=1.;presentation_primed=true
	render_presentation(1.)

func render_ground(f:float)->Vector2:
	return motion_root_previous.lerp(motion_root_current,f)

func render_presentation(f:float)->void:
	var pose:Transform2D=motion_pose_previous.interpolate_with(motion_pose_current,f)
	var ground:Vector2=render_ground(f)
	pose.origin+=ground
	visual_root.global_transform=pose
	shadow.global_position=ground
	# Camera and actor must sample the same instant. A physics-only camera
	# otherwise steps against a render-interpolated actor at 90/120/144 Hz.
	if is_instance_valid(presentation_camera):presentation_camera.global_position=ground

func is_backpedaling() -> bool:
	return false

func visible_gait_phase() -> float:
	return fposmod(-gait_phase,1.0) if is_backpedaling() else gait_phase

func _emit_footfall() -> void:
	if frozen or last_step_distance < 0.025: return
	footfall_side *= -1.0
	footsteps_total += 1
	var side := actual_velocity.normalized().orthogonal()*footfall_side*6.0
	for footfall in footfalls:
		if not footfall["active"]:
			footfall["active"] = true
			footfall["position"] = global_position+side-actual_velocity.normalized()*4.0
			footfall["age"] = 0.0
			return

func _draw_footfalls() -> void:
	for footfall in footfalls:
		if not footfall["active"]: continue
		var t: float = float(footfall["age"])/0.30
		var p: Vector2 = to_local(footfall["position"])
		footfall_art.draw_set_transform(p,0,Vector2(1,0.40))
		footfall_art.draw_circle(Vector2.ZERO,lerpf(2.5,7.0,t),Color(0.52,0.57,0.30,(1.0-t)*0.11),true,-1,true)
	footfall_art.draw_set_transform(Vector2.ZERO)

func show_frame(index: int) -> void:
	if frames.is_empty(): return
	var next_frame: int = clampi(index, 0, frames.size() - 1)
	if next_frame != animated_frame:
		body_sprite.texture = frames[next_frame]
	animated_frame = next_frame
	body_sprite.scale = Vector2.ONE * visual_scale * pose_scale
	var anchor: Vector2 = anchors[animated_frame]
	var size: Vector2 = frames[animated_frame].get_size()
	if body_sprite.flip_h: anchor.x = size.x - anchor.x
	body_sprite.position = -anchor * body_sprite.scale

func _draw_shadow() -> void:
	# A soft ground patch plus tight contact directly under the boots.
	shadow.draw_set_transform(Vector2(2.0, -1.0), 0.0, Vector2(1.0, 0.30))
	shadow.draw_circle(Vector2.ZERO, 29.0, Color(0.015, 0.035, 0.012, 0.08), true, -1.0, true)
	shadow.draw_circle(Vector2.ZERO, 23.0, Color(0.015, 0.035, 0.012, 0.14), true, -1.0, true)
	shadow.draw_circle(Vector2.ZERO, 16.0, Color(0.012, 0.03, 0.01, 0.15), true, -1.0, true)
	shadow.draw_set_transform(Vector2.ZERO)
