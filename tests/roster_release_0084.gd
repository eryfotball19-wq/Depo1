extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var origin_errors:Array=[]
var direction_errors:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func observe(_index:int,direction:Vector2)->void:
 if game.combat.active_projectiles.is_empty():return
 var item:Dictionary=game.combat.active_projectiles.back()
 origin_errors.append((item.pos as Vector2).distance_to(game.hero.last_release_origin))
 direction_errors.append((item.direction as Vector2).distance_to(direction))
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.hero.attack_released.connect(observe)
 for index in 8:
  game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
  game.hero.apply_build({},{});game.hero.position=Vector2(1152,1628)
  game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.DOWN*.2
  game.hero.invulnerability=100000.;game.combat.auto_enabled=false
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.combat.clear_transients();origin_errors.clear();direction_errors.clear()
  var target=game.combat.targets[80]
  target.spawn(game.hero.position+Vector2(200,15));target.state="chase";target.health=100000.;target.max_health=100000.;target.set_art_opacity(1.)
  game.combat.director.rebuild_impact_grid()
  var before:int=game.combat.total_hits
  game.combat.auto_enabled=true;await frames(105)
  check("registered actor available "+str(index),game.hero.ranged_rig.supported())
  check("actual shots and hits while moving "+str(index),not origin_errors.is_empty() and game.combat.total_hits>before)
  var error:float=0.
  for value in origin_errors:error=maxf(error,float(value))
  check("emission equals committed socket "+str(index),error<.01)
  error=0.
  for value in direction_errors:error=maxf(error,float(value))
  check("emission equals committed direction "+str(index),error<.0001)
 var report:Dictionary={"version":"0.0.8.4","engine":Engine.get_version_info().string,"checks":checks,"failures":failures,"passed":checks.size()-failures.size(),"total":checks.size(),"aesthetic_approval":false}
 var f=FileAccess.open("res://docs/roster_release_0084.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("ROSTER_RELEASE_0084 ",report.passed,"/",report.total," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
