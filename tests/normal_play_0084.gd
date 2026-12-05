extends SceneTree
## Only movement inputs and the three legitimate perk buttons are automated.
## Health, damage, spawns, rewards and chapter time use the normal game rules.
var game:Node
var clock:float=0.0
var finish_clock:float=0.0
var card_clock:float=0.0
var escape_until:float=0.0
var escape_direction:=Vector2.ZERO
var picks:Array=[]
var events:Array=[]
var samples:Array=[]
var done:bool=false
var caption:Label
var level_shot:bool=false
var boss_route:RefCounted
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 boss_route=load("res://scripts/flow_field.gd").new();boss_route.build(game.world)
 Engine.max_fps=0;game.select_character(int(OS.get_environment("PILOT_CHARACTER")) if not OS.get_environment("PILOT_CHARACTER").is_empty() else 1);game.reset_run();game.run_build.rng.seed=600006;game.interface.set_open(false);game.hero.test_input_enabled=true
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 caption=game.interface.make_label("0.0.8.4 · Normal kurallar · Hareket/kart seçimi otomatik",13,Color("e4d8a3"),true);caption.position=Vector2(90,1232);game.interface.root.add_child(caption)
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta
 var limit:float=float(OS.get_environment("PILOT_DURATION")) if not OS.get_environment("PILOT_DURATION").is_empty() else 24.0
 if clock>limit:done=true;finish();return false
 var ui=game.interface;var hero=game.hero;var director=game.combat.director
 if ui.level_up.visible:
  hero.test_direction=Vector2.ZERO;card_clock+=delta
  if not level_shot and card_clock>.75 and DisplayServer.get_name()!="headless":level_shot=true;save_shot("normal-perks.png")
  if card_clock>1.65 and not ui.level_up.busy:
   var rank=["force","haste","expanse","focus","execution","piercing","breaker","renewal","siphon","vitality","evasion","impact","flight","reach","stride","multishot"]
   if hero.current_health<hero.max_health*.65:rank=["renewal","siphon","vitality"]+rank
   for id in rank:
    var index:int=game.run_build.offer.find(id)
    if index>=0:
     picks.append(id);events.append({"type":"perk","video_time":clock,"game_time":director.elapsed,"id":id});ui.level_up.cards[index].pressed.emit();card_clock=0;break
  return false
 card_clock=0
 if director.completed or game.run_ended:
  hero.test_direction=Vector2.ZERO;caption.hide();finish_clock+=delta
  if finish_clock>3.:done=true;finish()
  return false
 if samples.is_empty() or float(samples.back()["time"])<clock-10.:
  samples.append({"time":clock,"game_time":director.elapsed,"hp":hero.current_health,"kills":director.kills,"level":game.run_build.level,"exp_on_ground":game.pickups.active_count})
 var danger:float=INF;var repulsion:=Vector2.ZERO;var telegraph:bool=false
 for enemy in director.enemies:
  if not enemy.can_target():continue
  var offset:Vector2=hero.position-enemy.position;var distance:float=offset.length()
  var reach:float=170. if enemy.is_boss else (125. if enemy.kind=="thorn_brute" else 98.)
  danger=minf(danger,distance-reach)
  if distance<280.:repulsion+=offset.normalized()*pow(1.-distance/280.,2)*2.8
  if enemy.state=="windup" and hero.position.distance_squared_to(enemy.attack_center)<pow(enemy.attack_hit_radius()+15.,2):telegraph=true
 if danger<0 or telegraph or clock<escape_until:
  if clock>=escape_until:
   var toward_center:Vector2=(Vector2(1152,1628)-hero.position)/600.
   escape_direction=safe_direction((repulsion+toward_center*.75).normalized());escape_until=clock+.40
  hero.test_direction=escape_direction;return false
 if is_instance_valid(director.boss) and director.boss.can_target():
  var boss=director.boss
  if hero.position.distance_to(boss.position)>460. or not game.combat.visible_target(boss,hero.position+Vector2(0,-52)):
   boss_route.update(delta,boss.position)
   hero.test_direction=safe_direction(boss_route.direction(hero.position,boss.position));return false
 var angle:float=director.elapsed*.24
 var destination:Vector2=Vector2(1152,1628)+Vector2(cos(angle)*450.,sin(angle)*420.)
 var best:float=300.*300.
 for item in game.pickups.items:
  if not item["active"] or item["flying"]:continue
  var at:Vector2=item["pos"];var d:float=hero.position.distance_squared_to(at)
  if d<best and d>50.*50.:
   var safe:bool=true
   for enemy in director.enemies:
    if enemy.can_target() and enemy.position.distance_squared_to(at)<90.*90.:safe=false;break
   if safe and not hero.test_move(hero.global_transform,(at-hero.position).limit_length(100.)):best=d;destination=at
 hero.test_direction=safe_direction((destination-hero.position).normalized())
 return false
func safe_direction(desired:Vector2)->Vector2:
 if desired.length_squared()<.01:desired=Vector2.RIGHT
 for angle in [0.0,.55,-.55,1.1,-1.1,1.65,-1.65,PI]:
  var direction:Vector2=desired.rotated(angle)
  if game.world.walk_rect.grow(-35).has_point(game.hero.position+direction*90.) and not game.hero.test_move(game.hero.global_transform,direction*85.):return direction
 return -desired
func save_shot(name:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("REPAIR_PREVIEW").path_join(name))
func finish()->void:
 var result={"completed":game.combat.director.completed,"game_seconds":game.combat.director.elapsed,"video_seconds":clock,"kills":game.combat.director.kills,"health":game.hero.current_health,"max_health":game.hero.max_health,"level":game.run_build.level,"collected_exp":game.pickups.total_collected,"selected_perks":picks,"events":events,"samples":samples,"damage_boost_cheat":false,"invulnerability_cheat":false,"piloted_input":true,"random_seed":600006,"boss_health":game.combat.director.boss.health if is_instance_valid(game.combat.director.boss) else -1,"boss_position":str(game.combat.director.boss.position) if is_instance_valid(game.combat.director.boss) else "none"}
 var brief:Dictionary=result.duplicate();brief.erase("events");brief.erase("samples");print("NORMAL_PLAY_0084 ",JSON.stringify(brief))
 var output:String=OS.get_environment("REPAIR_PREVIEW")
 if not output.is_empty():
  var f=FileAccess.open(output.path_join("normal_play_0084.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
  if DisplayServer.get_name()!="headless":await save_shot("normal-play.png")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if result["completed"] or OS.get_environment("PILOT_PREVIEW_ONLY")=="1" else 1)
