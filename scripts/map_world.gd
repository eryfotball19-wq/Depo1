extends Node2D

const Art = preload("res://scripts/project_art.gd")
const WORLD_SIZE := Vector2(2304,3072)
const WALK_MARGIN:float=98.0
var walk_rect:=Rect2(Vector2.ONE*WALK_MARGIN,WORLD_SIZE-Vector2.ONE*WALK_MARGIN*2.0)
var obstacle_count:int=0
var obstacle_records:Array[Dictionary]=[]
var foreground_count:int=0
var source_size:=Vector2(1086,1448)
var map_texture:Texture2D
var ground_art:Sprite2D
var baked_texture:Texture2D
var grass_texture:Texture2D
var terrain_material:ShaderMaterial
var foreground_records:Array[Dictionary]=[]
var foreground_materials:Dictionary={}
var followed_hero:Node2D
var last_hero_position := Vector2(INF,INF)

func build()->bool:
 y_sort_enabled=true
 map_texture=Art.texture("res://assets/art/forest_refined.png")
 if map_texture == null or map_texture.get_size() == Vector2.ZERO:
  return false
 grass_texture=Art.texture("res://assets/art/grass_detail.png")
 var ground:=Sprite2D.new();ground.name="ApprovedForestArt";ground.z_index=-20
 ground_art=ground
 baked_texture=Art.texture("res://assets/art/forest_baked_0082.png")
 ground.texture=baked_texture;ground.centered=false
 ground.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 ground.scale=WORLD_SIZE/map_texture.get_size();add_child(ground)
 if grass_texture != null:
  terrain_material=ShaderMaterial.new();terrain_material.shader=preload("res://assets/art/terrain_detail.gdshader")
  terrain_material.set_shader_parameter("grass_detail",grass_texture)
  # The static graded forest is baked once. Animated canopy is optional in
  # high quality; mobile balanced/smooth avoid this full-screen shader.
  ground.material=null
 add_boundary(Vector2(-100,WORLD_SIZE.y*.5),Vector2(200+WALK_MARGIN*2,WORLD_SIZE.y+400))
 add_boundary(Vector2(WORLD_SIZE.x+100,WORLD_SIZE.y*.5),Vector2(200+WALK_MARGIN*2,WORLD_SIZE.y+400))
 add_boundary(Vector2(WORLD_SIZE.x*.5,-100),Vector2(WORLD_SIZE.x+400,200+WALK_MARGIN*2))
 add_boundary(Vector2(WORLD_SIZE.x*.5,WORLD_SIZE.y+100),Vector2(WORLD_SIZE.x+400,200+WALK_MARGIN*2))
 var document:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/world_obstacles.json"))
 source_size=Vector2(document["source_size"][0],document["source_size"][1])
 for item in document["obstacles"]:add_obstacle(item)
 return true

func map_point(point:Vector2)->Vector2:
 return point/source_size*WORLD_SIZE

func add_boundary(center:Vector2,size:Vector2)->void:
 var shape:=RectangleShape2D.new();shape.size=size
 var body:=StaticBody2D.new();body.name="WorldBoundary";body.collision_layer=1;body.collision_mask=6;body.position=center
 var collision:=CollisionShape2D.new();collision.shape=shape;body.add_child(collision);add_child(body);obstacle_count+=1

func add_obstacle(item:Dictionary)->void:
 var test_source:=Vector2(item["test_point"][0],item["test_point"][1])
 var origin:Vector2=map_point(test_source)
 var body:=StaticBody2D.new();body.name="Solid_"+str(item["id"]);body.position=origin;body.collision_layer=1;body.collision_mask=6
 var points:=PackedVector2Array();var world_points:=PackedVector2Array()
 for point in item["footprint"]:
  var p:Vector2=map_point(Vector2(point[0],point[1]));points.append(p-origin);world_points.append(p)
 var collision:=CollisionPolygon2D.new();collision.name="Footprint";collision.polygon=points
 body.add_child(collision);add_child(body);obstacle_count+=1
 var record:Dictionary={"id":item["id"],"kind":item["kind"],"body":body,"polygon":world_points,"test_point":origin}
 obstacle_records.append(record)
 record["foregrounds"]=[]
 if item.has("covers"):
  for cover in item["covers"]:add_foreground(item,cover,record)
 elif not item["occluder"].is_empty():
  add_foreground(item,{"id":"main","outline":item["occluder"]},record)

