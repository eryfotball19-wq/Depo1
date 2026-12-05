extends "res://scripts/map_world.gd"
const Imported=preload("res://scripts/expansion/expansion_art.gd")
var tower_number:int=0
var map_bounds:=Rect2(Vector2.ZERO,WORLD_SIZE)
func configure(number:int,spec:Dictionary)->void:
 for child in get_children():remove_child(child);child.queue_free()
 obstacle_records.clear();foreground_records.clear();foreground_materials.clear();obstacle_count=0;foreground_count=0
 tower_number=number;ground_art=null;map_texture=null;baked_texture=null;grass_texture=null;terrain_material=null
 map_texture=Imported.texture(spec.map_art)
 var ground:=Sprite2D.new();ground.texture=map_texture;ground.centered=false;ground.z_index=-20;ground.scale=Vector2.ONE*(WORLD_SIZE.y/map_texture.get_height());map_bounds=Rect2((WORLD_SIZE-map_texture.get_size()*ground.scale)*.5,map_texture.get_size()*ground.scale);ground.position=map_bounds.position;ground.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;add_child(ground)
 ground_art=ground
 # The illustrated thumbnails contain walls/portals: keep traversal on their
 # central floor, rather than allowing actors through the painted perimeter.
 walk_rect=Rect2(map_bounds.position+map_bounds.size*Vector2(.17,.31),map_bounds.size*Vector2(.66,.49))
 var r:Rect2=walk_rect
 add_boundary(Vector2(r.position.x-100,r.get_center().y),Vector2(200,r.size.y+400))
 add_boundary(Vector2(r.end.x+100,r.get_center().y),Vector2(200,r.size.y+400))
 add_boundary(Vector2(r.get_center().x,r.position.y-100),Vector2(r.size.x+400,200))
 add_boundary(Vector2(r.get_center().x,r.end.y+100),Vector2(r.size.x+400,200))
 add_floor_edge(PackedVector2Array([r.position,r.position+Vector2(r.size.x*.22,0),r.position+Vector2(0,r.size.y*.60)]))
 add_floor_edge(PackedVector2Array([Vector2(r.end.x-r.size.x*.22,r.position.y),Vector2(r.end.x,r.position.y),Vector2(r.end.x,r.position.y+r.size.y*.60)]))
func add_floor_edge(points:PackedVector2Array)->void:
 var body:=StaticBody2D.new();body.collision_layer=1;body.collision_mask=6
 var shape:=CollisionPolygon2D.new();shape.polygon=points;body.add_child(shape);add_child(body)
 obstacle_records.append({"polygon":points,"body":body,"id":"arena_edge","kind":"wall","test_point":points[0]});obstacle_count+=1
func apply_quality(level:int)->void:
 if tower_number==0:super.apply_quality(level)

func navigation_cache_key(clearance:float)->String:
 var geometry:Array=[walk_rect,clearance]
 for record:Dictionary in obstacle_records:geometry.append(record.polygon)
 return str(geometry)
