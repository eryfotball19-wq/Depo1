extends SceneTree
const Spring=preload("res://scripts/motion_spring.gd")
var game:Node
var checks:Array=[]
var failures:Array=[]
var traces:Array=[]
var releases:Array=[]
const ORIGIN=Vector2(1152,1628)
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func clean(index:int)->void:
 game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false);game.hero.position=ORIGIN;game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for e in game.combat.targets:e.deactivate()
 game.combat.clear_transients()
func run()->void:
 var sixty:=Vector2(0.,0.);var one_twenty:=Vector2(0.,0.)
 for i in 30:sixty=Spring.scalar(sixty.x,sixty.y,1.,24.,1./60.)
 for i in 60:one_twenty=Spring.scalar(one_twenty.x,one_twenty.y,1.,24.,1./120.)
 check("closed form spring agrees at 60 and 120 steps",sixty.distance_to(one_twenty)<.0001)
 var wrap:Vector2=Spring.heading(PI-.02,0.,-PI+.02,27.,28.,1./60.)
 check("heading crosses angular seam by shortest route",absf(wrapf(wrap.x-(PI-.02),-PI,PI))<.02)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.hero.attack_released.connect(func(_index:int,_direction:Vector2):
  var rig=game.hero.ranged_rig
  releases.append({"alpha":rig.upper_mesh.modulate.a,"ghost":rig.previous_upper.visible,"frame":game.hero.attack_frame_index%4,"correction":rig.last_release_correction}))
 for index in 8:
  clean(index);game.hero.test_direction=Vector2.RIGHT;await frames(28)
  var rig=game.hero.ranged_rig;var motion=rig.leg_motion
  var largest:float=0.;var all_settled:bool=true;var bridged:bool=true
  for target in [Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2.RIGHT]:
   var previous:float=rig.display_heading;var initial:float=previous;var views:Dictionary={};game.hero.test_direction=target
   for tick in 24:
    await frames(1)
    largest=maxf(largest,absf(wrapf(rig.display_heading-previous,-PI,PI)));previous=rig.display_heading
    views[rig.aim_row*2+int(rig.aim_mirrored)]=true
   if absf(wrapf(target.angle()-initial,-PI,PI))>2.7 and views.size()<2:bridged=false
   if absf(wrapf(rig.display_heading-target.angle(),-PI,PI))>.015:all_settled=false
  check("visual turn step bounded "+str(index),largest<.65)
  check("turn traverses intermediate view "+str(index),bridged)
  check("turn settles on requested facing "+str(index),all_settled)
  check("movement remains immediate "+str(index),absf(game.hero.velocity.length()-game.hero.movement_speed)<.01)
  game.hero.test_direction=Vector2.ZERO;await frames(30)
  check("turn blend settles without persistent ghost "+str(index),not rig.previous_upper.visible and is_equal_approx(rig.upper_mesh.modulate.a,1.))
  var reach_count:int=0;var clamped:int=0;var contact_error:float=0.
  for target in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
   game.hero.position=ORIGIN;motion.reset();game.hero.test_direction=target;await frames(30)
   for tick in 45:
    await frames(1);motion.render_pose(1.)
    for leg in 2:
     if not motion.contacts[leg]["planted"]:continue
     reach_count+=1
     if motion.last_clamped[leg]:clamped+=1
     else:contact_error=maxf(contact_error,motion.foot_rendered[leg].distance_to(motion.contacts[leg]["anchor"]))
  check("stance samples cover real movement "+str(index),reach_count>30)
  check("reachable contacts hold ground "+str(index),contact_error<.20)
  check("straight travel does not constantly stretch leg "+str(index),float(clamped)/maxi(1,reach_count)<.15)
  game.hero.test_direction=Vector2.ZERO;await frames(30);rig.kick();var peak:float=0.
  for tick in 24:await frames(1);peak=maxf(peak,rig.recoil)
  check("weapon recoil visible and bounded "+str(index),peak>.65 and peak<=3.5 and rig.recoil<.10)
  game.hero.attack_cooldown=0.;game.hero.update_aim(Vector2.LEFT);game.hero.try_attack(Vector2.LEFT);await frames(30)
  var angle:float=rig.display_heading;var upper_pos:Vector2=rig.upper.position;var blend:float=rig.blend_age
  game.interface.set_open(true);await frames(12)
  check("pause freezes heading recoil and pose blending "+str(index),rig.display_heading==angle and rig.upper.position==upper_pos and rig.blend_age==blend)
  traces.append({"hero":index,"max_heading_step_radians":largest,"planted_samples":reach_count,"clamped_samples":clamped,"max_reachable_contact_error":contact_error,"recoil_peak_world_units":peak})
 check("release samples exist",releases.size()>=8)
 var release_safe:bool=true
 for event in releases:
  if event["alpha"]<.999 or event["ghost"] or event["frame"]!=2 or event["correction"]>.15:release_safe=false
 check("release keeps the visible authored weapon pose aligned",release_safe)
 game.interface.set_open(false);game.combat.clear_transients();await frames(2)
 check("cleared energy sprites do not linger",game.combat.energy_art.previous_visible==0)
 check("energy shaders remain four shared materials",game.combat.energy_art.materials.size()==4)
 var report={"version":"0.0.8.2","passed":checks.size()-failures.size(),"total":checks.size(),"checks":checks,"failures":failures,"characters":traces,"release_samples":releases,"android_device_tested":false}
 var f=FileAccess.open("res://docs/motion_polish_0082.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("MOTION_POLISH_0082 ",report["passed"],"/",report["total"]," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