func add_foreground(item:Dictionary,cover:Dictionary,owner_record:Dictionary)->void:
 var outline:Array=cover["outline"]
 if outline.size()<3:return
 var source_x:float=float(item["test_point"][0])
 var base_depth:float=float(cover.get("sort_y",item["sort_y"]))
 var pivot:=Vector2(source_x,base_depth)
 var layer:=Node2D.new();layer.name="Foreground_"+str(item["id"])+"_"+str(cover["id"]);layer.position=map_point(pivot)
 # Moving the sorting pivot must not interpolate or move the painted pixels.
 layer.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var art:=Polygon2D.new();art.name="PaintedSilhouette";art.texture=map_texture;art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var vertices:=PackedVector2Array();var coordinates:=PackedVector2Array()
 for point in outline:
  var p:=Vector2(point[0],point[1]);vertices.append(map_point(p)-layer.position);coordinates.append(p/source_size*map_texture.get_size())
 art.polygon=vertices;art.uv=coordinates
 var material_kind:int=int(item.get("material_kind",1))
 if grass_texture != null:
  if not foreground_materials.has(material_kind):
   var paint:=ShaderMaterial.new();paint.shader=preload("res://assets/art/terrain_detail.gdshader")
   paint.set_shader_parameter("grass_detail",grass_texture)
   paint.set_shader_parameter("foreground_kind",material_kind)
   foreground_materials[material_kind]=paint
  art.material=foreground_materials[material_kind]
 layer.add_child(art);add_child(layer);foreground_count+=1
 var dynamic_depth:bool=str(item.get("depth_mode","constant"))=="footprint" and not cover.has("sort_y")
 var entry:Dictionary={"id":item["id"],"part":cover["id"],"layer":layer,"art":art,"painted_origin":layer.position,"base_depth":base_depth,"dynamic":dynamic_depth,"source_footprint":cover.get("footprint",item["footprint"]),"material_kind":material_kind,"outline":outline}
 foreground_records.append(entry)
 owner_record["foregrounds"].append(entry)
 if not owner_record.has("foreground"):owner_record["foreground"]=layer

func follow_hero(player:Node2D)->void:
 followed_hero=player
 update_foreground_depth(player.global_position)

func _process(_delta:float)->void:
 if not is_instance_valid(followed_hero):return
 update_foreground_depth(followed_hero.global_position)

func update_foreground_depth(player_world:Vector2)->void:
 if player_world.distance_squared_to(last_hero_position) < 0.25:return
 last_hero_position=player_world
 var source_x:float=player_world.x/WORLD_SIZE.x*source_size.x
 for kind in foreground_materials:
  (foreground_materials[kind] as ShaderMaterial).set_shader_parameter("hero_ground",player_world)
 for entry in foreground_records:
  var layer:Node2D=entry["layer"]
  var art:Polygon2D=entry["art"]
  if entry["dynamic"]:
   var depth:float=depth_at_x(source_x,entry["source_footprint"],float(entry["base_depth"]))
   layer.position.y=depth/source_size.y*WORLD_SIZE.y
   art.position=entry["painted_origin"]-layer.position
  # Fade the last few units before the sort boundary, avoiding a hard body pop.
  var opacity:float=smoothstep(0.0,18.0,layer.position.y-player_world.y)
  if absf(art.color.a-opacity)>0.002:art.color=Color(1,1,1,opacity)

static func depth_at_x(source_x:float,footprint:Array,fallback:float)->float:
 var min_x:float=INF;var max_x:float=-INF
 for point in footprint:
  min_x=minf(min_x,float(point[0]));max_x=maxf(max_x,float(point[0]))
 if max_x-min_x<0.001:return fallback
 var x:float=clampf(source_x,min_x+0.0001,max_x-0.0001)
 var depth:float=-INF
 for index in footprint.size():
  var a:Array=footprint[index];var b:Array=footprint[(index+1)%footprint.size()]
  var ax:float=float(a[0]);var bx:float=float(b[0])
  if absf(bx-ax)<0.00001:continue
  if x>=minf(ax,bx) and x<=maxf(ax,bx):
   depth=maxf(depth,lerpf(float(a[1]),float(b[1]),(x-ax)/(bx-ax)))
 return fallback if depth==-INF else depth

func apply_quality(level:int)->void:
 if not is_instance_valid(ground_art):return
 ground_art.texture=map_texture if level==2 else baked_texture
 ground_art.material=terrain_material if level==2 else null
