extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
const ORIGIN=Vector2(1152,1628)
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func clean()->void:
 game.interface.set_open(true);game.reset_run();game.interface.set_open(false);game.hero.position=ORIGIN;game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for e in game.combat.targets:e.deactivate()
 game.combat.director.alive_count=0;game.combat.director.spawning=false;game.combat.clear_transients()
 game.hero.current_health=game.hero.max_health;game.hero.invulnerability=10000
func actor(kind:String,offset:Vector2)->Node:
 for e in game.combat.targets:
  if e.kind==kind and not e.enabled:
   e.spawn(ORIGIN+offset);e.state="chase";e.set_art_opacity(1.);e.attack_cooldown=999.;return e
 return null
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0;clean();await frames(2)
 var material_ids:Dictionary={};var frame_ids:Dictionary={}
 for e in game.combat.targets:
  material_ids[e.hit_material.get_instance_id()]=true
  for f in e.frames:frame_ids[f.get_instance_id()]=true
 check("one shared monster material",material_ids.size()==1)
 check("only 36 immutable atlas frame resources",frame_ids.size()==36)
 for entry in [["moss_slime",36.],["thorn_wolf",62.],["thorn_brute",168.]]:
  var e=actor(entry[0],Vector2(-160,0));check("rebalanced hp "+entry[0],e.max_health==entry[1]);e.begin_attack(game.hero);e.update_art(0.)
  check("no floor targeting canvas for "+entry[0],not e.status.visible)
  e.deactivate()
 var a=actor("moss_slime",Vector2(-180,0));var b=actor("moss_slime",Vector2(180,0));a.receive_damage(2.,Vector2.ZERO,0.,0.,.5,1.);a.update_art(0.);b.update_art(0.)
 check("shared material keeps individual hurt/chill tint",a.sprite.self_modulate!=b.sprite.self_modulate and a.hit_material==b.hit_material)
 a.flash_age=2.;a.slow_timer=0.;a.update_art(0.)
 check("old health bars disappear instead of persisting",not a.status.visible)
 a.set_art_opacity(.25);check("opacity is individual",a.sprite.self_modulate.a==.25 and b.sprite.self_modulate.a==1.)
 a.deactivate();b.deactivate()
 var alpha=actor("thorn_wolf",Vector2(-250,0));alpha.promote_alpha();check("alpha hp 460",alpha.max_health==460.);alpha.deactivate()
 var boss=actor("thorn_brute",Vector2(-250,0));boss.promote_boss();check("guardian hp 1060",boss.max_health==1060.);boss.deactivate()
 clean();await frames(2)
 var dir=game.combat.director
 for angle in [-.60,0.,.60]:actor("moss_slime",Vector2.RIGHT.rotated(angle)*41.)
 dir.alive_count=3;game.hero.test_direction=Vector2.RIGHT;dir.set_physics_process(true)
 await frames(100);dir.set_physics_process(false)
 check("small crowd opens an escape path",dir.crowd_releases>0 and game.hero.position.x>ORIGIN.x+45.)
 print("CROWD_RELEASE_0082 distance=",game.hero.position.distance_to(ORIGIN)," releases=",dir.crowd_releases)
 clean();await frames(2)
 for angle in [-.6,0.,.6]:actor("thorn_brute",Vector2.RIGHT.rotated(angle)*57.)
 game.hero.input_direction=Vector2.RIGHT;game.hero.actual_velocity=Vector2.ZERO
 for i in 30:dir.relieve_crowd(1./60.)
 var immovable:bool=true
 for e in dir.enemies:
  if e.alive and e.push_velocity.length_squared()>0.:immovable=false
 check("heavies are not displaced by crowd escape",immovable and dir.crowd_releases==0)
 clean();game.hero.test_direction=Vector2.ZERO;game.hero.set_physics_process(false)
 var maxima:Array=[]
 for wave in 3:
  dir.reset();dir.spawning=true;dir.boss_spawned=true;dir.mini_boss_spawned=true;dir.elapsed=wave*35.;game.hero.invulnerability=10000
  var maximum:int=0
  for tick in 1500:
   dir._physics_process(1./60.);maximum=maxi(maximum,dir.alive_count)
  maxima.append(maximum);check("wave population cap "+str(wave+1),maximum==28+12*wave)
 dir.boss_spawned=false;dir.mini_boss_spawned=false;dir.elapsed=104.99;dir._physics_process(.02)
 check("both boss slots remain available under saturation",dir.boss_spawned and dir.mini_boss_spawned)
 check("pool stays bounded at 96",dir.enemies.size()==96)
 var finite:bool=true
 for e in dir.enemies:
  if not e.position.is_finite() or not e.velocity.is_finite():finite=false
 check("crowd remains finite",finite)
 var report={"version":"0.0.8.2","passed":checks.size()-failures.size(),"total":checks.size(),"checks":checks,"failures":failures,"population_maxima":maxima,"android_device_tested":false}
 var file=FileAccess.open("res://docs/performance_balance_0082.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("PERFORMANCE_BALANCE_0082 ",report["passed"],"/",report["total"]," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);dir.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
