extends SceneTree
var game:Node
var frame:int=0
var scenario:int=-1
var times:Array=[]
var calls:Array=[]
var previous_usec:int=0
var results:Array=[]
var finishing:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.interface.set_open(false)
 game.quality.mode=1;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.interface.set_open(true);game.select_character(4);game.interface.set_open(false);game.combat.auto_enabled=true;game.pickups.set_physics_process(false)
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.position=Vector2(1152,1628);game.hero.invulnerability=10000;game.hero.current_health=game.hero.max_health
 game.camera.position_smoothing_enabled=false;game.camera.zoom=Vector2.ONE*.8
 prepare(0)
func prepare(index:int)->void:
 scenario=index;frame=0;times.clear();calls.clear()
 var dir=game.combat.director;dir.spawning=false;dir.mini_boss_spawned=true;dir.boss_spawned=true
 for e in dir.enemies:e.deactivate()
 var added:int=0
 for e in dir.enemies:
  if added>=[12,36,72][scenario]:break
  e.spawn(game.hero.position+Vector2((added%9-4)*44,(added/9-4)*44));e.state="chase";e.health=50000;e.max_health=100000;e.set_art_opacity(1.);added+=1
 dir.alive_count=added;previous_usec=Time.get_ticks_usec()
func _process(_delta:float)->bool:
 if finishing or not is_instance_valid(game):return false
 frame+=1
 var now:int=Time.get_ticks_usec()
 if frame>60:times.append(float(now-previous_usec)/1000.);calls.append(float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
 previous_usec=now
 if frame>=180:
  times.sort();calls.sort()
  results.append({"enemies":[12,36,72][scenario],"median_ms":times[times.size()/2],"p95_ms":times[int(times.size()*.95)],"draw_calls":calls[calls.size()/2]})
  if scenario==2:finishing=true;finish.call_deferred()
  else:prepare(scenario+1)
 return false
func finish()->void:
 var data={"version":ProjectSettings.get_setting("application/config/version"),"engine":Engine.get_version_info()["string"],"controlled_combat_stress":true,"software_opengl":true,"samples_per_scenario":120,"fixed_fps":60,"scenarios":results}
 var file=FileAccess.open(OS.get_environment("RENDER_BENCHMARK_OUT"),FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "));file.close();print(JSON.stringify(data))
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("RENDER_BENCHMARK_OUT").get_basename()+".png")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
