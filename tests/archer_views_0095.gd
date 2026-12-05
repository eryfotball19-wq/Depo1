extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var origins:Array=[]
var render_origins:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func tick()->void:
 await physics_frame;await process_frame
func release(_index:int,_direction:Vector2)->void:
 if game.combat.active_projectiles.is_empty():return
 origins.append((game.combat.active_projectiles.back().pos as Vector2).distance_to(game.hero.last_release_origin))
 game.hero.render_presentation(1.);game.hero.ranged_rig.render_at(1.)
 render_origins.append(game.hero.ranged_rig.render_muzzle().distance_to(game.hero.last_release_origin))
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.interface.set_open(true);game.select_character(0);game.start_chapter(1);game.interface.root.hide()
 game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for enemy in game.combat.targets:enemy.deactivate()
 var target=game.combat.targets[80];target.spawn(game.hero.global_position+Vector2(280,0));target.state="chase";target.health=10000000.;target.max_health=10000000.
 game.hero.test_input_enabled=true;game.hero.invulnerability=100000.;game.hero.attack_released.connect(release)
 var rig=game.hero.ranged_rig;var builds:int=rig.whole_set.builds;var loads:int=rig.runtime_texture_loads
 var cases:Array=[{"aim":Vector2.DOWN,"move":Vector2.DOWN,"row":0},{"aim":Vector2.UP,"move":Vector2.UP,"row":1},{"aim":Vector2.RIGHT,"move":Vector2.RIGHT,"row":2},{"aim":Vector2.RIGHT,"move":Vector2.LEFT,"row":2},{"aim":Vector2.RIGHT,"move":Vector2.UP,"row":2},{"aim":Vector2(1,-1).normalized(),"move":Vector2(-1,1).normalized(),"row":-1}]
 for index in cases.size():
  var spec:Dictionary=cases[index];var seen:Dictionary={};var shots:int=game.combat.released_projectiles
  for step in 120:
   game.hero.test_direction=spec.move*.45
   target.global_position=game.hero.global_position+spec.aim*280.;target.render_current=target.global_position;target.render_previous=target.global_position;game.combat.director.rebuild_impact_grid()
   await tick()
   if step>40 and rig.whole_frame_index>=0:seen[str(rig.aim_row)+":"+str(rig.whole_frame_index)]=true
  check("automatic fire keeps actual step paintings changing case "+str(index),seen.size()>=4)
  check("real shots continue case "+str(index),game.combat.released_projectiles>shots+1)
  if int(spec.row)>=0:check("requested view cache active case "+str(index),rig.aim_row==int(spec.row) and rig.whole_sheet.texture==rig.whole_set.get_view(rig.aim_row).texture)
  game.hero.test_direction=Vector2.ZERO
  for step in 45:await tick()
  check("release controls returns to standing attack case "+str(index),game.hero.actual_velocity.length()<.01 and rig.whole_frame_index==-1 and rig.rendered_pair.a.begins_with("a"))
 check("view changes never build textures in combat",rig.whole_set.builds==builds and rig.runtime_texture_loads==loads)
 check("prepared full-paint texture bytes bounded",rig.whole_set.bytes<12*1024*1024)
 var all_small:bool=true
 for frame_list:Array in rig.whole_set.textures.values():
  for frame:Texture2D in frame_list:all_small=all_small and maxi(frame.get_width(),frame.get_height())<=256
 check("whole-paint upload resolution bounded",all_small)
 var physical_max:float=0.;var visual_max:float=0.
 for error:float in origins:physical_max=maxf(physical_max,error)
 for error:float in render_origins:visual_max=maxf(visual_max,error)
 check("all physical projectile starts match release socket",origins.size()>10 and physical_max<.001)
 check("presented socket matches physical release at same sample",render_origins.size()>10 and visual_max<.01)
 var report={"version":"0.0.9.5","passed":failures.is_empty(),"checks":checks,"failures":failures,"releases":origins.size(),"physical_origin_error":physical_max,"render_socket_error":visual_max,"texture_bytes":rig.whole_set.bytes,"texture_builds":rig.whole_set.builds,"missing_followthrough_views":[0,1],"world_foot_lock_verified":false,"android_tested":false}
 var file=FileAccess.open("res://docs/archer_views_0095.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("ARCHER_VIEWS0095 ",checks.size()," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
