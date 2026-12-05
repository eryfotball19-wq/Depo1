extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.interface.set_open(true);game.select_character(0);game.start_chapter(1);game.interface.root.hide()
 var evidence:Array=[]
 for character in 8:
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for enemy in game.combat.targets:enemy.deactivate()
  game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.invulnerability=100000.
  var target=game.combat.targets[80]
  for offset:Vector2 in [Vector2(70,35),Vector2(70,55),Vector2(-70,35),Vector2(-70,-55)]:
   game.hero.cancel_attack();game.hero.attack_cooldown=0.;game.hero.aim_hold=0.;game.hero.ranged_rig.reset()
   target.spawn(game.hero.global_position+offset);target.state="chase";target.health=10000000.;target.max_health=10000000.
   var views:Dictionary={};var shots:int=game.combat.released_projectiles
   for frame in 145:
    game.combat.director.rebuild_impact_grid();await physics_frame;await process_frame
    if frame>10:views[game.hero.ranged_rig.aim_row*2+int(game.hero.ranged_rig.aim_mirrored)]=true
   var released:int=game.combat.released_projectiles-shots
   check("stationary target does not alternate body views "+str(character)+" "+str(offset),views.size()==1 and released>=2)
   evidence.append({"character":character,"offset":[offset.x,offset.y],"views":views.keys(),"shots":released})
  # A real target reversal must still rotate the body; the fix cannot freeze it.
  target.global_position=game.hero.global_position+Vector2(0,230)
  for frame in 70:game.combat.director.rebuild_impact_grid();await physics_frame;await process_frame
  check("real target turn remains responsive "+str(character),game.hero.ranged_rig.aim_row==0)
 var file=FileAccess.open("res://docs/body_aim_0095.json",FileAccess.WRITE);file.store_string(JSON.stringify({"version":"0.0.9.5","checks":checks,"failures":failures,"passed":failures.is_empty(),"evidence":evidence,"android_tested":false},"  "));file.close()
 print("BODY_AIM0095 ",checks.size()," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
