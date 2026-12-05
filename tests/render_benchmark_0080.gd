extends SceneTree
var game:Node
var frame:int=0
var times:Array=[]
var calls:Array=[]
var previous_usec:int=0
var finishing:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.interface.set_open(false)
 game.quality.mode=1;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.hero.set_physics_process(false);game.combat.auto_enabled=false;game.pickups.set_physics_process(false)
 game.hero.position=Vector2(1152,1628);game.hero.invulnerability=10000;game.hero.current_health=game.hero.max_health
 var dir=game.combat.director;dir.spawning=false;dir.mini_boss_spawned=true;dir.boss_spawned=true
 for e in dir.enemies:e.deactivate()
 var added:int=0
 for e in dir.enemies:
  if added>=36:break
  e.spawn(game.hero.position+Vector2((added%6-3)*34,(added/6-3)*40));e.state="chase";e.health=50000;e.max_health=100000
  if e.has_method("set_art_opacity"):e.set_art_opacity(1.)
  else:e.hit_material.set_shader_parameter("opacity",1.)
  added+=1
 dir.alive_count=added
 previous_usec=Time.get_ticks_usec()
func _process(_delta:float)->bool:
 if finishing or not is_instance_valid(game):return false
 frame+=1
 var now:int=Time.get_ticks_usec()
 if frame>90:times.append(float(now-previous_usec)/1000.);calls.append(float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
 previous_usec=now
 if frame>=330:finishing=true;finish.call_deferred()
 return false
func finish()->void:
 times.sort();calls.sort()
 var data={"version":ProjectSettings.get_setting("application/config/version"),"controlled_stress":true,"enemies":36,"software_opengl":true,"fixed_simulation_fps":60,"sample_frames":times.size(),"frame_wall_median_ms":times[times.size()/2],"frame_wall_p95_ms":times[int(times.size()*.95)],"draw_calls_median":calls[calls.size()/2]}
 var path:String=OS.get_environment("RENDER_BENCHMARK_OUT")
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "));file.close();print(JSON.stringify(data))
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path.get_basename()+".png")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
