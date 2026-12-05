extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var release_checks:Array=[]
func _initialize()->void:call_deferred("run")
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"pass":ok})
 if not ok:failures.append(label);push_error(label)
func on_release(_index:int,_direction:Vector2)->void:
 if not game.hero.ranged_rig.supported():return
 var rig=game.hero.ranged_rig
 release_checks.append(game.hero.attack_frame_index%4==2 and rig.upper.texture==game.hero.attack_frames[game.hero.attack_frame_index] and game.hero.last_release_origin.distance_to(rig.muzzle())<.01)
func clean(index:int)->void:
 game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
 game.hero.apply_build({},{});game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.clear_transients()
func actor(at:Vector2)->Node2D:
 for enemy in game.combat.targets:
  if not enemy.enabled:
   enemy.spawn(at);enemy.state="chase";enemy.health=100000;enemy.max_health=100000
   game.combat.director.rebuild_impact_grid();return enemy
 return null
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.hero.attack_released.connect(on_release)
 for index in range(8):
  clean(index)
  for view in 8:
   game.hero.cancel_attack();game.hero.attack_cooldown=0
   game.hero.position=Vector2(1152,1628);game.hero.test_direction=Vector2.RIGHT
   var direction:=Vector2.RIGHT.rotated(view*TAU/8.)
   game.hero.update_aim(direction);game.hero.try_attack(direction)
   await frames(15)
   var rig=game.hero.ranged_rig
   check("one_authored_weapon_%d_%d"%[index,view],rig.visible and not game.hero.body_sprite.visible and not game.hero.upper_rig.visible)
   check("muzzle_follows_authored_weapon_%d_%d"%[index,view],game.hero.muzzle_position().distance_to(rig.muzzle())<.01)
   check("movement_uninterrupted_%d_%d"%[index,view],absf(game.hero.velocity.length()-game.hero.movement_speed)<.01)
  clean(index)
  var enemy=actor(game.hero.position+Vector2(300,0))
  game.combat.auto_enabled=true;game.hero.test_direction=Vector2.DOWN
  var frames_seen:Dictionary={};var ticks:Array=[]
  var timing_callback=func():ticks.append(Engine.get_physics_frames())
  game.hero.attack_started.connect(timing_callback)
  for i in 180:
   if i==80:game.hero.test_direction=Vector2.UP
   await frames(1)
   frames_seen[game.hero.ranged_rig.lower_frame]=true
  game.hero.attack_started.disconnect(timing_callback)
  check("walk_cycles_during_draw_"+str(index),frames_seen.size()>=3)
  check("sustained_attacks_"+str(index),ticks.size()>=3)
  var cadence_ok:bool=true
  for i in range(1,ticks.size()):
   if absf((ticks[i]-ticks[i-1])/60.-float(game.hero.profile["cooldown"]))>1.1/60.:cadence_ok=false
  check("weapon_cadence_"+str(index),cadence_ok)
  check("real_projectile_hits_"+str(index),enemy.health<100000)
 clean(0)
 var first=actor(game.hero.position+Vector2(230,0));var second=actor(game.hero.position+Vector2(400,0))
 game.combat.auto_enabled=true;await frames(2)
 second.position=game.hero.position+Vector2(110,0)
 await frames(8)
 check("no_target_switch_mid_draw",game.combat.locked_target==first)
 await frames(45)
 check("nearest_target_on_next_attack",game.combat.locked_target==second)
 check("every_release_matches_authored_pose",not release_checks.is_empty() and not false in release_checks)
 game.combat.auto_enabled=false;game.hero.cancel_attack();game.hero.release_automatic_aim();await frames(3)
 check("character_visible_when_no_target",game.hero.body_sprite.visible or (game.hero.ranged_rig.visible and game.hero.ranged_rig.upper.visible and is_instance_valid(game.hero.ranged_rig.leg_motion) and game.hero.ranged_rig.leg_motion.visible))
 game.hero.update_aim(Vector2.RIGHT);game.hero.attack_cooldown=0;game.hero.try_attack(Vector2.RIGHT);await frames(2)
 var frozen_phase:float=game.hero.gait_phase
 var frozen_upper:Vector2=game.hero.ranged_rig.upper.position
 game.interface.set_open(true)
 var before:float=game.combat.elapsed;await frames(8)
 check("pause_freezes_combat_visual_clock",is_equal_approx(before,game.combat.elapsed) and game.combat.visual_fraction==1.)
 check("pause_freezes_walk_and_weapon",game.hero.gait_phase==frozen_phase and game.hero.ranged_rig.upper.position==frozen_upper)
 var item={"prev":Vector2(0,0),"pos":Vector2(20,8)}
 game.combat.visual_fraction=.25
 check("render_interpolates_between_ticks",game.combat.projectile_render_position(item).distance_to(Vector2(5,2))<.001)
 var report={"version":ProjectSettings.get_setting("application/config/version"),"checks":checks,"failures":failures,"release_events":release_checks.size(),"passed":failures.is_empty()}
 var file=FileAccess.open("res://docs/all_ranged_acceptance_0082.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("ALL_RANGED_0082 ",checks.size()-failures.size(),"/",checks.size()," failures=",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame
 quit(0 if failures.is_empty() else 1)
