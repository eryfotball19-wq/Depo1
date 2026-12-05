extends SceneTree
var game:Node
var clock:float=0.
var segment:int=-1
var local_clock:float=0.
var done:bool=false
var caption:Label
var tag:Label
var card_clock:float=0.
var boss:Node
var saved:Dictionary={}
var events:Array=[]
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 caption=game.interface.make_label("",19,Color("f4e4b2"),true);caption.position=Vector2(24,1140);caption.size=Vector2(672,60);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;game.interface.root.add_child(caption)
 tag=game.interface.make_label("",13,Color("c3d7cc"));tag.position=Vector2(25,1214);tag.size=Vector2(670,42);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;game.interface.root.add_child(tag)
 game.quality.mode=1;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
func reset_scene(character:int)->void:
 game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
func change_segment(index:int)->void:
 segment=index;local_clock=0.;boss=null
 if index==0:
  reset_scene(0);caption.text="0.0.8 · TEMİZ SAVAŞ EKRANI";tag.text="Normal oyun kuralları · hareket ve yetenek seçimi otomatik";return
 reset_scene(1 if index==1 else 7)
 game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation()
 var dir=game.combat.director;dir.spawning=false
 for e in dir.enemies:e.deactivate()
 dir.alive_count=0;game.combat.clear_transients()
 if index==1:
  var kinds:Array=["moss_slime","moss_slime","thorn_wolf","moss_slime","thorn_wolf","thorn_brute"]
  for i in 36:
   var kind:String=kinds[i%6];var actor:Node
   for e in dir.enemies:
    if e.kind==kind and not e.enabled:actor=e;break
   var offset:Vector2=Vector2.RIGHT.rotated(float(i)*2.399963)*(43. if i<6 else 140.+float(i%5)*23.)
   actor.spawn(game.hero.position+offset);actor.state="chase";actor.set_art_opacity(1.);dir.alive_count+=1
  caption.text="KALABALIKTA HAREKET · 36 DÜŞMAN"
  tag.text="Kontrollü yerleşim · normal can ve hasar\nÖlümsüzlük veya hasar artışı kullanılmadı"
 else:
  for e in dir.enemies:
   if e.kind=="thorn_brute" and not e.enabled:boss=e;break
  boss.spawn(game.hero.position+Vector2(0,-205));boss.promote_boss();boss.boss_phase=3;boss.health=boss.max_health*.28;boss.attack_index=0;boss.state="chase";boss.attack_cooldown=.35;boss.set_art_opacity(1.)
  dir.boss=boss;dir.boss_spawned=true;dir.mini_boss_spawned=true;dir.alive_count=1
  caption.text="BOSS · HEDEF ÇİZGİLERİ KALDIRILDI"
  tag.text="Kontrollü yerleşim ve evre seçimi · temel can / hasar\nHazırlık: beden hareketi, renk ve ses"
func safe_direction(direction:Vector2)->Vector2:
 for angle in [0.,.55,-.55,1.1,-1.1,1.65,-1.65,PI]:
  var d:Vector2=direction.rotated(angle)
  if not game.hero.test_move(game.hero.global_transform,d*70.):return d
 return direction
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;local_clock+=delta
 if clock>=46.:done=true;finish.call_deferred();return false
 var next:int=0 if clock<24. else (1 if clock<34. else 2)
 if next!=segment:change_segment(next)
 if game.interface.level_up.visible:
  card_clock+=delta
  if card_clock>.60 and not game.interface.level_up.busy:game.interface.level_up.cards[0].pressed.emit();card_clock=0.
  return false
 if segment==0:
  var destination:=Vector2(1152,1628)+Vector2.RIGHT.rotated(local_clock*.25)*360.
  var desired:Vector2=(destination-game.hero.position).normalized()
  var repulsion:=Vector2.ZERO
  for e in game.combat.targets:
   if not e.can_target():continue
   var offset:Vector2=game.hero.position-e.position
   var distance:float=offset.length()
   if distance<130.:repulsion+=offset/maxf(1.,distance)*(1.-distance/130.)*1.6
  game.hero.test_direction=safe_direction((desired+repulsion).normalized())
  if local_clock>15.:shot("normal_play")
 elif segment==1:
  game.hero.test_direction=Vector2.RIGHT
  if local_clock>.5:shot("crowd_start")
  if local_clock>4.:shot("crowd_escape")
 else:
  game.hero.test_direction=Vector2.ZERO
  if is_instance_valid(boss) and boss.alive and not boss.attack_plan.is_empty():
   var p:Dictionary=boss.attack_plan
   if p["mode"]=="wave":game.hero.test_direction=(boss.position-game.hero.position).normalized() if game.hero.position.distance_to(boss.position)>82. else Vector2.ZERO
   elif p["mode"]=="rush":game.hero.test_direction=(p["direction"] as Vector2).orthogonal()
   elif boss.state=="windup":game.hero.test_direction=Vector2.RIGHT
   if boss.state=="windup":shot("boss_anticipation")
   if boss.state=="active" and boss.active_age>.2:shot("boss_active")
 return false
func shot(key:String)->void:
 if saved.has(key) or DisplayServer.get_name()=="headless":return
 saved[key]=true;save_shot.call_deferred(key)
func save_shot(key:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SHOWCASE_DIR").path_join(key+".png"))
func finish()->void:
 var report={"version":"0.0.8","duration":clock,"normal_rules_seconds":24,"controlled_crowd_seconds":10,"controlled_boss_seconds":12,"normal_damage_and_health":true,"android_device_tested":false,"screenshots":saved.keys()}
 var file=FileAccess.open("res://docs/showcase_0080.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
