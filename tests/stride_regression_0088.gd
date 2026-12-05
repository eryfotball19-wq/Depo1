extends SceneTree
const Stride=preload("res://scripts/locomotion_stride.gd")
var game:Node
var checks:Array=[]
var failures:Array=[]

func _initialize()->void:call_deferred("run")

func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)

func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame

func update_target(target:Node2D)->void:
 target.position=game.hero.position+Vector2(130,0);target.render_previous=target.position;target.render_current=target.position;target.velocity=Vector2.ZERO
 game.combat.director.rebuild_impact_grid()

func run()->void:
 # A planted half-step must stay on the floor, then the returning foot lifts.
 var grounded:bool=true
 for phase in [0.,.1,.2,.3,.4]:
  grounded=grounded and absf(Stride.foot_offset(phase,Vector2.RIGHT,1.).y)<.0001
 check("stance has no vertical skating",grounded)
 check("swing foot visibly lifts",Stride.foot_offset(.75,Vector2.RIGHT,1.).y<-.5)
 check("stopped stride has no displacement",Stride.foot_offset(.75,Vector2.ONE.normalized(),0.).length()<.0001)
 var seam:float=Stride.foot_offset(1.-.00001,Vector2.RIGHT,1.).distance_to(Stride.foot_offset(.00001,Vector2.RIGHT,1.))
 var support_seam:float=Stride.foot_offset(Stride.CONTACT-.00001,Vector2.RIGHT,1.).distance_to(Stride.foot_offset(Stride.CONTACT+.00001,Vector2.RIGHT,1.))
 check("stride wraps continuously",seam<.01)
 check("stance joins swing continuously",support_seam<.01)
 check("opposite movement reverses horizontal plant",Stride.foot_offset(.2,Vector2.LEFT,1.).x*Stride.foot_offset(.2,Vector2.RIGHT,1.).x<=0.)
 var maximum_step:float=0.;var previous:=Vector2.ZERO
 for tick in 241:
  var offset:Vector2=Stride.foot_offset(tick/240.,Vector2.ONE.normalized(),1.)
  if tick>0:maximum_step=maxf(maximum_step,offset.distance_to(previous))
  previous=offset
 check("no discontinuous foot teleport across a cycle",maximum_step<1.)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 for character in 8:
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  var hero=game.hero;var rig=hero.ranged_rig
  hero.apply_build({}, {"projectile_count":4.,"attack_speed":3.});hero.test_input_enabled=true;hero.test_direction=Vector2.RIGHT*.45;hero.invulnerability=100000.
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);game.combat.clear_transients()
  for enemy in game.combat.targets:enemy.deactivate()
  var target=game.combat.targets[80];target.spawn(hero.position+Vector2(130,0));target.state="chase";target.health=10000000.;target.max_health=10000000.
  var shots:int=game.combat.released_projectiles;var hits:int=game.combat.total_hits
  var origin_errors:Array=[]
  var observer:Callable=func(_i:int,_d:Vector2):
   origin_errors.append(hero.last_release_origin.distance_to(rig.predict_release_origin()))
   if not game.combat.active_projectiles.is_empty():origin_errors.append((game.combat.active_projectiles.back().pos as Vector2).distance_to(hero.last_release_origin))
  hero.attack_released.connect(observer)
  var phase_error:float=0.;var last_phase:float=hero.gait_phase;var last_distance:float=hero.travelled_distance
  var left_samples:Array[Vector2]=[];var right_samples:Array[Vector2]=[]
  var samples_in_attack:int=0;var views:Dictionary={};var facing_shook:bool=false;var burst_restarted:bool=false;var binding_error:float=0.;var moving_shader_active:bool=false
  for tick in 180:
   # Keep the target to the right while the hero also strafes up/down.
   hero.test_direction=(Vector2.RIGHT if tick<60 else Vector2.UP if tick<120 else Vector2.DOWN)*.45
   update_target(target);await frames(1);rig.render_at(1.)
   var distance:float=hero.travelled_distance-last_distance
   var expected:float=fposmod(last_phase+distance/hero.stride_length,1.)
   phase_error=maxf(phase_error,absf(wrapf(hero.gait_phase-expected,-.5,.5)))
   last_phase=hero.gait_phase;last_distance=hero.travelled_distance
   var sample:Dictionary=rig.stride_sample(1.)
   if rig.attack_clock.engaged and not rig.attack_clock.leaving and tick>20:
    samples_in_attack+=1
    left_samples.append(sample.left);right_samples.append(sample.right)
    binding_error=maxf(binding_error,(rig.material_pose.get_shader_parameter("stride_left") as Vector2).distance_to(sample.left))
    binding_error=maxf(binding_error,(rig.material_pose.get_shader_parameter("stride_right") as Vector2).distance_to(sample.right))
    moving_shader_active=moving_shader_active or bool(rig.material_pose.get_shader_parameter("attack_stride"))
   var clock=rig.attack_clock
   if clock.engaged and not clock.leaving and clock.age>=clock.first_release and clock.age<=clock.last_release:
    var pair:Dictionary=clock.sample(1.)
    burst_restarted=burst_restarted or pair.a!="a2" or pair.b!="a2"
   if rig.release_view_committed and hero.attack_active:
    var id:int=hero.attacks_started;var view:int=rig.aim_row*2+int(rig.aim_mirrored)
    if views.has(id) and int(views[id])!=view:facing_shook=true
    views[id]=view
  var left_range:float=0.;var right_range:float=0.;var opposition:float=0.
  for index in left_samples.size():
   left_range=maxf(left_range,left_samples[index].distance_to(left_samples[0]))
   right_range=maxf(right_range,right_samples[index].distance_to(right_samples[0]))
   opposition=maxf(opposition,left_samples[index].distance_to(right_samples[index]))
  check("distance clock survives every attack/release "+str(character),phase_error<.0001)
  check("both feet actually move during firing "+str(character),samples_in_attack>100 and left_range>2. and right_range>2.)
  check("feet alternate rather than move as one block "+str(character),opposition>2.)
  check("moving feet are bound to actual draw shader "+str(character),moving_shader_active and binding_error<.0001)
  check("continuous firing did not rewind windup "+str(character),not burst_restarted)
  check("same target retains stable volley facing "+str(character),not views.is_empty() and not facing_shook)
  check("actual attacks and impacts continue while walking "+str(character),game.combat.released_projectiles>shots and game.combat.total_hits>hits)
  var maximum_origin_error:float=0.
  for error in origin_errors:maximum_origin_error=maxf(maximum_origin_error,float(error))
  check("foot motion leaves actual release socket unchanged "+str(character),not origin_errors.is_empty() and maximum_origin_error<.01)
  hero.attack_released.disconnect(observer)
  hero.test_direction=Vector2.ZERO
  var stopped_shots:int=game.combat.released_projectiles
  for tick in 60:update_target(target);await frames(1)
  var rest:Dictionary=rig.stride_sample(1.)
  check("feet settle while stationary firing continues "+str(character),float(rest.weight)<.001 and (rest.left as Vector2).length()<.01 and (rest.right as Vector2).length()<.01 and game.combat.released_projectiles>stopped_shots)
  var stopped_position:Vector2=hero.position
  await frames(12)
  check("stationary firing does not move character root "+str(character),hero.position.distance_to(stopped_position)<.001)
  hero.test_direction=Vector2.LEFT*.45
  for tick in 30:update_target(target);await frames(1)
  var resumed:Dictionary=rig.stride_sample(1.)
  check("resume restores stepping with real movement "+str(character),float(resumed.weight)>.9 and hero.actual_velocity.x<0. and ((resumed.left as Vector2).length()+(resumed.right as Vector2).length())>.5)
  # The separate authored walk remains the fallback when no firing is active.
  game.combat.auto_enabled=false;hero.release_automatic_aim();hero.cancel_attack();target.deactivate()
  await frames(50);rig.render_at(1.)
  var walk:Dictionary=rig.stride_sample(1.)
  check("ordinary authored walk remains intact "+str(character),float(walk.weight)<.001 and rig.rendered_pair.a.begins_with("w") and rig.rendered_pair.b.begins_with("w"))
  game.combat.auto_enabled=true
 var report={"version":ProjectSettings.get_setting("application/config/version"),"passed":failures.is_empty(),"checks":checks,"failures":failures,"android_device_tested":false,"visual_approval":false,"actual_pixels_reviewed_separately":true}
 var file=FileAccess.open("res://docs/stride_regression_0088.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("STRIDE_REGRESSION_0088 ",checks.size()," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
