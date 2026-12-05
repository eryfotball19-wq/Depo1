extends SceneTree
var game:Node
var frame:int=0
var scenario:int=0
var previous:int=0
var samples:Array=[]
var results:Array=[]
var done:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.interface.set_open(false)
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.set_physics_process(false);game.hero.set_physics_process(false);game.hero.hide();game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 game.combat.director.hide();game.pickups.hide();game.interface.root.hide();game.quality.ambience.set_process(false);game.quality.ambience.hide();game.world.hide();game.camera.position_smoothing_enabled=false
 game.camera.reset_smoothing();game.combat.visible_world=Rect2(-10000,-10000,20000,20000)
 game.combat.active_projectiles.clear();game.combat.core.hide();game.combat.glow.hide();game.combat.numbers.hide()
 for i in 96:
  var at:Vector2=game.hero.position+Vector2((i%8-3.5)*85.,(i/8-5.5)*80.)
  game.combat.active_projectiles.append({"active":true,"kind":"fire","pos":at,"prev":at,"direction":Vector2.RIGHT,"age":.5,"birth_frame":-1})
 previous=Time.get_ticks_usec()
func _process(_delta:float)->bool:
 if not is_instance_valid(game) or done:return false
 game.combat.elapsed+=1./60.
 frame+=1
 var now:int=Time.get_ticks_usec()
 if frame>30:samples.append(float(now-previous)/1000.)
 previous=now
 if frame==111:
  samples.sort();results.append({"energy":scenario==0,"median_ms":samples[40],"p95_ms":samples[76],"max_ms":samples.back()})
  print(JSON.stringify(results.back()))
  if scenario==0:
   scenario=1;frame=0;samples.clear();game.combat.energy_art.hide();game.combat.energy_art.set_process(false)
  else:done=true;finish.call_deferred()
 return false
func finish()->void:
 var report={"engine":Engine.get_version_info().string,"adapter":RenderingServer.get_video_adapter_name(),"resolution":root.size,"android":false,"controlled":true,"projectiles":96,"warmup":30,"samples":81,"results":results}
 var out=FileAccess.open(OS.get_environment("PROBE_OUT"),FileAccess.WRITE);out.store_string(JSON.stringify(report,"  "));out.close()
 game.queue_free();await process_frame;quit()
