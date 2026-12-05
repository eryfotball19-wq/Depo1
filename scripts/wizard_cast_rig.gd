extends Polygon2D

# Reuse the approved walking frame. Only the staff and wrist receive a small bend;
# the head, coat hem and boots keep the exact walking geometry and ground anchor.
const COLUMNS: int = 16
const ROWS: int = 18
var landmarks: Array = []
var source_frames: Array = []
var source_anchors: Array = []
var base_points := PackedVector2Array()
var cast_points := PackedVector2Array()
var point_weights := PackedFloat32Array()
var frame_index: int = -1
var grip := Vector2.ZERO
var tip := Vector2.ZERO
var head := Vector2.ZERO
var feet_limit: float = 0.0
var cast_angle: float = 0.0

func _ready() -> void:
 name = "WizardStaffGesture"
 physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var cutout := ShaderMaterial.new()
 cutout.shader = preload("res://assets/art/character_cutout.gdshader")
 material = cutout
 var faces: Array[PackedInt32Array] = []
 for y in ROWS:
  for x in COLUMNS:
   var a: int = y*(COLUMNS+1)+x
   faces.append(PackedInt32Array([a,a+1,a+COLUMNS+2]))
   faces.append(PackedInt32Array([a,a+COLUMNS+2,a+COLUMNS+1]))
 polygons = faces
 hide()

func configure(entry: Dictionary, sheet: Texture2D) -> void:
 texture = sheet
 source_frames = entry["regions"]
 source_anchors = entry["anchors"]
 landmarks = JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/wizard_cast_rig.json"))["frames"]
 frame_index = -1

func build_frame(index: int) -> void:
 frame_index = index
 var rect: Array = source_frames[index]
 var mark: Dictionary = landmarks[index]
 grip = Vector2(mark["grip"][0],mark["grip"][1])
 tip = Vector2(mark["tip"][0],mark["tip"][1])
 head = Vector2(mark["head"][0],mark["head"][1])
 feet_limit = float(source_anchors[index][1])-44.0
 var count: int = (COLUMNS+1)*(ROWS+1)
 base_points.resize(count)
 cast_points.resize(count)
 point_weights.resize(count)
 var coordinates := PackedVector2Array()
 coordinates.resize(count)
 for y in range(ROWS+1):
  for x in range(COLUMNS+1):
   var i: int = y*(COLUMNS+1)+x
   var point := Vector2(float(rect[2])*x/COLUMNS,float(rect[3])*y/ROWS)
   base_points[i] = point
   coordinates[i] = point+Vector2(rect[0],rect[1])
   point_weights[i] = influence_at(point)
 uv = coordinates

func influence_at(point: Vector2) -> float:
 if point.y >= feet_limit: return 0.0
 # Protect the face and hood, even when the staff passes close to them.
 var in_head: float = ((point-head)/Vector2(73,74)).length()
 var head_protection: float = smoothstep(0.98,1.25,in_head)
 var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(point,grip,tip)
 var staff: float = 1.0-smoothstep(16.0,35.0,point.distance_to(nearest))
 var wrist: float = (1.0-smoothstep(18.0,46.0,point.distance_to(grip)))*0.65
 var above_legs: float = 1.0-smoothstep(feet_limit-24.0,feet_limit,point.y)
 return maxf(staff,wrist)*head_protection*above_legs

func deform_point(point: Vector2) -> Vector2:
 var cast_shift: Vector2 = point-grip
 return point+(cast_shift.rotated(cast_angle)-cast_shift)*influence_at(point)

func show_cast(index: int, anchor: Vector2, walk_scale: Vector2, mirrored: bool, age: float, windup: float, duration: float) -> void:
 if frame_index != index: build_frame(index)
 var handedness: float = -1.0 if index/4 == 1 else 1.0
 if age < windup:
  cast_angle = -0.07*smoothstep(0.0,windup,age)
 elif age < windup+0.075:
  cast_angle = lerpf(-0.07,0.035,smoothstep(windup,windup+0.075,age))
 else:
  cast_angle = 0.035*(1.0-smoothstep(windup+0.075,duration,age))
 cast_angle *= handedness
 for i in base_points.size():
  var cast_shift: Vector2 = base_points[i]-grip
  cast_points[i] = base_points[i]+(cast_shift.rotated(cast_angle)-cast_shift)*point_weights[i]
 polygon = cast_points
 scale = walk_scale*Vector2(-1.0 if mirrored else 1.0,1.0)
 position = -anchor*scale
 show()

func socket_position() -> Vector2:
 return to_global(deform_point(tip))
