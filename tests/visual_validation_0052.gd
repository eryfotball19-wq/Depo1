extends SceneTree
# Raster regression: compare the visible hero with the same pose and foreground hidden.
# Runs with a real rendering driver; --headless does not validate pixels.
var game:Node2D
var checks:Array=[]
var failures:Array=[]
var measurements:Array=[]
const CASES=[
 ["Kuzey_Duvar_Onu",Vector2(773,193),true],
 ["Kose_Duvar_Onu",Vector2(882,384),true],
 ["Guney_Duvar_Onu",Vector2(780,1380),true],
 ["Varil_Onu",Vector2(958,396),true],
 ["Duvar_Arkasi",Vector2(737,122),false],
 ["Agac_Arkasi",Vector2(1003,690),false],
 ["Avlu_Duvari_Arkasi",Vector2(997,803),false]]
func _initialize()->void:call_deferred("run")
func check(label:String,condition:bool)->void:
 checks.append({"name":label,"passed":condition})
 if not condition:failures.append(label);push_error(label)
func screen()->Image:
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()
func settle()->void:
 # Wait physics ticks too: 60 FPS rendering must not sample interpolated teleports.
 for i in range(5):await physics_frame
 await process_frame
 await RenderingServer.frame_post_draw
func foreground_visible(show:bool)->void:
 for node in game.world.get_children():
  if str(node.name).begins_with("Foreground_"):node.visible=show
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.select_character(3);game.interface.set_open(false);game.interface.hint.hide()
 game.combat.director.set_physics_process(false);game.combat.auto_enabled=false;game.combat.set_physics_process(false)
 for target in game.combat.targets:target.paused=true
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 game.hero.frozen=true;game.ready_for_play=false
 game.camera.position_smoothing_enabled=false
 var out:String=OS.get_environment("GAME_0052_PREVIEW")
 for sample in CASES:
  game.hero.position=game.world.map_point(sample[1]);game.hero.velocity=Vector2.ZERO
  game.hero.reset_physics_interpolation();game.camera.position=Vector2.ZERO;game.camera.reset_smoothing()
  foreground_visible(true);game.hero.show();await settle()
  var covered:Image=await screen()
  var screen_foot:Vector2=root.get_canvas_transform()*game.hero.global_position
  foreground_visible(false);await settle()
  var clear:Image=await screen()
  game.hero.hide();foreground_visible(true);await settle()
  var ground:Image=await screen()
  game.hero.show()
  var region:=Rect2i(int(screen_foot.x)-64,int(screen_foot.y)-106,128,122).intersection(Rect2i(Vector2i.ZERO,covered.get_size()))
  var retention:Array[float]=[];var changed:int=0
  for y in range(region.position.y,region.end.y):
   for x in range(region.position.x,region.end.x):
    var reference:Vector3=Vector3(clear.get_pixel(x,y).r,clear.get_pixel(x,y).g,clear.get_pixel(x,y).b)
    var backdrop:Vector3=Vector3(ground.get_pixel(x,y).r,ground.get_pixel(x,y).g,ground.get_pixel(x,y).b)
    var actual:Vector3=Vector3(covered.get_pixel(x,y).r,covered.get_pixel(x,y).g,covered.get_pixel(x,y).b)
    var contrast:float=reference.distance_to(backdrop)
    if contrast<0.13:continue
    retention.append(clampf(actual.distance_to(backdrop)/contrast,0,1.3))
    if actual.distance_to(reference)>0.07:changed+=1
  retention.sort()
  var median:float=retention[retention.size()/2] if not retention.is_empty() else 0.0
  var changed_ratio:float=float(changed)/maxi(1,retention.size())
  check("Gorunur karakter pikselleri "+sample[0],retention.size()>350)
  if sample[2]:
   check("Onunde duran karakter kesilmez "+sample[0],changed_ratio<0.04 and median>0.97)
  else:
   check("Arkada dogru ortulme ve okunurluk "+sample[0],median>0.42 and median<0.90)
  measurements.append({"case":sample[0],"source_foot":[game.hero.position.x/game.world.WORLD_SIZE.x*1086,game.hero.position.y/game.world.WORLD_SIZE.y*1448],"pixels":retention.size(),"median_visibility":median,"changed_fraction":changed_ratio})
  covered.save_png(out.path_join("0.0.5.2_"+sample[0]+".png"))
 var report={"engine":Engine.get_version_info()["string"],"checks":checks,"failures":failures,"measurements":measurements,"passed":checks.size()-failures.size(),"total":checks.size()}
 var file:=FileAccess.open(out.path_join("visual_validation_0052.json"),FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(report,"  "))
 print("VISUAL_0052_TEST ",checks.size()-failures.size(),"/",checks.size()," failures=",failures)
 print("PIXEL_MEASUREMENTS ",JSON.stringify(measurements))
 await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
