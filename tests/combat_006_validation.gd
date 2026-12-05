extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
var releases:Array[Vector2]=[]
func _initialize()->void:call_deferred("run")
func check(label:String,condition:bool)->void:
 checks.append({"name":label,"passed":condition})
 if not condition:failures.append(label);push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func clean(index:int=1)->void:
 game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
 game.hero.apply_build({},{});game.hero.current_health=game.hero.max_health;game.hero.invulnerability=0;game.hero.cancel_attack();game.hero.attack_cooldown=0
 game.hero.position=Vector2(1152,1628);game.hero.velocity=Vector2.ZERO;game.hero.actual_velocity=Vector2.ZERO;game.hero.rest_time=0
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.reset_physics_interpolation()
 game.combat.auto_enabled=false;game.combat.set_physics_process(false);game.combat.clear_transients();game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.director.alive_count=0;game.combat.director.kills=0;releases.clear()
func actor(kind:String,at:Vector2)->Node:
 for enemy in game.combat.targets:
  if enemy.kind==kind and not enemy.enabled:
   enemy.spawn(at);enemy.state="chase";enemy.update_art(0);return enemy
 return null
func overlap_sum(actors:Array)->float:
 var total:float=0.0
 for i in actors.size():
  for j in range(i+1,actors.size()):total+=maxf(0.0,actors[i].radius+actors[j].radius-actors[i].position.distance_to(actors[j].position))
 return total
