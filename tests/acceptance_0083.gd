extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var release_errors:Array=[]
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
 game.hero.invulnerability=100000.;game.combat.auto_enabled=false
 game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for e in game.combat.targets:e.deactivate()
 game.combat.clear_transients()
func on_release(_index:int,_direction:Vector2)->void:
 if game.combat.active_projectiles.is_empty():return
 var shot:Dictionary=game.combat.active_projectiles.back()
 release_errors.append((shot.pos as Vector2).distance_to(game.hero.last_release_origin))
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.hero.attack_released.connect(on_release)
 check("actual requested engine 4.7.2",Engine.get_version_info().major==4 and Engine.get_version_info().minor==7 and Engine.get_version_info().patch==2)
 for index in 8:
  clean(index);await frames(14)
  var rig=game.hero.ranged_rig
  var side_only:bool=true
  var changes:int=rig.view_changes
  game.hero.test_direction=Vector2.LEFT
  await frames(1)
  check("reversal movement immediate "+str(index),game.hero.velocity.x< -game.hero.movement_speed*.99)
  for tick in 14:
   await frames(1)
   side_only=side_only and rig.aim_row==2
  check("horizontal reversal never detours through front/back "+str(index),side_only and rig.aim_mirrored and rig.view_changes==changes+1)
  changes=rig.view_changes
  for tick in 20:
   game.hero.test_direction=Vector2.RIGHT if tick%2==0 else Vector2.LEFT
   await frames(1)
  check("one-tick direction chatter does not flicker art "+str(index),rig.view_changes==changes)
  game.hero.test_direction=Vector2.DOWN;await frames(8)
  check("front view commits "+str(index),rig.aim_row==0)
  game.hero.test_direction=Vector2.UP;await frames(8)
  check("back view commits "+str(index),rig.aim_row==1)
  game.hero.test_direction=Vector2.ZERO;await frames(20)
  var position_before:Vector2=game.hero.position
  await frames(12)
  check("stop has no residual motion "+str(index),game.hero.position==position_before and game.hero.actual_velocity==Vector2.ZERO and game.hero.gait_energy<.01)
  # Real shots while moving; compare actual emitted projectile to the authored release socket.
  var enemy:Node=game.combat.targets[80]
  enemy.spawn(game.hero.position+Vector2(210,15));enemy.state="chase";enemy.health=100000.;enemy.max_health=100000.;enemy.set_art_opacity(1.)
  game.combat.director.rebuild_impact_grid();game.hero.test_direction=Vector2.DOWN*.3
  var before:int=release_errors.size();game.combat.auto_enabled=true
  await frames(90)
  check("moving attack produces actual projectiles "+str(index),release_errors.size()>before)
  var mismatch:float=0.
  for i in range(before,release_errors.size()):mismatch=maxf(mismatch,float(release_errors[i]))
  check("projectile starts at release socket "+str(index),mismatch<.01)
  var count:int=rig.compose_count;var transform:Transform2D=rig.surface.transform
  for tick in 20:rig.muzzle();rig.render_muzzle()
  check("socket reads do not mutate presentation "+str(index),rig.compose_count==count and rig.surface.transform==transform)
  var finite:bool=true
  for p in rig.surface.polygon:finite=finite and p.is_finite()
  check("complete body remains finite during moving attack "+str(index),finite and rig.surface.visible and not game.hero.body_sprite.visible)
 clean(0);await frames(4)
 var enemy=game.combat.targets[0]
 enemy.spawn(game.hero.position+Vector2(150,0));enemy.state="chase";enemy.health=10000.;enemy.max_health=10000.;enemy.hop_height=14.
 var at:Vector2=enemy.impact_position()
 game.combat.register_hit(enemy,1.,Vector2.RIGHT,"arrow",Color.WHITE,false,{},true,at)
 var fx:Dictionary={}
 for item in game.combat.active_effects:
  if item.kind=="impact":fx=item;break
 enemy.position+=Vector2(17,6);enemy.hop_height=23.;enemy.render_previous=enemy.global_position;enemy.render_current=enemy.global_position
 game.combat._process(0.)
 check("impact follows moving and hopping body",not fx.is_empty() and (fx.pos as Vector2).distance_to(at+Vector2(17,6-9))<.01)
 var last:Vector2=fx.pos
 enemy.deactivate();enemy.spawn(enemy.position+Vector2(100,0));game.combat._process(0.)
 check("impact never follows a recycled monster",fx.pos==last)
 # Compare the optimized separation query to exhaustive pairs at cell boundaries.
 var dir=game.combat.director
 for e in dir.enemies:e.deactivate()
 var actors:Array=[]
 for i in 30:
  var e=dir.enemies[i];e.spawn(Vector2(950+(i%6)*31,1400+(i/6)*29));e.state="chase";e.nav_direction=Vector2.RIGHT;actors.append(e)
 dir.rebuild_grid()
 var largest:float=0.;var brake_error:float=0.
 for e in actors:
  var expected:=Vector2.ZERO;var brake:float=1.
  for other in actors:
   if other==e:continue
   var offset:Vector2=e.position-other.position;var contact:float=e.radius+other.radius;var limit:float=contact+20.;var d:float=offset.length()
   if d>=limit:continue
   var push:Vector2=offset/d;var mass_ratio:float=float(other.stats.mass)/float(e.stats.mass)
   expected+=push*(1.-d/limit)*minf(3.,mass_ratio)*1.7
   if mass_ratio>=.35 and (-push).dot(e.nav_direction)>.25:brake=minf(brake,clampf((d-contact*.8)/(contact*.65),.04,1.))
  largest=maxf(largest,dir.separation(e).distance_to(expected.limit_length(1.65)))
  brake_error=maxf(brake_error,absf(e.crowd_brake-brake))
 check("spatial optimization preserves exhaustive separation and braking",largest<.0001 and brake_error<.0001)
 var report:Dictionary={"version":"0.0.8.3","engine":Engine.get_version_info().string,"passed":checks.size()-failures.size(),"total":checks.size(),"checks":checks,"failures":failures,"max_separation_error":largest,"android_device_tested":false}
 var f=FileAccess.open("res://docs/acceptance_0083.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
 print("ACCEPTANCE_0083 ",report.passed,"/",report.total," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);dir.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
