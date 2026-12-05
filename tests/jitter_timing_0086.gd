extends SceneTree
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
func weights(pose:Dictionary)->Dictionary:
 var result:Dictionary={}
 result[pose.a]=1.-float(pose.t)
 result[pose.b]=float(result.get(pose.b,0.))+float(pose.t)
 return result
func distance(a:Dictionary,b:Dictionary)->float:
 var result:float=0.
 for key in ["w0","w1","w2","w3"]:result+=absf(float(a.get(key,0.))-float(b.get(key,0.)))
 return result
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 for character in 8:
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  var hero=game.hero;var actor=hero.ranged_rig
  hero.test_input_enabled=true;hero.test_direction=Vector2.RIGHT*.6;hero.aim_hold=0.
  await frames(12)
  check("single root interpolation "+str(character),hero.physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_OFF)
  check("camera uses render time "+str(character),game.camera.process_callback==Camera2D.CAMERA2D_PROCESS_IDLE and game.camera.is_set_as_top_level() and game.camera.physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_OFF)
  check("movement speed preserved "+str(character),absf(hero.velocity.x-hero.movement_speed*.6)<.01)
  var maximum:float=0.
  for fraction in [0.,.17,.5,.83,1.]:
   hero.render_presentation(fraction)
   var ground:Vector2=hero.motion_root_previous.lerp(hero.motion_root_current,fraction)
   maximum=maxf(maximum,maxf(hero.shadow.global_position.distance_to(ground),game.camera.global_position.distance_to(ground)))
  check("camera and ground shadow share actor sample "+str(character),maximum<.001)
  var turns:int=actor.view_changes
  hero.test_direction=Vector2.LEFT*.6;await frames(6)
  check("one direction commit "+str(character),actor.view_changes==turns+1 and actor.aim_mirrored)
  hero.test_direction=Vector2.ZERO;await frames(1)
  var previous:Dictionary={};var maximum_cut:float=0.;var used_flow:bool=true
  for step in 36:
   await frames(1)
   var state:Dictionary=actor.rendered_pair
   var current:Dictionary=weights(state)
   if not previous.is_empty():maximum_cut=maxf(maximum_cut,distance(previous,current))
   previous=current
   if state.a!=state.b:
    var available:Dictionary=actor.current_row.flows
    used_flow=used_flow and (available.has(state.a+"_"+state.b) or available.has(state.b+"_"+state.a))
  check("stop has no abrupt authored-pose cut "+str(character),maximum_cut<.7 and used_flow)
  check("stop settles to idle "+str(character),float(previous.get("w0",0.))>.999)
  var near_low:Dictionary=weights(actor.walk_pair(.17,.15-.000001));var near_high:Dictionary=weights(actor.walk_pair(.17,.15+.000001))
  check("idle stride seam continuous "+str(character),distance(near_low,near_high)<.000001)
  check("authored stride poses retained "+str(character),actor.walk_pair(0.,1.).b=="w1" and actor.walk_pair(.5,1.).b=="w3")
  hero.test_direction=Vector2.RIGHT*.12
  var steps:Dictionary={}
  for tick in 90:
   await frames(1)
   steps[actor.rendered_pair.b]=true
  check("light stick still alternates actual step drawings "+str(character),steps.has("w1") and steps.has("w3"))
  check("light stick does not increase movement speed "+str(character),absf(hero.velocity.x-hero.movement_speed*.12)<.01)
  hero.test_direction=Vector2.ZERO;await frames(36)
  var old_flip:bool=actor.aim_mirrored;await frames(15)
  check("idle does not flip facing "+str(character),actor.aim_mirrored==old_flip)
 var report={"version":ProjectSettings.get_setting("application/config/version"),"checks":checks,"failures":failures,"passed":failures.is_empty(),"android_device_tested":false,"screen_pixel_test_is_separate":true}
 var file=FileAccess.open("res://docs/jitter_timing_0086.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("JITTER_TIMING_0086 ",checks.size()," ",failures)
 game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
