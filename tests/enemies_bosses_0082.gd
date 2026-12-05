extends SceneTree
const Plan=preload("res://scripts/enemy_attack_plan.gd")
var game:Node
var checks:Array=[]
var failures:Array=[]
var origin:=Vector2(1152,1628)
func _initialize()->void:call_deferred("run")
func check(label:String,condition:bool)->void:
 checks.append({"name":label,"passed":condition})
 if not condition:failures.append(label);push_error(label)
func frames(count:int=2)->void:
 for i in count:await physics_frame
 await process_frame
func clean()->void:
 game.interface.set_open(true);game.select_character(1);game.reset_run();game.interface.set_open(false)
 game.hero.set_physics_process(false);game.combat.auto_enabled=false;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 game.hero.current_health=game.hero.max_health;game.hero.invulnerability=0.;game.hero.position=origin;game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 for e in game.combat.targets:e.deactivate()
 game.combat.director.alive_count=0;game.combat.director.spawning=false;game.combat.clear_transients()
func actor(kind:String,offset:Vector2)->Node:
 for e in game.combat.targets:
  if e.kind==kind and not e.enabled:
   e.spawn(origin+offset);e.state="chase";e.attack_cooldown=0.;return e
 return null
func simulate(e:Node,seconds:float)->void:
 for i in ceili(seconds*60.):
  game.hero.invulnerability=0.
  e.manual_update(1./60.,game.hero,(game.hero.position-e.position).normalized(),Vector2.ZERO)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 for kind in ["moss_slime","thorn_wolf","thorn_brute"]:
  clean();var e=actor(kind,Vector2(-80 if kind=="thorn_brute" else -125,0));await frames()
  var hp:float=game.hero.current_health
  e.manual_update(.01,game.hero,Vector2.RIGHT,Vector2.ZERO)
  check(kind+" warns before damage",e.state=="windup" and game.hero.current_health==hp)
  var locked:Dictionary=e.attack_plan.duplicate(true)
  game.hero.position=origin+Vector2(0,150);await frames();simulate(e,.30)
  check(kind+" warning geometry stays committed",e.attack_plan==locked)
  simulate(e,1.);check(kind+" dodge leaves marked area safely",game.hero.current_health==hp)
  clean();e=actor(kind,Vector2(-80 if kind=="thorn_brute" else -125,0));await frames()
  e.begin_attack(game.hero);simulate(e,float(e.attack_plan["windup"])+float(e.attack_plan["duration"])+.04)
  check(kind+" attack damages a stationary target once",e.contact_hits==1 and game.hero.current_health<game.hero.max_health)
  hp=game.hero.current_health;game.hero.position=e.position;await frames();simulate(e,.20)
  check(kind+" recovery has no hidden contact damage",game.hero.current_health==hp and e.locomotion_velocity.length()<.1 and e.state=="recover")
 clean();var boss=actor("thorn_brute",Vector2(-180,0));boss.promote_boss();await frames()
 boss.begin_attack(game.hero);var saved:Dictionary=boss.attack_plan.duplicate(true)
 boss.receive_damage(510.,Vector2.RIGHT,100.)
 check("boss phase threshold reached",boss.boss_phase==2)
 check("phase change cannot shorten a committed warning",boss.attack_plan==saved and boss.state=="windup")
 check("boss windup does not take recovery bonus",boss.health==1060.-game.Stats.damage_after_armor(510.,35.,.75))
 boss.state="recover";var before:float=boss.health;boss.receive_damage(100.,Vector2.ZERO,100.)
 check("boss recovery rewards counterattack",is_equal_approx(before-boss.health,game.Stats.damage_after_armor(115.,35.,.75)))
 var patterns:Dictionary={}
 for phase in [1,2,3]:
  boss.boss_phase=phase
  for index in 4:
   boss.attack_index=index;var p:Dictionary=Plan.build(boss,origin);patterns[p["mode"]]=true
   check("guardian warning minimum %d %d"%[phase,index],float(p["windup"])>=1.05)
 check("guardian offers four distinct attacks",patterns.size()==4 and patterns.has_all(["slam","rush","cascade","wave"]))
 clean();boss=actor("thorn_brute",Vector2(-180,0));boss.promote_boss();boss.boss_phase=3;boss.attack_index=0;await frames()
 boss.begin_attack(game.hero);game.hero.position=boss.position+Vector2(80,0);await frames()
 var hp:float=game.hero.current_health;simulate(boss,2.05)
 check("wave inner safe zone is actually safe",game.hero.current_health==hp)
 clean();boss=actor("thorn_brute",Vector2(-200,0));boss.promote_boss();boss.boss_phase=3;boss.attack_index=0;await frames()
 boss.begin_attack(game.hero);simulate(boss,2.05)
 check("expanding wave hits once across successive frames",boss.contact_hits==1)
 clean();boss=actor("thorn_brute",Vector2(-180,0));boss.promote_boss();boss.boss_phase=2;boss.attack_index=1;await frames()
 boss.begin_attack(game.hero);game.hero.position+=Vector2(0,230);await frames()
 var strikes:Array=[];boss.attack_executed.connect(func(at:Vector2,radius:float):strikes.append([at,radius]))
 simulate(boss,1.18);check("cascade first strike precedes remaining two",strikes.size()==1 and boss.fired_zones.size()==1)
 simulate(boss,.39);check("cascade second strike is delayed",strikes.size()==2)
 simulate(boss,.40);check("cascade emits exactly three strikes",strikes.size()==3)
 clean();boss=actor("thorn_brute",Vector2(-180,0));boss.promote_boss();await frames();boss.begin_attack(game.hero)
 var warning_age:float=boss.attack_age;var at:Vector2=boss.position
 game.combat.director.set_physics_process(true);game.interface.set_open(true);await frames(20)
 check("pause freezes boss attack and movement",boss.attack_age==warning_age and boss.position==at)
 game.combat.director.set_physics_process(false)
 clean();var wolf=actor("thorn_wolf",Vector2(-220,0));await frames()
 var wall:=StaticBody2D.new();wall.collision_layer=1;wall.collision_mask=0;var shape:=CollisionShape2D.new();var box:=RectangleShape2D.new();box.size=Vector2(20,180);shape.shape=box;wall.add_child(shape);wall.position=origin+Vector2(-100,0);game.add_child(wall);await frames()
 wolf.begin_attack(game.hero);simulate(wolf,1.)
 check("rush stops at physical wall",wolf.position.x<origin.x-110.)
 check("rush cannot damage through wall",wolf.contact_hits==0 and game.hero.current_health==game.hero.max_health)
 wall.queue_free();await frames()
 clean();var dir=game.combat.director;dir.elapsed=64.99;dir._physics_process(.02)
 check("alpha appears at 65 seconds",dir.mini_boss_spawned and is_instance_valid(dir.mini_boss) and dir.mini_boss.boss_role=="alpha")
 var alpha=dir.mini_boss;alpha.state="chase";alpha.receive_damage(10000,Vector2.RIGHT,100.)
 check("alpha defeat does not end the chapter",not dir.completed and game.pickups.total_dropped==160)
 dir.elapsed=104.99;dir._physics_process(.02)
 check("guardian appears at 105 seconds",dir.boss_spawned and is_instance_valid(dir.boss) and dir.boss.boss_role=="guardian")
 dir.boss.state="chase";dir.boss.begin_attack(game.hero);dir.boss.receive_damage(10000,Vector2.RIGHT,100.)
 check("death removes all pending hazards",dir.boss.attack_plan.is_empty() and dir.boss.fired_zones.is_empty() and dir.completed)
 dir.reset();check("replay clears both boss identities",not dir.boss_spawned and not dir.mini_boss_spawned and dir.boss==null and dir.mini_boss==null)
 for e in dir.enemies:
  if e.enabled:e.deactivate()
 dir.alive_count=0
 for i in 10:
  var e=actor("moss_slime",Vector2(-120+i*23,120));e.attack_cooldown=0.
 dir.rebuild_grid();dir._physics_process(.01)
 var count:int=0
 for e in dir.enemies:
  if e.alive and e.state=="windup":count+=1
 check("crowd attack budget limits simultaneous warnings",count>0 and count<=5)
 var report={"version":"0.0.8.2","passed":checks.size()-failures.size(),"total":checks.size(),"failures":failures,"checks":checks,"android_device_tested":false}
 var file=FileAccess.open("res://docs/enemies_bosses_0082.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("ENEMIES_BOSSES_0082 ",report["passed"],"/",report["total"]," failures=",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);dir.set_physics_process(false);game.pickups.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
