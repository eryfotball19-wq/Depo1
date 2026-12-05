extends SceneTree
var game:Node
var report:Dictionary={}
func _initialize()->void:call_deferred("run")
func percentile(values:Array,p:float)->float:
 var copy:Array=values.duplicate();copy.sort();return float(copy[mini(copy.size()-1,int(copy.size()*p))])
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);game.hero.set_physics_process(false);game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);Engine.max_fps=0
 await physics_frame;await process_frame
 var dir=game.combat.director
 var hashes:Array=[];var flow_times:Array=[]
 for clearance in [26.,38.,48.]:
  var flow=load("res://scripts/flow_field.gd").new();flow.build(game.world,clearance)
  for target in [Vector2(1152,1628),Vector2(900,1300),Vector2(1400,1900),Vector2(600,900),Vector2(1600,2200)]:
   flow.clock=0;flow.update(.2,target);hashes.append(str(flow.distance).sha256_text())
  for trial in 180:
   flow.clock=0
   var start:int=Time.get_ticks_usec();flow.update(.2,Vector2(1000 if trial%2==0 else 1300,1550));flow_times.append(float(Time.get_ticks_usec()-start)/1000.)
 var scenarios:Array=[]
 for count in [36,72]:
  for e in dir.enemies:e.deactivate()
  dir.alive_count=0;dir.spawning=false;dir.boss_spawned=true;dir.mini_boss_spawned=true;dir.elapsed=0
  var added:int=0
  for e in dir.enemies:
   if added>=count:break
   e.spawn(Vector2(1050+(added%9)*24,1470+(added/9)*25));e.state="chase";e.health=100000;e.max_health=100000;added+=1
  dir.alive_count=added;game.hero.current_health=game.hero.max_health;game.hero.invulnerability=10000;game.hero.position=Vector2(1152,1628)
  var times:Array=[];var checks_before:int=dir.separation_checks
  for tick in 720:
   if tick%60==0:game.hero.position=Vector2(1152,1628)+Vector2.RIGHT.rotated(float(tick/60)*PI*.5)*90.
   var start:int=Time.get_ticks_usec();dir._physics_process(1./60.);times.append(float(Time.get_ticks_usec()-start)/1000.)
  scenarios.append({"enemies":count,"director_median_ms":percentile(times,.5),"director_p95_ms":percentile(times,.95),"separation_checks":dir.separation_checks-checks_before})
 var material_ids:Dictionary={};var frame_ids:Dictionary={}
 for e in dir.enemies:
  material_ids[e.hit_material.get_instance_id()]=true
  for f in e.frames:frame_ids[f.get_instance_id()]=true
 report={"version":ProjectSettings.get_setting("application/config/version"),"headless_cpu_only":true,"flow_median_ms":percentile(flow_times,.5),"flow_p95_ms":percentile(flow_times,.95),"navigation_hashes":hashes,"scenarios":scenarios,"monster_materials":material_ids.size(),"monster_frame_resources":frame_ids.size(),"normal_gameplay":false}
 var output:String=OS.get_environment("BENCHMARK_OUT")
 if output.is_empty():output="res://docs/crowd_benchmark_0080.json"
 var f=FileAccess.open(output,FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print(JSON.stringify(report))
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit()
