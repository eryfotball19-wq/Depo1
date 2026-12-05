extends SceneTree
var game:Node
var timings:Array[float]=[]
var step:int=0
var population:int=32
var projectiles:int=48
var snapshot_path:String
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.select_character(1);game.reset_run();game.interface.set_open(false)
 if game.get("quality")!=null:game.quality.mode=2;game.quality.apply_settings()
 Engine.max_fps=0
 game.set_physics_process(false);game.hero.set_physics_process(false)
 game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 game.combat.auto_enabled=false;game.hero.invulnerability=10000
 if not OS.get_environment("BENCH_POPULATION").is_empty():population=int(OS.get_environment("BENCH_POPULATION"))
 reset_load()
func reset_load()->void:
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.clear_transients();game.combat.director.spawning=false
 game.hero.position=Vector2(1152,1628);game.hero.current_health=game.hero.max_health
 for i in mini(population,game.combat.targets.size()):
  var kind:String="thorn_brute" if i%8==7 else ("thorn_wolf" if i%2==1 else "moss_slime")
  var enemy:Node2D
  for candidate in game.combat.targets:
   if not candidate.enabled and candidate.kind==kind:enemy=candidate;break
  if enemy==null:continue
  var angle:float=i*TAU/population
  enemy.spawn(game.hero.position+Vector2(cos(angle),sin(angle))*(240.0+(i%3)*65.0))
  enemy.state="chase";enemy.health=100000;enemy.max_health=100000;enemy.stats["speed"]=35.0;enemy.hit_material.set_shader_parameter("opacity",1.0)
 game.combat.director.alive_count=population
 if game.combat.director.has_method("rebuild_impact_grid"):game.combat.director.rebuild_impact_grid()
func replenish()->void:
 while game.combat.live_projectiles()<projectiles:
  var slot=game.combat.allocate_projectile()
  if slot.is_empty():break
  var direction:=Vector2.RIGHT.rotated(float(step+game.combat.live_projectiles())*.17)
  slot["pos"]=game.hero.position+Vector2(0,-52);slot["prev"]=slot["pos"];slot["direction"]=direction
  slot["speed"]=610.0;slot["range"]=590.0;slot["distance"]=0.0;slot["kind"]="ice";slot["color"]=Color(.24,.8,1)
  slot["critical"]=false;slot["base_damage"]=1.0;slot["damage"]=1.0;slot["age"]=0.;slot["life"]=2.0
  slot["radius"]=8.0;slot["hits"].clear();slot["remaining"]=1;slot["phase"]="out";slot["hit_count"]=0
  slot["stats"]=game.hero.combat_stats.duplicate();slot["stats"]["area_radius"]=0;slot["stats"]["chain"]=0
  slot["homing_target"]=null
  if slot.has("trail"):slot["trail"]=PackedVector2Array([slot["pos"]])
func _physics_process(_delta:float)->bool:
 if not is_instance_valid(game) or not game.ready_for_play:return false
 if step>0 and step%180==0:reset_load()
 replenish()
 var begin:int=Time.get_ticks_usec()
 game.combat.director._physics_process(1.0/60.0)
 game.combat._physics_process(1.0/60.0)
 var elapsed:float=float(Time.get_ticks_usec()-begin)/1000.0
 if step>=60:timings.append(elapsed)
 step+=1
 if step>=660:finish()
 return false
func finish()->void:
 timings.sort()
 var sum:float=0
 for value in timings:sum+=value
 var result={"population":population,"projectiles":projectiles,"frames":timings.size(),"mean_cpu_ms":sum/timings.size(),"p50_cpu_ms":timings[timings.size()/2],"p95_cpu_ms":timings[int(timings.size()*.95)],"headless":DisplayServer.get_name()=="headless","version":ProjectSettings.get_setting("application/config/version")}
 print("BENCHMARK ",JSON.stringify(result))
 var output:String=OS.get_environment("BENCH_OUTPUT")
 if not output.is_empty():
  var file=FileAccess.open(output,FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 quit()
