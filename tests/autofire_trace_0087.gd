extends SceneTree
var game:Node
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 var results:Array=[]
 for character in 8:
  for mode in 2:
   game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
   game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.invulnerability=100000.
   game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);game.combat.clear_transients()
   for enemy in game.combat.targets:enemy.deactivate()
   if mode==1:game.hero.apply_build({}, {"projectile_count":4.,"attack_speed":3.})
   var target=game.combat.targets[80];target.spawn(game.hero.position+Vector2(210,0));target.state="chase";target.health=10000000.;target.max_health=10000000.;target.set_art_opacity(1.)
   var before:int=game.combat.released_projectiles;var hits:int=game.combat.total_hits
   var trace:Array=[]
   for tick in 180:
    game.hero.test_direction=Vector2.DOWN*.2 if mode==1 and tick%120<60 else (Vector2.UP*.2 if mode==1 else Vector2.ZERO)
    target.position=game.hero.position+Vector2(210,0);target.render_previous=target.position;target.render_current=target.position;target.velocity=Vector2.ZERO
    game.combat.director.rebuild_impact_grid()
    await physics_frame;await process_frame
    var actor=game.hero.ranged_rig;actor.render_at(1.)
    trace.append({"tick":tick,"attack":game.hero.attacks_started,"active":game.hero.attack_active,"age":game.hero.attack_age,"released":game.hero.release_index,"total_releases":game.hero.profile.release_times.size(),"raw":actor.sample_pose(1.),"shown":actor.rendered_pair.duplicate(),"row":actor.aim_row,"flip":actor.aim_mirrored,"aim_hold":game.hero.aim_hold})
   game.combat.auto_enabled=false;game.hero.test_direction=Vector2.ZERO
   for wait_tick in 50:
    await physics_frame;await process_frame
   var finish_rewinds:int=0;var burst_rewinds:int=0;var cuts:int=0
   var previous:String="";var previous_attack:int=-1
   for point in trace:
    var state:Dictionary=point.shown
    var shown:String=state.a if float(state.t)<.5 else state.b
    if shown!=previous:
     cuts+=1
     if int(point.attack)==previous_attack and not point.active and shown=="a3" and (previous=="a0" or previous.begins_with("w")):finish_rewinds+=1
     if int(point.attack)==previous_attack and int(point.released)>0 and int(point.released)<int(point.total_releases) and shown=="a1" and previous in ["a2","a3"]:burst_rewinds+=1
    previous=shown;previous_attack=point.attack
   results.append({"character":game.catalog[character].id,"mode":"moving_fast_five_shot" if mode else "stationary_auto","finish_rewinds":finish_rewinds,"burst_rewinds":burst_rewinds,"pose_changes":cuts,"actual_shots":game.combat.released_projectiles-before,"actual_hits":game.combat.total_hits-hits,"trace":trace})
   print("AUTO_TRACE ",game.catalog[character].id," ",mode," finish=",finish_rewinds," burst=",burst_rewinds," shots=",game.combat.released_projectiles-before)
 var file=FileAccess.open(OS.get_environment("AUTO_TRACE_OUT"),FileAccess.WRITE);file.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"version":ProjectSettings.get_setting("application/config/version"),"results":results},"  "));file.close()
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
