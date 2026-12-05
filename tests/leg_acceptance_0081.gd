extends SceneTree
const Solver=preload("res://scripts/leg_motion_solver.gd")
var game:Node
var checks:Array=[]
var failures:Array=[]
var max_plant_error:float=0.
var plant_samples:int=0
var invalid_quads:int=0
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"pass":ok})
 if not ok:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func run()->void:
 for foot in [Vector3(10,0,0),Vector3(0,10,0),Vector3(-8,-7,0),Vector3(0,0,4)]:
  var hip:=Vector3(0,0,26);var knee:Vector3=Solver.knee(hip,foot,14.8,Vector3(1,0,.15))
  check("two_bone_lengths_"+str(foot),absf(knee.distance_to(hip)-14.8)<.001 and absf(knee.distance_to(foot)-14.8)<.001)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 for character in range(8):
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  game.hero.apply_build({},{});game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.combat.auto_enabled=false
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for enemy in game.combat.targets:enemy.deactivate()
  await frames(3)
  var motion=game.hero.ranged_rig.leg_motion
  check("mesh_built_"+str(character),motion.primed and motion.meshes.size()==2 and motion.meshes[0].polygon.size()==21)
  var max_vertices:int=0
  for axis in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
   game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation();motion.reset();game.hero.test_direction=axis
   for tick in 80:
    await frames(1)
    max_vertices=maxi(max_vertices,motion.meshes[0].polygon.size())
    motion.render_pose(1.)
    if tick>30:
     for leg in 2:
      if motion.contacts[leg]["planted"] and not motion.last_clamped[leg] and motion.energy_current>.995:
       var error:float=motion.foot_rendered[leg].distance_to(motion.contacts[leg]["anchor"])
       max_plant_error=maxf(max_plant_error,error);plant_samples+=1
      var points:PackedVector2Array=motion.meshes[leg].polygon
      for quad in motion.meshes[leg].polygons:
       var area:float=0.
       for i in 4:area+=points[quad[i]].cross(points[quad[(i+1)%4]])
       var orientation:float=-1. if game.hero.ranged_rig.locomotion_mirrored else 1.
       if area*orientation<=.0001:
        if invalid_quads<3:print("MESH_DIAGNOSTIC ",character," ",axis," row=",game.hero.ranged_rig.locomotion_row," leg=",leg," quad=",quad," points=",[points[quad[0]],points[quad[1]],points[quad[2]],points[quad[3]]])
        invalid_quads+=1
   check("input_speed_"+str(character)+str(axis),absf(game.hero.velocity.length()-game.hero.movement_speed)<.01)
  check("no_node_growth_"+str(character),motion.meshes.size()==2 and max_vertices==21)
  motion.render_pose(0.);var before:Array=[motion.meshes[0].polygon.duplicate(),motion.meshes[1].polygon.duplicate()]
  motion.render_pose(.5);var half:Array=[motion.meshes[0].polygon.duplicate(),motion.meshes[1].polygon.duplicate()]
  motion.render_pose(1.);var after:Array=[motion.meshes[0].polygon.duplicate(),motion.meshes[1].polygon.duplicate()]
  check("subframe_mesh_motion_"+str(character),(before[0]!=half[0] and half[0]!=after[0]) or (before[1]!=half[1] and half[1]!=after[1]))
  game.hero.test_direction=Vector2.ZERO;await frames(40)
  check("settles_at_rest_"+str(character),game.hero.velocity==Vector2.ZERO and float(motion.contacts[0]["lift"])==0)
  game.interface.set_open(true);await frames(1);motion.render_pose(1.);before=[motion.meshes[0].polygon.duplicate(),motion.meshes[1].polygon.duplicate()]
  await frames(12);motion.render_pose(1.)
  check("pause_freezes_mesh_"+str(character),before[0]==motion.meshes[0].polygon and before[1]==motion.meshes[1].polygon)
 check("contact_samples_exist",plant_samples>20)
 check("feet_hold_ground_when_reachable",max_plant_error<.2)
 check("no_inverted_mesh_quads",invalid_quads==0)
 var result={"version":"0.0.8.1","passed":failures.is_empty(),"checks":checks,"failures":failures,"planted_samples":plant_samples,"max_plant_error_world_units":max_plant_error,"invalid_quads":invalid_quads}
 var file=FileAccess.open("res://docs/leg_acceptance_0081.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 print("LEGS_0081 ",JSON.stringify(result))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
