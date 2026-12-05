extends SceneTree
var game:Node
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 print(label,": ",ok)
 if not ok:failures.append(label)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 Engine.max_fps=0;game.reset_run();game.interface.set_open(false)
 game.combat.auto_enabled=false;game.hero.invulnerability=10000
 game.hero.set_physics_process(false);game.combat.set_physics_process(false)
 var director=game.combat.director
 var maxima:Array[int]=[0,0,0]
 # Isolated population stress: attacks are disabled, not a normal gameplay recording.
 for i in 6480:
  await physics_frame
  var w:int=mini(2,int(director.elapsed/35))
  if not director.boss_spawned:maxima[w]=maxi(maxima[w],director.alive_count)
  if i%60==0:
   check_finite()
 check("wave1_reaches_36",maxima[0]==36)
 check("wave2_reaches_54",maxima[1]==54)
 check("wave3_reaches_72",maxima[2]==72)
 check("boss_slot_available_at_saturation",director.boss_spawned and is_instance_valid(director.boss))
 check("pool_stays_96",director.enemies.size()==96)
 var data={"seconds":director.elapsed,"maxima":maxima,"failures":failures,"passed":failures.is_empty(),"isolated_stress_invulnerability":true}
 var file=FileAccess.open("res://docs/population_0074.json",FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "));file.close()
 game.ready_for_play=false;director.set_physics_process(false);await game.combat.audio.drain()
 game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
func check_finite()->void:
 for enemy in game.combat.targets:
  if enemy.enabled and (not enemy.position.is_finite() or not enemy.velocity.is_finite()):
   if "non_finite_motion" not in failures:failures.append("non_finite_motion")
