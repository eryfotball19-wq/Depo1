extends SceneTree
var game:Node
var results:Array=[]
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);Engine.max_fps=0
 game.set_physics_process(false);game.hero.set_physics_process(false);game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);game.combat.auto_enabled=false
 await physics_frame
 var dir=game.combat.director
 for count in [12,72]:
  for e in dir.enemies:e.deactivate()
  dir.spawning=false;dir.boss_spawned=true;dir.mini_boss_spawned=true;dir.elapsed=0;dir.grid_clock=0.;dir.buckets.clear();dir.impact_buckets.clear()
  var start_counts:Array=[dir.flow.rebuild_count,dir.heavy_flow.rebuild_count,dir.boss_flow.rebuild_count]
  for i in count:
   var kind:String="thorn_brute" if count==72 and i%6==5 else ("thorn_wolf" if i%2==1 else "moss_slime")
   for e in dir.enemies:
    if e.kind==kind and not e.enabled:
     e.spawn(Vector2(1152,1628)+Vector2.RIGHT.rotated(i*TAU/count)*(240.+i%4*30.));e.state="chase";e.health=100000.;e.max_health=100000.;break
  dir.alive_count=count;var times:Array=[]
  for tick in 900:
   game.hero.position=Vector2(1152,1628)+Vector2.RIGHT.rotated(tick*TAU/600.)*230.
   game.hero.invulnerability=10000.;game.hero.current_health=game.hero.max_health
   var before:int=Time.get_ticks_usec();dir._physics_process(1./60.);var elapsed:float=float(Time.get_ticks_usec()-before)/1000.
   if tick>=60:times.append(elapsed)
  times.sort()
  results.append({"enemies":count,"median_cpu_ms":times[times.size()/2],"p95_cpu_ms":times[int(times.size()*.95)],"samples":times.size(),"flow_rebuilds":[dir.flow.rebuild_count-start_counts[0],dir.heavy_flow.rebuild_count-start_counts[1],dir.boss_flow.rebuild_count-start_counts[2]]});print(JSON.stringify(results.back()))
 var report={"engine":Engine.get_version_info().string,"version":ProjectSettings.get_setting("application/config/version"),"headless":true,"sim_step":1./60.,"moving_player":true,"results":results}
 var file=FileAccess.open(OS.get_environment("MOVING_OUT"),FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit()
