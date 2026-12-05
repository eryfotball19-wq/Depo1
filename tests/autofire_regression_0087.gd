extends SceneTree
const Clock=preload("res://scripts/attack_pose_clock.gd")
var game:Node
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func frames(n:int)->void:
 for i in n:await physics_frame
 await process_frame
func run()->void:
 var profile={"cooldown":.5,"release_times":[.12,.18,.24,.30,.36]}
 var clock=Clock.new();clock.begin(1,profile,"w0")
 var reentered:bool=false;var crossed:bool=false
 for i in 90:
  clock.advance(1./120.)
  for f in [0.,.25,.5,.75,1.]:
   var at:float=lerpf(clock.previous_age,clock.age,f);var state:Dictionary=clock.sample(f)
   if at>=.12 and at<=.36:reentered=reentered or state.a!="a2" or state.b!="a2"
   if at>.4:crossed=true
 check("one firing stance across all five releases",not reentered)
 check("visual clock continues after physics duration",crossed and clock.age>.5 and clock.sample(1.).a=="a1")
 clock.begin(2,profile,"a1");check("chained volley starts in existing stance",clock.chained and clock.sample(0.).a=="a1")
 clock.stop("a1");clock.advance(.2);check("disengage enters explicit exit",clock.leaving and clock.sample(1.).a=="a0")
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 for character in 8:
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
  game.hero.apply_build({}, {"projectile_count":4.,"attack_speed":3.});game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.DOWN*.15;game.hero.invulnerability=10000.
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);game.combat.clear_transients()
  for e in game.combat.targets:e.deactivate()
  var target=game.combat.targets[80];target.spawn(game.hero.position+Vector2(120,-60));target.state="chase";target.health=1000000.;target.max_health=1000000.
  var before:int=game.combat.released_projectiles;var hits:int=game.combat.total_hits
  var rewound:bool=false;var burst_reset:bool=false;var pose_before:String="";var id_before:int=-1
  var committed:Dictionary={};var view_flipped_inside:bool=false;var origin_errors:Array=[]
  var observer:Callable=func(_i:int,_d:Vector2):
   if not game.combat.active_projectiles.is_empty():origin_errors.append((game.combat.active_projectiles.back().pos as Vector2).distance_to(game.hero.last_release_origin))
  game.hero.attack_released.connect(observer)
  for tick in 120:
   target.position=game.hero.position+Vector2(150,0);target.render_previous=target.position;target.render_current=target.position
   game.combat.director.rebuild_impact_grid();await frames(1)
   var rig=game.hero.ranged_rig;rig.render_at(1.)
   var state:Dictionary=rig.rendered_pair;var pose:String=state.a if float(state.t)<.5 else state.b
   if game.hero.attacks_started==id_before and not game.hero.attack_active and pose=="a3" and (pose_before=="a0" or pose_before.begins_with("w")):rewound=true
   var c=rig.attack_clock
   if c.engaged and not c.leaving and c.age>=c.first_release and c.age<=c.last_release:
    var firing:Dictionary=c.sample(1.);burst_reset=burst_reset or firing.a!="a2" or firing.b!="a2"
   pose_before=pose;id_before=game.hero.attacks_started
  check("no finish rewind "+str(character),not rewound)
  check("no windup between projectiles "+str(character),not burst_reset)
  check("real automatic projectile emission "+str(character),game.combat.released_projectiles>before and game.combat.total_hits>hits)
  var maximum:float=0.
  for e in origin_errors:maximum=maxf(maximum,float(e))
  check("visible release socket remains physical origin "+str(character),not origin_errors.is_empty() and maximum<.01)
  game.hero.attack_released.disconnect(observer)
  # One target moves across canonical-facing sectors. It must not shake the
  # whole body repeatedly after the release-facing was committed for that volley.
  game.hero.test_direction=Vector2.ZERO
  for tick in 90:
   var angle:float=-.2-1.2*(.5+.5*sin(tick*.3))
   target.position=game.hero.position+Vector2.RIGHT.rotated(angle)*140.
   target.render_previous=target.position;target.render_current=target.position
   game.combat.director.rebuild_impact_grid();await frames(1)
   var rig=game.hero.ranged_rig
   if rig.release_view_committed and game.hero.attack_active:
    var key:int=game.hero.attacks_started
    var value:int=rig.aim_row*2+int(rig.aim_mirrored)
    if committed.has(key) and int(committed[key])!=value:view_flipped_inside=true
    committed[key]=value
  check("same target keeps volley facing "+str(character),not committed.is_empty() and not view_flipped_inside)
  game.combat.auto_enabled=false;game.hero.release_automatic_aim();game.hero.cancel_attack()
  await frames(50)
  check("target loss exits combat stance "+str(character),not game.hero.ranged_rig.attack_clock.engaged)
  game.combat.auto_enabled=true
 var report={"version":ProjectSettings.get_setting("application/config/version"),"passed":failures.is_empty(),"checks":checks,"failures":failures,"android_device_tested":false,"automatic_attacks_enabled":true}
 var file=FileAccess.open("res://docs/autofire_regression_0087.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("AUTO_REGRESSION_0087 ",checks.size()," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
