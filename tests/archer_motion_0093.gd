extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var releases:Array=[]
func _initialize()->void:call_deferred("run")
func check(name:String,ok:bool)->void:
 checks.append({"name":name,"passed":ok})
 if not ok:failures.append(name);push_error(name)
func tick(count:int=1)->void:
 for i in count:await physics_frame
 await process_frame
func on_release(_index:int,_direction:Vector2)->void:
 var shots:Array=game.combat.active_projectiles
 if not shots.is_empty():
  releases.append({"origin_error":(shots.back().pos as Vector2).distance_to(game.hero.last_release_origin),"frame":Engine.get_physics_frames()})
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.interface.set_open(true);game.select_character(0);game.start_chapter(1);game.interface.root.hide()
 var hero=game.hero;var rig=hero.ranged_rig;var director=game.combat.director
 director.set_physics_process(false);director.spawning=false
 for enemy in director.enemies:enemy.deactivate()
 game.pickups.set_physics_process(false);hero.test_input_enabled=true;hero.invulnerability=100000.
 hero.attack_released.connect(on_release)
 var target=director.enemies[80]
 target.spawn(hero.global_position+Vector2(280,0));target.state="chase";target.health=10000000.;target.max_health=10000000.
 var shown:Dictionary={};var recoveries:int=0;var wrap_error:float=0.;var samples:int=0
 for direction:Vector2 in [Vector2.RIGHT,Vector2.LEFT]:
  hero.test_direction=direction*.45
  for i in 100:
   target.global_position=hero.global_position+Vector2(280,0);target.render_current=target.global_position;target.render_previous=target.global_position;director.rebuild_impact_grid()
   var previous:float=rig.gait_current;var before:float=hero.travelled_distance
   await tick()
   if hero.last_step_distance>.025:
    var sign_value:float=-1. if hero.is_backpedaling() else 1.
    var expected:float=fposmod(previous+(hero.travelled_distance-before)/hero.stride_length*sign_value,1.)
    var discrepancy:float=absf(wrapf(rig.gait_current-expected,-.5,.5))
    if discrepancy>.0001:print("PHASE_DIAG ",JSON.stringify({"tick":i,"before":previous,"after":rig.gait_current,"distance":hero.travelled_distance-before,"sign":sign_value,"speed":hero.actual_velocity.x,"attack":hero.attack_active,"aim_hold":hero.aim_hold,"error":discrepancy}))
    wrap_error=maxf(wrap_error,discrepancy)
   if rig.attack_clock.engaged:
    samples+=1
    var gait:Dictionary=rig.gait_presented
    if not gait.is_empty():shown[str(gait.a)+str(gait.b)+str(roundf(float(gait.t)*4.))]=true
    if rig.whole_frame_index>=8:recoveries+=1
 check("authored step poses continue throughout automatic fire",samples>150 and shown.size()>=8)
 check("walk phase follows actual signed travel without resetting at shots",wrap_error<.0001)
 check("painted bow release is shown during automatic shots",recoveries>15)
 check("moving attacks still release projectiles",releases.size()>=5)
 var muzzle_error:float=0.
 for release:Dictionary in releases:muzzle_error=maxf(muzzle_error,float(release.origin_error))
 check("projectile emission remains aligned with physical release socket",muzzle_error<.001)
 hero.test_direction=Vector2.ZERO;await tick(45)
 check("released controls stop without residual movement",hero.actual_velocity.length()<.01)
 check("stopping settles locomotion while autofire remains engaged",rig.energy_current<.001 and rig.attack_clock.engaged)
 check("stopped rendered painting returns to a standing attack pose",rig.whole_frame_index==-1 and rig.rendered_pair.a.begins_with("a"))
 var loads:int=rig.runtime_texture_loads
 for row in 3:
  rig.aim_row=row;rig.load_row()
  for frame:String in rig.current_row.frames:rig.frame_texture(frame)
 check("all prepared painted frames stay resident",rig.runtime_texture_loads==loads)
 var report={"version":"0.0.9.3","passed":failures.is_empty(),"checks":checks,"failures":failures,"releases":releases.size(),"max_muzzle_error":muzzle_error,"scope":"Functional timing/locomotion checks; visual judgement and Android FPS are separate","android_tested":false}
 var file=FileAccess.open("res://docs/archer_motion_0093.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("ARCHER_MOTION_0093 ",checks.size()," ",failures)
 game.ready_for_play=false;hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