func touch(at:Vector2,pressed:bool)->void:
 var event:=InputEventScreenTouch.new();event.index=9;event.position=at;event.pressed=pressed;root.push_input(event,true)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames(4)
 game.hero.attack_released.connect(func(_index:int,direction:Vector2):releases.append(direction))
 check("8 onayli karakter ve kamera korunur",game.catalog.size()==8 and game.CAMERA_ZOOM==.66 and game.world.WORLD_SIZE==Vector2(2304,3072))
 check("42 canavar ve 384 EXP sabit havuzu",game.combat.targets.size()==42 and game.pickups.items.size()==384)
 for index in 8:
  clean(index);game.hero.test_direction=Vector2.RIGHT;await frames(12)
  check("Yururken atis baslamaz %d"%index,not game.hero.try_attack(Vector2.LEFT) and not game.combat.request_attack())
  var count:int=game.hero.releases_emitted;await frames(18)
  check("Hareket boyunca hic mermi salinmaz %d"%index,game.hero.releases_emitted==count and not game.hero.attack_active)
  check("Tum govde ve yuruyus hizini korur %d"%index,game.hero.body_sprite.visible and not game.hero.upper_rig.visible and not game.hero.wizard_rig.visible and game.hero.actual_velocity.length()>game.hero.movement_speed*.95 and game.hero.facing_row==2)
  actor("moss_slime",game.hero.position+Vector2(-180,0))
  game.hero.test_direction=Vector2.ZERO
  check("Frenleme sirasinda atis baslamaz %d"%index,not game.combat.request_attack())
  await frames(14);game.hero.attack_cooldown=0
  check("Durunca otomatik atis baslar %d"%index,game.combat.request_attack())
  check("Hazirlik govdesi saldirinin basindan tutarli %d"%index,game.hero.unified_pose==(index in [1,5]))
  check("Durunca arkadaki dusmana otomatik doner %d"%index,game.hero.attack_direction.dot(Vector2.LEFT)>.98 and game.hero.body_sprite.flip_h)
  await frames(32)
  check("Durarak gercek mermi salinir %d"%index,game.hero.releases_emitted>count and not releases.is_empty() and releases[0].dot(Vector2.LEFT)>.98)
  game.hero.cancel_attack();game.hero.attack_cooldown=0;game.combat.request_attack();count=game.hero.releases_emitted
  game.hero.test_direction=Vector2.UP;await frames(35)
  check("Yurume baslayinca hazirlanan atis iptal %d"%index,not game.hero.attack_active and game.hero.releases_emitted==count and game.hero.facing_row==1)
 clean(1);await frames(15)
 var no_target_attacks:int=game.hero.attacks_started
 check("Dusman yokken bosa atis yapmaz",not game.combat.request_attack() and game.hero.attacks_started==no_target_attacks)
 var nearest=actor("moss_slime",game.hero.position+Vector2(-130,0));var second=actor("thorn_wolf",game.hero.position+Vector2(230,0));game.combat.aim_scan_clock=0
 game.combat.request_attack();check("En yakin uygun dusmana otomatik kilitlenir",game.combat.locked_target==nearest)
 nearest.receive_damage(10000,Vector2.LEFT);game.combat.request_attack();await frames(9);game.combat.request_attack()
 check("Hedef olunce diger dusmana otomatik gecer",game.combat.locked_target==second and game.hero.attack_active and game.hero.attack_direction.x>.9)
 var old_serial:int=second.spawn_serial;var release_count:int=game.hero.releases_emitted
 second.deactivate();second.spawn(game.hero.position+Vector2(210,0));second.state="chase";game.combat.request_attack()
 check("Havuzun eski yasamina ait kilit salim yapmaz",second.spawn_serial!=old_serial and not game.hero.attack_active and game.hero.releases_emitted==release_count)
 clean(1);await frames(15)
 game.hero.test_direction=Vector2.RIGHT;game.hero.velocity=Vector2.ZERO;game.hero.actual_velocity=Vector2.ZERO
 check("Duvara dayali hareket girdisi de atisi engeller",not game.hero.try_attack(Vector2.RIGHT))
 game.hero.test_direction=Vector2.ZERO;await frames(14);game.hero.attack_cooldown=0;game.hero.try_attack(Vector2.DOWN)
 var hitch_releases:int=game.hero.releases_emitted;game.hero.test_direction=Vector2.RIGHT;game.hero._physics_process(.30)
 check("Yavas karede hareket baslangici bekleyen mermiyi salmaz",game.hero.releases_emitted==hitch_releases and not game.hero.attack_active)
 clean(1);await frames(15)
 var foe=actor("thorn_wolf",game.hero.position+Vector2(-130,0));game.hero.facing_direction=Vector2.RIGHT;game.hero.attack_cooldown=0
 game.combat.request_attack();game.hero.attack_age=float(game.hero.profile["release_times"][0]);game.hero.show_attack_pose();game.combat.on_release(0,Vector2.LEFT)
 var shot:Dictionary={}
 for item in game.combat.projectiles:
  if item["active"]:shot=item;break
 check("Mermi otomatik kilitlenen hedefe gider",not shot.is_empty() and (shot["direction"] as Vector2).dot((foe.impact_position()-(shot["pos"] as Vector2)).normalized())>.999)
 check("Buyucu ve ruh gucu korunur",game.hero.combat_stats["attack"]>=34 and game.hero.combat_stats["attack_speed"]>=1.8)
 clean(5);check("Ruh pasifi korunur",game.hero.combat_stats["attack"]>=30 and game.hero.combat_stats["lifesteal"]==.06)
 foe=actor("moss_slime",game.hero.position+Vector2(220,0));var xp:int=game.run_build.experience;var mastery:int=game.progression.for_id("ruh_ustasi")["xp"]
 game.combat.register_hit(foe,10000,Vector2.RIGHT,"soul",Color.CYAN,false,game.hero.combat_stats)
 check("Olum yerde EXP olusturur, dogrudan kosu XP vermez",game.pickups.active_count==1 and game.pickups.total_dropped==24 and game.run_build.experience==xp)
 check("Kalici ustalik olumde korunur",game.progression.for_id("ruh_ustasi")["xp"]!=mastery or game.progression.for_id("ruh_ustasi")["level"]>1)
 game.combat.register_hit(foe,10000,Vector2.RIGHT,"soul",Color.CYAN,false,game.hero.combat_stats)
 check("Olude tekrar XP itemi olusmaz",game.pickups.active_count==1 and game.pickups.total_dropped==24)
 game.pickups._physics_process(.5)
 check("Uzaktaki EXP yerde kalir",game.pickups.active_count==1 and game.run_build.experience==xp)
 game.hero.position+=Vector2(210,0)
 for i in 20:game.pickups._physics_process(.0167)
 check("Yakinda gercek toplama XP verir",game.pickups.active_count==0 and game.run_build.experience==xp+24 and game.pickups.total_collected==24)
 game.pickups.collect(game.pickups.items[0]);check("Tek item bir kez sayilir",game.run_build.experience==xp+24)
 clean(1);await frames(10)
 for i in 5:game.pickups.drop(game.hero.position+Vector2(6*i,0),24)
 game.pickups._physics_process(.5);await frames(32)
 check("Toplanan EXP seviye atlatir",game.run_build.level==2 and game.run_build.experience==20 and game.run_build.pending==1)
 check("Yetenek sayfasi kendiliginden acilir",game.interface.level_up.visible and game.hero.frozen and game.interface.is_blocking() and not game.interface.skill_button.visible)
 check("Uc farkli gorsel kart sunulur",game.interface.level_up.cards.size()==3 and game.run_build.offer.size()==3 and game.run_build.offer[0]!=game.run_build.offer[1])
 var offer:Array=game.run_build.offer.duplicate();var timer:float=game.combat.director.elapsed;var at:Vector2=game.hero.position
 game.combat.director.set_physics_process(true);game.pickups.drop(at+Vector2(10,0),24);game.pickups._physics_process(.8);await frames(8);game.combat.director.set_physics_process(false)
 check("Secimde savas zaman ve EXP toplama durur",game.hero.position==at and game.combat.director.elapsed==timer and game.pickups.active_count==1)
 game.interface.back();check("Geri secimi silmeden menuye gider",game.interface.is_open and not game.interface.level_up.visible and game.run_build.pending==1)
 game.interface.set_open(false);await frames(32)
 check("Devamda ayni teklif geri gelir",game.interface.level_up.visible and game.run_build.offer==offer)
 var card:Button=game.interface.level_up.cards[0];var point:Vector2=card.get_global_rect().get_center();touch(point,true);await frames(2)
 check("Basma tek basina yetenek secmez",game.run_build.pending==1)
 touch(point,false);touch(point,true);touch(point,false);await frames(22)
 check("Dokunus tek yetenek secer ve oyuna doner",game.run_build.pending==0 and game.run_build.owned.size()==1 and not game.interface.level_up.visible and not game.hero.frozen)
 clean(1);game.pickups.drop(game.hero.position,420);game.pickups.collect_all();await frames(32)
 check("Coklu seviye secimleri siraya girer",game.run_build.level==4 and game.run_build.pending==3 and game.interface.level_up.visible)
 for i in 3:
  game.interface.level_up.cards[0].pressed.emit();await frames(40)
 check("Sirali secimler bittiginde savas devam eder",game.run_build.pending==0 and not game.interface.is_blocking())
 clean(1)
 for i in 400:game.pickups.drop(Vector2(500+i%20,500+i/20),1)
 check("EXP havuzu dolunca deger kaybetmeden birlestirir",game.pickups.active_count==384 and game.pickups.total_dropped==400 and game.pickups.merged_drops==16)
 game.pickups.collect_all();await frames(5)
 check("Birlestirilmis EXP eksiksiz toplanir",game.pickups.total_collected==400 and game.pickups.active_count==0)
 clean(1);var dir=game.combat.director;dir.spawning=false
 var group:Array=[]
 for i in 8:
  var member=actor("thorn_brute",Vector2(1080+i%4*20,1490+i/4*20));member.nav_direction=Vector2.DOWN;member.attack_cooldown=50;group.append(member)
 await frames(2)
 var initial_overlap:float=overlap_sum(group)
 for tick in 120:
  dir.rebuild_grid()
  for member in group:member.manual_update(1./60.,game.hero,Vector2.DOWN,dir.separation(member))
 var remaining_overlap:float=overlap_sum(group)
 check("Yogun grup ust uste binmeyi azaltir",remaining_overlap<initial_overlap*.40)
 check("Iri canavarlar icin genis yol alani hazir",dir.heavy_flow!=dir.flow and dir.boss_flow!=dir.heavy_flow and dir.boss_flow.blocked.count(1)>=dir.heavy_flow.blocked.count(1) and dir.heavy_flow.blocked.count(1)>dir.flow.blocked.count(1))
 clean(1);dir=game.combat.director;dir.spawning=false
 foe=actor("thorn_wolf",game.hero.position+Vector2(280,0));var start:Vector2=foe.position;dir.set_physics_process(true);await frames(35);dir.set_physics_process(false)
 check("Yumusak canavar hareketi oyuncuya yaklasir",foe.position.distance_to(game.hero.position)<start.distance_to(game.hero.position)-40)
 check("Canavar hizi sinirli",foe.locomotion_velocity.length()<=float(foe.stats["speed"])*1.01)
 var flow_count:int=dir.flow.rebuild_count
 for i in 100:dir.flow.update(.1,game.hero.position)
 check("Oyuncu ayni hucredeyken akis alani yeniden hesaplanmaz",dir.flow.rebuild_count==flow_count)
 foe.position=game.hero.position+Vector2(39,0);foe.state="chase";foe.attack_cooldown=0;var hp:float=game.hero.current_health
 foe.manual_update(.01,game.hero,Vector2.LEFT,Vector2.ZERO);check("Canavar once uyari verir",foe.state=="windup" and game.hero.current_health==hp)
 game.hero.position+=Vector2(0,35);foe.manual_update(.5,game.hero,Vector2.ZERO,Vector2.ZERO);check("Normal vurusun dar alanindan cikinca hasar alinmaz",game.hero.current_health==hp)
 await frames(2)
 var wall:Dictionary=game.world.obstacle_records[10];var params:=PhysicsTestMotionParameters2D.new();params.from=Transform2D(0,wall["test_point"]+Vector2(180,5));params.motion=Vector2(-180,-5);params.recovery_as_collision=true
 check("Canavar engel ustunden gecemez",PhysicsServer2D.body_test_motion(foe.get_rid(),params,PhysicsTestMotionResult2D.new()))
 clean(1);dir=game.combat.director;dir.spawning=false;dir.elapsed=104.99;dir._physics_process(.02)
 check("Bolum 1 muhafizi korunur",dir.boss_spawned and is_instance_valid(dir.boss) and dir.boss.max_health==1250)
 var walking_boss=dir.boss;await frames(2)
 var boss_start_distance:float=walking_boss.position.distance_to(game.hero.position)
 for tick in 2400:
  dir._physics_process(1./60.)
  if walking_boss.position.distance_to(game.hero.position)<150.:break
 check("Buyuk govdeli muhafiz oyuncuya ulasabilir",walking_boss.position.distance_to(game.hero.position)<150.)
 print("BOSS_NAV_006 start=",boss_start_distance," end=",walking_boss.position.distance_to(game.hero.position))
 var boss=dir.boss;boss.state="chase";game.combat.register_hit(boss,10000,Vector2.RIGHT,"ice",Color.CYAN,false,game.hero.combat_stats);await frames(32)
 check("Zaferde yerde kalan EXP kaybolmaz",dir.completed and game.pickups.active_count==0 and game.pickups.total_collected==360)
 check("Zaferden once son EXP yetenekleri acilir",game.chapter_finishing and game.run_build.pending>0 and game.interface.level_up.visible)
 var safety:int=0
 while game.run_build.pending>0 and safety<6:
  game.interface.level_up.cards[0].pressed.emit();await frames(40);safety+=1
 check("Son secimlerden sonra zafer ekrani acilir",not game.chapter_finishing and is_instance_valid(game.interface.victory) and game.interface.victory.visible)
 game.interface.victory_buttons[1].pressed.emit();await frames(3)
 check("Yeniden oyna temiz XP ve bolum baslatir",not dir.completed and game.run_build.level==1 and game.pickups.total_collected==0 and game.pickups.active_count==0 and not game.interface.is_blocking())
 var report={"engine":Engine.get_version_info()["string"],"passed":checks.size()-failures.size(),"total":checks.size(),"failures":failures,"checks":checks,"android_device_tested":false}
 var output=FileAccess.open("res://tests/combat_006_report.json",FileAccess.WRITE);output.store_string(JSON.stringify(report,"  "));output.close()
 print("COMBAT_006 ",report["passed"],"/",report["total"]," failures=",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);dir.set_physics_process(false);game.pickups.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
