extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var metrics:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func clean(index:int)->void:
 game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
 game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT
 game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for e in game.combat.targets:e.deactivate()
 game.combat.clear_transients()
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 check("tested on actual Godot 4.7.2 binary",Engine.get_version_info()["major"]==4 and Engine.get_version_info()["minor"]==7 and Engine.get_version_info()["patch"]==2)
 check("fixed logical render resolution avoids native phone pixel inflation",ProjectSettings.get_setting("display/window/stretch/mode")=="viewport")
 for index in 8:
  clean(index);await frames(20)
  var rig=game.hero.ranged_rig;var mismatch:int=0;var gap:float=0.;var reads:int=0;var seams:Array=[];var largest_draw_step:float=0.
  for direction in [Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2(-1,1).normalized()]:
   game.hero.test_direction=direction
   game.hero.attack_cooldown=0.;game.hero.update_aim(Vector2.RIGHT);game.hero.try_attack(Vector2.RIGHT)
   for tick in 28:
    var previous_draw:float=rig.anticipation_current
    await frames(1)
    largest_draw_step=maxf(largest_draw_step,absf(rig.anticipation_current-previous_draw))
    if rig.aim_row!=rig.locomotion_row or rig.aim_mirrored!=rig.locomotion_mirrored:mismatch+=1
    var before:int=rig.compose_count;var transform:Transform2D=rig.upper.transform
    for i in 6:rig.muzzle();rig.render_muzzle();reads+=2
    check_pure(before==rig.compose_count and transform==rig.upper.transform,index)
    var seam:float=float(rig.rig_definitions[str(game.catalog[index]["id"])]["seam"])
    var belt:Vector2=Vector2(0,seam)*game.hero.pose_scale
    var source:Vector2=rig.upper_anchor_cached+belt/rig.upper.scale
    var displaced:Vector2=rig.deform_point(source,3.5,1.)
    gap=maxf(gap,(displaced-source).length()*rig.upper.scale.x)
    seams.append(gap)
  check("draw/release tension has no one-frame reset "+str(index),largest_draw_step<.35)
  check("socket queries never mutate rendering "+str(index),not impure_characters.has(index))
  var world_error:float=0.
  for fraction in [0.,.25,.5,.75,1.]:
   game.hero.render_presentation(fraction);rig.render_at(fraction);rig.leg_motion.render_pose(fraction)
   var expected:Transform2D=game.hero.motion_pose_previous.interpolate_with(game.hero.motion_pose_current,fraction)
   expected.origin+=game.hero.motion_root_previous.lerp(game.hero.motion_root_current,fraction)
   world_error=maxf(world_error,expected.origin.distance_to(game.hero.visual_root.global_position))
  check("subframe body uses exactly the shared foot clock "+str(index),world_error<.001)
  check("one chest and pelvis orientation "+str(index),mismatch==0)
  check("recoil and draw pin the belt "+str(index),gap<.02)
  check("single visible skinned upper body "+str(index),rig.upper_mesh.visible and rig.upper_mesh.polygon.size()==51 and not rig.previous_upper.visible)
  check("weapon proxy never draws a second weapon "+str(index),rig.upper.self_modulate.a==0)
  metrics.append({"character":index,"waist_displacement":gap,"view_mismatches":mismatch,"pure_socket_reads":reads})
 var sheets:Dictionary={}
 for e in game.combat.targets:
  for f in e.frames:sheets[f.atlas.get_instance_id()]=true
 check("all monster types share one atlas",sheets.size()==1)
 game.quality.level=0;game.quality.apply_level()
 check("smooth mode has no full-screen terrain shader",game.world.ground_art.material==null)
 game.quality.level=1;game.quality.apply_level()
 check("balanced mode has no full-screen terrain shader",game.world.ground_art.material==null)
 check("all active pool materials shared",game.combat.targets[0].sprite.material==game.combat.targets[95].sprite.material)
 clean(0);await frames(2)
 var target:Node2D=game.combat.targets[0];target.spawn(game.hero.position+Vector2(130,0));target.state="chase";target.health=5000.;target.max_health=5000.;target.set_art_opacity(1.)
 var at:Vector2=target.impact_position()-Vector2(16,0)
 var impulses:Array=[];game.combat.impact_happened.connect(func(value:float):impulses.append(value))
 game.combat.register_hit(target,1.,Vector2.RIGHT,"arrow",Color.WHITE,false,{},true,at)
 var effect:Dictionary={}
 for fx in game.combat.active_effects:
  if fx["kind"]=="impact":effect=fx;break
 check("normal hit does not shake camera",impulses.is_empty())
 check("impact starts at real projectile contact",not effect.is_empty() and (effect["pos"] as Vector2).distance_to(at)<.01)
 target.global_position+=Vector2(14,6);target.render_current=target.global_position;target.render_previous=target.global_position
 game.combat._process(0.)
 check("impact follows the same enemy",(effect["pos"] as Vector2).distance_to(at+Vector2(14,6))<.01)
 var last:Vector2=effect["pos"];target.deactivate();target.spawn(target.position+Vector2(50,0));game.combat._process(0.)
 check("old hit never follows a reused enemy slot",effect["pos"]==last)
 var report={"version":"0.0.8.2","engine":Engine.get_version_info()["string"],"passed":checks.size()-failures.size(),"total":checks.size(),"failures":failures,"checks":checks,"metrics":metrics}
 var f=FileAccess.open("res://docs/cohesion_0082.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("COHESION_0082 ",report["passed"],"/",report["total"]," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
var impure_characters:Dictionary={}
func check_pure(ok:bool,index:int)->void:
 if not ok and not impure_characters.has(index):
  impure_characters[index]=true;check("socket query mutates presentation "+str(index),false)
