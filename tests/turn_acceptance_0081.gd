extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var traces:Array=[]
const Facing=preload("res://scripts/facing_view.gd")
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"pass":ok})
 if not ok:failures.append(label);push_error(label)
func frames(n:int)->void:
 for i in n:await physics_frame
 await process_frame
func sole(motion:Node2D,index:int)->Vector2:
 var point:Vector2=motion.meshes[index].polygon[19]
 return motion.meshes[index].to_global(point)
func run()->void:
 var row:int=2;var mirrored:bool=false;var changes:int=0
 for i in 240:
  var view:Dictionary=Facing.choose(Vector2(1,sin(i*1.7)*.03),row,mirrored)
  if int(view["row"])!=row or bool(view["mirrored"])!=mirrored:changes+=1
  row=view["row"];mirrored=view["mirrored"]
 check("horizontal_noise_does_not_flip_view",changes==0)
 var still:Dictionary=Facing.choose(Vector2.ZERO,2,true)
 check("neutral_preserves_last_facing",still["row"]==2 and still["mirrored"])
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 for character in range(8):
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT
  game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for enemy in game.combat.targets:enemy.deactivate()
  await frames(24)
  var rig=game.hero.ranged_rig;var motion=rig.leg_motion
  check("new_motion_enabled_"+str(character),rig.supported() and motion.primed and motion.visible)
  var previous_flip:bool=motion.committed_mirrored
  var flip_count:int=0;var matched_contact_count:int=0;var stable_order_changes:int=0
  var previous_order:int=motion.front_leg
  var previous_sole:Array[Vector2]=[sole(motion,0),sole(motion,1)]
  var maximum_sole_jump:float=0.
  for tick in 144:
   game.hero.test_direction=Vector2.LEFT if tick<72 else Vector2.RIGHT
   var old_anchor:Array[Vector2]=[motion.contacts[0]["anchor"],motion.contacts[1]["anchor"]]
   var old_planted:Array[bool]=[motion.contacts[0]["planted"],motion.contacts[1]["planted"]]
   await frames(1);motion.render_pose(1.)
   var flipped:bool=motion.committed_mirrored!=previous_flip
   if flipped:
    flip_count+=1
    for leg in 2:
     if old_planted[1-leg] and motion.contacts[leg]["planted"] and (motion.contacts[leg]["anchor"] as Vector2).distance_to(old_anchor[1-leg])<.001:matched_contact_count+=1
   for leg in 2:
    var old_index:int=1-leg if flipped else leg
    var current:Vector2=sole(motion,leg)
    if tick<10 or tick>=72 and tick<82:maximum_sole_jump=maxf(maximum_sole_jump,current.distance_to(previous_sole[old_index]))
   if not flipped and absf((motion.contacts[0]["current"] as Vector2).y-(motion.contacts[1]["current"] as Vector2).y)<.5 and motion.front_leg!=previous_order:stable_order_changes+=1
   previous_flip=motion.committed_mirrored;previous_order=motion.front_leg;previous_sole=[sole(motion,0),sole(motion,1)]
  check("one_visual_flip_per_turn_"+str(character),flip_count==2)
  check("flat_ground_order_stable_"+str(character),stable_order_changes==0)
  check("turn_keeps_movement_immediate_"+str(character),game.hero.velocity.x>game.hero.movement_speed-.01)
  check("sole_transition_bounded_"+str(character),maximum_sole_jump<18.)
  check("foot_identity_remapped_"+str(character),motion.phase_offset==0.)
  traces.append({"character":character,"flips":flip_count,"retained_contact_samples":matched_contact_count,"max_sole_step_during_turn":maximum_sole_jump,"order_flickers":stable_order_changes})
  # Side-view aim changes while stationary must not restart a walking cycle.
  game.hero.test_direction=Vector2.ZERO;await frames(20)
  var cycle:float=motion.cycle_progress
  game.hero.update_aim(Vector2.LEFT);await frames(6);game.hero.update_aim(Vector2.RIGHT);await frames(6)
  check("stationary_aim_does_not_walk_"+str(character),absf(motion.cycle_progress-cycle)<.08)
 var result={"version":"0.0.8.1","passed":failures.is_empty(),"checks":checks,"failures":failures,"characters":traces}
 var file=FileAccess.open("res://docs/turn_acceptance_0081.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 print("TURNS_0081 ",JSON.stringify(result))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
