extends SceneTree
## Reproducible fixed-step scenario, identical file for original and updated project.
var game:Node
var sample:int=0
var scenario:int=0
var cpu_director:Array=[]
var cpu_combat:Array=[]
var frame_times:Array=[]
var draw_calls:Array=[]
var results:Array=[]
var last_usec:int=0
var finishing:bool=false
const COUNTS=[12,36,72]
const WARMUP=90
const SAMPLES=240
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(true);game.select_character(4);game.reset_run();game.interface.set_open(false)
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.set_physics_process(false);game.hero.set_physics_process(false);game.pickups.set_physics_process(false)
 game.combat.director.set_physics_process(false);game.combat.set_physics_process(false)
 game.camera.position_smoothing_enabled=false;game.camera.zoom=Vector2.ONE*.8
 prepare()
func prepare()->void:
 sample=0;cpu_director.clear();cpu_combat.clear();frame_times.clear();draw_calls.clear()
 game.hero.position=Vector2(1152,1628);game.hero.current_health=game.hero.max_health;game.hero.invulnerability=100000.
 game.combat.clear_transients();game.hero.cancel_attack();game.hero.attack_cooldown=0.
 var dir=game.combat.director
 dir.spawning=false;dir.mini_boss_spawned=true;dir.boss_spawned=true;dir.elapsed=0.;dir.grid_clock=0.
 dir.buckets.clear();dir.impact_buckets.clear()
 for e in dir.enemies:e.deactivate()
 for i in COUNTS[scenario]:
  var kind:String="thorn_brute" if i%6==5 else ("thorn_wolf" if i%2==1 else "moss_slime")
  for e in dir.enemies:
   if e.kind==kind and not e.enabled:
    var at:Vector2=game.hero.position+Vector2.RIGHT.rotated(i*TAU/float(COUNTS[scenario]))*(180.+float(i%3)*60.)
    e.spawn(at);e.state="chase";e.health=100000.;e.max_health=100000.;e.set_art_opacity(1.);break
 dir.alive_count=COUNTS[scenario];dir.rebuild_grid();dir.rebuild_impact_grid()
 last_usec=Time.get_ticks_usec()
func _physics_process(_delta:float)->bool:
 if finishing or not is_instance_valid(game):return false
 var delta:float=1./60.
 game.hero.invulnerability=100000.
 # Same normal attack state machine as gameplay; only movement and health are controlled.
 game.hero._physics_process(delta)
 var a:int=Time.get_ticks_usec()
 game.combat.director._physics_process(delta)
 var b:int=Time.get_ticks_usec()
 game.combat._physics_process(delta)
 var c:int=Time.get_ticks_usec()
 if sample>=WARMUP:
  cpu_director.append(float(b-a)/1000.);cpu_combat.append(float(c-b)/1000.)
 return false
func _process(_delta:float)->bool:
 if finishing or not is_instance_valid(game):return false
 var now:int=Time.get_ticks_usec()
 if sample>=WARMUP:
  frame_times.append(float(now-last_usec)/1000.)
  draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 last_usec=now;sample+=1
 if sample>=WARMUP+SAMPLES:
  results.append({"enemies":COUNTS[scenario],"director_cpu":stats(cpu_director),"combat_cpu":stats(cpu_combat),"wall_frame":stats(frame_times),"draw_calls":stats(draw_calls),"sight_tests":game.combat.sight_tests,"separation_checks":game.combat.director.separation_checks})
  print("SCENARIO ",JSON.stringify(results.back()))
  scenario+=1
  if scenario==COUNTS.size():finishing=true;finish.call_deferred()
  else:prepare()
 return false
func stats(values:Array)->Dictionary:
 if values.is_empty():return {}
 var sorted:Array=values.duplicate();sorted.sort()
 return {"median":sorted[sorted.size()/2],"p95":sorted[int(sorted.size()*.95)],"samples":sorted.size()}
func finish()->void:
 var report:Dictionary={"version":ProjectSettings.get_setting("application/config/version"),"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"fixed_step":true,"warmup_frames":WARMUP,"sample_frames":SAMPLES,"quality":"balanced","resolution":[720,1280],"controlled_health":true,"android":false,"scenarios":results}
 var f=FileAccess.open(OS.get_environment("PROBE_OUT"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("PROBE_OUT").get_basename()+".png")
 if game.combat.director.has_method("profile_report"):print("PROFILE ",JSON.stringify(game.combat.director.profile_report()))
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit()
