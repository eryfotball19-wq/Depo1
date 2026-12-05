extends SceneTree
var game:Node2D
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,condition:bool)->void:
 checks.append({"name":label,"passed":condition})
 if not condition:failures.append(label);push_error(label)
func wait_frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func object_named(id:String)->Dictionary:
 for entry in game.world.obstacle_records:
  if entry["id"]==id:return entry
 return {}
func primary(id:String)->Dictionary:
 for entry in game.world.foreground_records:
  if entry["id"]==id:return entry
 return {}
func source_hero(point:Vector2)->void:
 game.hero.position=game.world.map_point(point);game.hero.velocity=Vector2.ZERO
 game.hero.reset_physics_interpolation();game.world.update_foreground_depth(game.hero.position)
func is_inside(point:Vector2,body:Node)->bool:
 var query:=PhysicsPointQueryParameters2D.new();query.position=point;query.collision_mask=1
 for hit in game.get_world_2d().direct_space_state.intersect_point(query,32):
  if hit["collider"]==body:return true
 return false
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await wait_frames(3)
 game.interface.set_open(false);game.combat.director.set_physics_process(false);game.combat.auto_enabled=false
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 check("Duzeltme surumu",ProjectSettings.get_setting("application/config/version")=="0.0.6.2")
 check("Sekiz karakter ve kamera korunur",game.catalog.size()==8 and game.CAMERA_ZOOM==0.66)
 check("Dokulu harita boyutu korunur",game.world.WORLD_SIZE==Vector2(2304,3072) and game.world.terrain_material!=null)
 var wall:Dictionary=primary("north_east_ruin")
 source_hero(Vector2(773,193))
 check("Fotograftaki kuzey duvar onunde bas kesilmez",(wall["layer"] as Node2D).position.y<game.hero.position.y-12)
 var left_depth:float=(wall["layer"] as Node2D).position.y
 source_hero(Vector2(900,240))
 check("Uzun duvarin derinligi yatay konuma uyar",(wall["layer"] as Node2D).position.y>left_depth+35)
 source_hero(Vector2(737,122))
 check("Duvarin arkasinda on plan sirasi korunur",(wall["layer"] as Node2D).position.y>game.hero.position.y)
 var tree_edge:Dictionary=primary("pine_east_mid")
 var edge_y:float=float(tree_edge["base_depth"])/1448.0*3072.0
 game.world.update_foreground_depth(Vector2(2040,edge_y-9))
 check("On arka gecis yumusaklasir",(tree_edge["art"] as Polygon2D).color.a>0.35 and (tree_edge["art"] as Polygon2D).color.a<0.65)
 game.world.update_foreground_depth(Vector2(2040,edge_y+1))
 check("On tarafta ortme izi kalmaz",(tree_edge["art"] as Polygon2D).color.a<0.001)
 # Every moving sort pivot must preserve the exact source-pixel position.
 var stable:bool=true
 for source_x in [60,120,240,400,737,773,900,1020]:
  source_hero(Vector2(source_x,700))
  for entry in game.world.foreground_records:
   var layer:Node2D=entry["layer"];var art:Polygon2D=entry["art"]
   for i in art.polygon.size():
    var expected:Vector2=(layer.position+art.position+art.polygon[i])/game.world.WORLD_SIZE*game.world.map_texture.get_size()
    stable=stable and expected.distance_to(art.uv[i])<0.05
 check("Derinlik degisince harita pikselleri yuzmez",stable)
 check("Kemer sutunlari ve koprusu ayri ortulur",object_named("west_arch_left")["foregrounds"].size()==2 and object_named("west_arch_right")["foregrounds"].size()==1)
 var trunks:int=0
 for entry in game.world.obstacle_records:
  if entry["kind"]=="tree":trunks+=1
 check("Gorunen agac govdeleri tamamlandi",trunks==30)
 for known in [["pine_east_mid",Vector2(1020,750)],["pine_west_bottom",Vector2(34,1356)],["pine_south_west",Vector2(111,1401)]]:
  var object:Dictionary=object_named(known[0]);var point:Vector2=game.world.map_point(known[1])
  check("Resimdeki kok fizikte katidir "+known[0],is_inside(point,object["body"]))
  check("Agac ortmesi kokun on cizgisindedir "+known[0],primary(known[0])["base_depth"]>known[1].y and primary(known[0])["base_depth"]<known[1].y+12)
 var tree:Dictionary=primary("pine_east_mid")
 var cover:=PackedVector2Array()
 for q in tree["outline"]:cover.append(Vector2(q[0],q[1]))
 check("Fotograftaki mavi dallarin arkasi ortulur",Geometry2D.is_point_in_polygon(Vector2(1003,690),cover))
 var courtyard:Dictionary=primary("courtyard_east_pillar")
 var courtyard_cover:=PackedVector2Array()
 for q in courtyard["outline"]:courtyard_cover.append(Vector2(q[0],q[1]))
 check("Avlu sutununun eksik sol yuzu tamamlandi",Geometry2D.is_point_in_polygon(Vector2(997,803),courtyard_cover))
 check("Avlu duvari iki sutun arasinda devam eder",is_inside(game.world.map_point(Vector2(972,837)),object_named("courtyard_back_join")["body"]))
 # A real approach to the corrected trunk must stop before entering it.
 game.select_character(3);source_hero(Vector2(970,750));game.hero.test_direction=Vector2.RIGHT
 var crossed:bool=false;var collided:bool=false
 var trunk:Dictionary=object_named("pine_east_mid")
 for frame in range(100):
  await wait_frames(1)
  crossed=crossed or is_inside(game.hero.position+Vector2(0,-7),trunk["body"])
  for i in game.hero.get_slide_collision_count():collided=collided or game.hero.get_slide_collision(i).get_collider()==trunk["body"]
 check("Duzeltilen govdenin icinden yurunmez",not crossed and collided)
 game.hero.test_direction=Vector2.ZERO;await wait_frames(12)
 check("Govyeye dayaninca yerinde yurumez",game.hero.actual_velocity.length()<1 and game.hero.animated_frame%4==0)
 for index in range(8):
  game.select_character(index)
  check("Mipmapli karakter kenari "+str(index),game.hero.body_sprite.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
  check("Mipmapli atis kenari "+str(index),game.hero.attack_sprite.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
  check("Atis ve can degerleri gecerli "+str(index),game.hero.profile["damage"]>0 and game.hero.max_health>=85)
 check("Buyucu bilek geometrisi korundu",game.hero.wizard_rig.COLUMNS==16 and game.hero.wizard_rig.ROWS==18)
 var report={"engine":Engine.get_version_info()["string"],"checks":checks,"failures":failures,"passed":checks.size()-failures.size(),"total":checks.size(),"solid_objects":game.world.obstacle_records.size(),"foreground_silhouettes":game.world.foreground_count,"trunks":trunks}
 var file:=FileAccess.open("user://version_0052_validation.json",FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(report,"  "))
 print("VERSION_0052_TEST ",checks.size()-failures.size(),"/",checks.size()," failures=",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
