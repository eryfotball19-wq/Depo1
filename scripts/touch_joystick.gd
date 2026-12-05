extends Control

const RADIUS: float = 74.0
const DEADZONE: float = 0.10
var direction: Vector2 = Vector2.ZERO
var enabled: bool = true
var finger: int = -1
var mouse_active: bool = false
var origin: Vector2 = Vector2.ZERO
var knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(queue_redraw)

func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and can_start(event.position):
			finger = event.index
			begin(event.position)
		elif not event.pressed and event.index == finger:
			reset()
	elif event is InputEventScreenDrag and event.index == finger:
		update_knob(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and finger == -1 and can_start(event.position):
			mouse_active = true
			begin(event.position)
		elif not event.pressed and mouse_active:
			reset()
	elif event is InputEventMouseMotion and mouse_active:
		update_knob(event.position)

func can_start(point: Vector2) -> bool:
	var bounds := get_viewport_rect().size
	return point.x < bounds.x * 0.62 and point.y > bounds.y * 0.43

func begin(point: Vector2) -> void:
	origin = point
	knob = point
	direction = Vector2.ZERO
	queue_redraw()

func update_knob(point: Vector2) -> void:
	# A floating origin follows excess travel, so reversing never crosses an old
	# off-screen dead area after a long drag. The owning finger remains unchanged.
	var travel := point - origin
	if travel.length() > RADIUS:
		origin = point - travel.normalized() * RADIUS
	var offset := (point - origin).limit_length(RADIUS)
	knob = origin + offset
	var strength := offset.length() / RADIUS
	direction = offset.normalized() * clampf((strength - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	queue_redraw()

func reset() -> void:
	finger = -1
	mouse_active = false
	direction = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var active := finger != -1 or mouse_active
	var center := origin if active else Vector2(110, get_viewport_rect().size.y - 140)
	var handle := knob if active else center
	var alpha: float = 0.36 if active else 0.16
	draw_circle(center, RADIUS, Color(0.035, 0.08, 0.06, alpha), true, -1.0, true)
	draw_arc(center, RADIUS, 0, TAU, 64, Color(0.82, 0.95, 0.82, alpha + 0.10), 2.5, true)
	draw_circle(handle, 29, Color(0.87, 0.96, 0.88, alpha + 0.11), true, -1.0, true)
	draw_arc(handle, 29, 0, TAU, 40, Color(0.95, 1.0, 0.95, alpha + 0.05), 1.5, true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()
