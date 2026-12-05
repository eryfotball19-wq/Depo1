extends SceneTree
## Exercise the real Hero physics at different tick rates. This does not assert
## animation quality; visual gait/body review is separate.
const Hero=preload("res://scripts/hero.gd")
var checks:Array=[]
var failures:Array=[]
var measurements:Array=[]
var stage:Node2D
var hero:CharacterBody2D

func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func tick(count:int=1)->void:
 for i in count:
  await physics_frame
  await process_frame
func reset_player(speed:float=230.)->void:
 hero.frozen=false;hero.position=Vector2.ZERO;hero.velocity=Vector2.ZERO
 hero.actual_velocity=Vector2.ZERO;hero.movement_speed=speed
 hero.test_input_enabled=true;hero.test_direction=Vector2.ZERO
 hero.sync_presentation(true)
func until_velocity(goal:Vector2,budget:int)->int:
 for i in budget:
  await tick()
  if hero.velocity.distance_to(goal)<.01:return i+1
 return budget+1
func run()->void:
 var prior_hz:int=Engine.physics_ticks_per_second
 stage=Node2D.new();root.add_child(stage)
 hero=Hero.new();stage.add_child(hero)
 for hz:int in [30,60,120]:
  Engine.physics_ticks_per_second=hz
  reset_player();await tick()
  hero.test_direction=Vector2.RIGHT
  var origin:Vector2=hero.position
  await tick()
  var first_delta:float=hero.position.x-origin.x
  check("input moves on first physics tick "+str(hz),first_delta>0. and hero.velocity.x>0.)
  check("start is bounded rather than instant full-speed "+str(hz),hero.velocity.x<hero.movement_speed and first_delta<hero.movement_speed/hz)
  var start_ticks:int=1+await until_velocity(Vector2.RIGHT*230.,ceili(.15*hz))
  var start_seconds:float=float(start_ticks)/hz
  check("full-speed reached within120ms "+str(hz),start_seconds<=.1201)
  check("configured top speed unchanged "+str(hz),hero.velocity.distance_to(Vector2.RIGHT*230.)<.01)
  var moving_origin:Vector2=hero.position
  await tick(hz/2)
  check("sustained movement uses original speed "+str(hz),absf(hero.position.distance_to(moving_origin)-115.)<.1)
  hero.test_direction=Vector2.LEFT
  var before_reverse:float=hero.velocity.x
  await tick()
  check("reverse input changes velocity on first tick "+str(hz),hero.velocity.x<before_reverse)
  check("reverse preserves momentum instead of teleporting velocity "+str(hz),hero.velocity.x>0.)
  var reverse_ticks:int=1+await until_velocity(Vector2.LEFT*230.,ceili(.19*hz))
  var reverse_seconds:float=float(reverse_ticks)/hz
  check("opposite full-speed reached within180ms "+str(hz),reverse_seconds<=.1801)
  hero.test_direction=Vector2.ZERO
  var brake_origin:Vector2=hero.position
  var brake_ticks:int=await until_velocity(Vector2.ZERO,ceili(.1*hz))
  var brake_seconds:float=float(brake_ticks)/hz
  check("released stick stops within70ms "+str(hz),brake_seconds<=.0701)
  check("release travels only a short braking distance "+str(hz),hero.position.distance_to(brake_origin)<5.)
  var stopped_origin:Vector2=hero.position
  await tick(4)
  check("stopped actor has no residual drift "+str(hz),hero.position.distance_to(stopped_origin)<.001 and hero.actual_velocity.length()<.001)
  hero.test_direction=Vector2(.35,0.)
  await tick(ceili(.15*hz))
  check("analog magnitude preserved "+str(hz),hero.velocity.distance_to(Vector2(80.5,0.))<.01)
  hero.test_direction=Vector2.ONE
  await tick(ceili(.2*hz))
  check("diagonal input cannot exceed top speed "+str(hz),absf(hero.velocity.length()-230.)<.01 and absf(hero.velocity.x-hero.velocity.y)<.001)
  hero.test_direction=Vector2.ZERO
  await tick(ceili(.1*hz))
  hero.movement_speed=345.;hero.test_direction=Vector2.RIGHT
  await tick(ceili(.2*hz))
  check("movement upgrade cap is preserved "+str(hz),hero.velocity.distance_to(Vector2(345.,0.))<.01)
  var frozen_origin:Vector2=hero.position
  hero.frozen=true
  await tick(3)
  check("freeze stops physics immediately "+str(hz),hero.position.distance_to(frozen_origin)<.001 and hero.velocity.length()<.001 and hero.actual_velocity.length()<.001 and hero.last_step_distance==0.)
  hero.frozen=false;hero.test_direction=Vector2.LEFT
  await tick()
  check("unfreeze responds on first tick "+str(hz),hero.position.x<frozen_origin.x)
  reset_player();await tick()
  var wall:=StaticBody2D.new();wall.collision_layer=1;wall.position=Vector2(100,0)
  var collider:=CollisionShape2D.new();var shape:=RectangleShape2D.new();shape.size=Vector2(12,400);collider.shape=shape;wall.add_child(collider);stage.add_child(wall)
  hero.test_direction=Vector2.RIGHT
  await tick(hz)
  var wall_contact={"position":[hero.position.x,hero.position.y],"actual_velocity":[hero.actual_velocity.x,hero.actual_velocity.y],"velocity":[hero.velocity.x,hero.velocity.y]}
  # CharacterBody's safe-margin correction can move a few thousandths of a
  # world pixel at contact. Check the footprint and actual subpixel step,
  # rather than interpreting that numerical correction as walking velocity.
  check("collisions stop at same body footprint "+str(hz),hero.position.x<=77.1 and hero.position.x>76. and hero.velocity.length()<.001 and hero.last_step_distance<.1)
  var wall_origin:Vector2=hero.position
  hero.test_direction=Vector2.UP
  await tick()
  check("wall does not accumulate hidden momentum or trap steering "+str(hz),hero.position.y<wall_origin.y and hero.position.x<=77.1 and hero.velocity.length()<=230.01)
  wall.queue_free();await process_frame
  measurements.append({"physics_hz":hz,"first_tick_distance":first_delta,"start_seconds":start_seconds,"reverse_seconds":reverse_seconds,"brake_seconds":brake_seconds,"wall_contact":wall_contact})
 Engine.physics_ticks_per_second=prior_hz
 var report={"project_version":ProjectSettings.get_setting("application/config/version"),"engine":Engine.get_version_info().string,"passed":failures.is_empty(),"checks":checks,"failures":failures,"measurements":measurements,"scope":"Real shared Hero physics only; no animation-quality or Android FPS claim.","android_device_tested":false}
 var file=FileAccess.open("res://docs/control_response_0091.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("CONTROL_RESPONSE_0091 ",checks.size()," ",failures)
 stage.queue_free();await process_frame
 quit(0 if failures.is_empty() else 1)
