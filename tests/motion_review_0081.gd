extends SceneTree
var game:Node
var clock:float=0.
var segment:int=-1
var age:float=0.
var saved:Dictionary={}
var done:bool=false
var target_spawned:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.quality.show_metrics=false;game.quality.mode=2;game.quality.apply_settings();Engine.max_fps=0
 game.set_process(false);game.interface.root.hide()
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;age+=delta
 var next:int=int(clock/6.)
 if next>=8 or clock>=float(OS.get_environment("MOTION_SECONDS") if not OS.get_environment("MOTION_SECONDS").is_empty() else "48"):done=true;finish.call_deferred();return false
 if next!=segment:
  segment=next;age=0.;game.interface.set_open(true);game.select_character(segment);game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation();game.hero.test_input_enabled=true;game.camera.zoom=Vector2.ONE*1.8
  game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.combat.clear_transients()
  target_spawned=false
 if age<.9:game.hero.test_direction=Vector2.RIGHT
 elif age<1.8:game.hero.test_direction=Vector2.LEFT
 elif age<2.7:game.hero.test_direction=Vector2.DOWN
 elif age<3.6:game.hero.test_direction=Vector2.UP
 elif age<4.1:game.hero.test_direction=Vector2.ZERO
 else:
  if not target_spawned:
   for e in game.combat.targets:
    if e.kind=="thorn_brute":
     e.spawn(game.hero.position+Vector2(320,0));e.state="chase";e.set_art_opacity(1.);e.health=100000;e.max_health=100000;e.sprite.hide();e.shadow.hide();e.status.hide();break
   target_spawned=true;game.combat.director.rebuild_impact_grid()
  game.combat.auto_enabled=true;game.hero.test_direction=Vector2.RIGHT if age<4.9 else Vector2.LEFT
 for entry in [["run",.65],["turn",1.0],["front",2.4],["back",3.3],["weapon",4.65]]:
  if age>float(entry[1]):shot(str(segment)+"_"+str(entry[0]))
 return false
func shot(key:String)->void:
 if saved.has(key) or DisplayServer.get_name()=="headless":return
 saved[key]=true;save_shot.call_deferred(key)
func save_shot(key:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MOTION_DIR").path_join(key+".png"))
func finish()->void:
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
