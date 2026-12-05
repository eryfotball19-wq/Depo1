extends SceneTree
var game:Node
var clock:float=0.
var age:float=0.
var segment:int=-1
var done:bool=false
var title:Label
var saved:Dictionary={}
var current_target:Node
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.set_process(false);game.interface.root.hide()
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 var layer:=CanvasLayer.new();root.add_child(layer)
 title=game.interface.make_label("",25,Color("f7e3b2"),true);title.position=Vector2(24,75);title.size=Vector2(672,90);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(title)
 var tag:Label=game.interface.make_label("Kontrollü silah / efekt testi\nHedef canı yükseltildi · kahraman hasarı normal",15,Color("d7e6dc"));tag.position=Vector2(24,1180);tag.size=Vector2(672,70);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(tag)
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;age+=delta
 var next:int=int(clock/3.)
 if next>=8:done=true;finish.call_deferred();return false
 if next!=segment:
  segment=next;age=0.;game.interface.set_open(true);game.select_character(segment);game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.camera.zoom=Vector2.ONE*1.05;game.hero.reset_physics_interpolation()
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.combat.clear_transients()
  for e in game.combat.targets:
   if e.kind=="thorn_brute":
    e.spawn(game.hero.position+Vector2(180,50));e.state="chase";e.set_art_opacity(1.);e.health=100000;e.max_health=100000;current_target=e;break
  game.combat.director.rebuild_impact_grid();game.combat.auto_enabled=true
  title.text="0.0.8.1 · SİLAH VE EFEKTLER\n"+str(game.catalog[segment]["name"])
 if is_instance_valid(current_target):
  current_target.flash_age+=delta;current_target.slow_timer=maxf(0.,current_target.slow_timer-delta);current_target.update_art(delta)
 game.hero.test_direction=Vector2.RIGHT if age<.45 else (Vector2.LEFT if age<.9 else Vector2.ZERO)
 if age>1.7 and not saved.has(segment):saved[segment]=true;save_shot.call_deferred(segment)
 return false
func save_shot(index:int)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MOTION_DIR").path_join("fx_%d.png"%index))
func finish()->void:
 var f=FileAccess.open("res://docs/effects_review_0081.json",FileAccess.WRITE);f.store_string(JSON.stringify({"version":"0.0.8.1","seconds":clock,"controlled_test":true,"high_target_health":true,"normal_hero_damage":true,"android_device_tested":false},"  "));f.close()
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
