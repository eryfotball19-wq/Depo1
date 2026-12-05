extends SceneTree
## Controlled real combat recording. Health overrides are disclosed on screen.
var game:Node
var clock:float=0.
var age:float=0.
var segment:int=-1
var done:bool=false
var title:Label
var tag:Label
var target:Node
var target_home:=Vector2.ZERO
var saved:Dictionary={}
var results:Array=[]
var hits_before:int=0
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.set_process(false);game.interface.root.hide()
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.hero.attack_released.connect(func(_index:int,_direction:Vector2):
  var key:String=str(segment)+"release"
  if segment>=0 and segment<8 and not saved.has(key):saved[key]=true;screenshot.call_deferred(key))
 var layer:=CanvasLayer.new();root.add_child(layer)
 title=game.interface.make_label("",23,Color("f7e3b2"),true);title.position=Vector2(18,55);title.size=Vector2(684,110);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(title)
 tag=game.interface.make_label("",15,Color("d7e6dc"));tag.position=Vector2(24,1150);tag.size=Vector2(672,110);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(tag)
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;age+=delta
 if clock>=64.:done=true;finish.call_deferred();return false
 var next:int=int(clock/6.) if clock<48. else (8 if clock<56. else 9)
 if next!=segment:
  if segment>=0:results.append({"character":segment,"real_hits":game.combat.total_hits-hits_before})
  segment=next;age=0.
  game.interface.set_open(true);game.select_character(segment if segment<8 else (4 if segment==8 else 1));game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.hero.reset_physics_interpolation();game.camera.reset_smoothing()
  game.hero.invulnerability=100000.;game.combat.auto_enabled=false
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.combat.clear_transients();target=null;hits_before=game.combat.total_hits
  game.camera.zoom=Vector2.ONE*(1.35 if segment<8 else .8)
  if segment<8:
   for e in game.combat.targets:
    if e.kind=="thorn_brute":
     target=e;target_home=game.hero.position+Vector2(185,50)
     e.spawn(target_home);e.state="chase";e.health=100000.;e.max_health=100000.;e.set_art_opacity(1.);break
  else:
   var added:int=0
   for e in game.combat.targets:
    if added>=72:break
    var at:Vector2=game.hero.position+Vector2.RIGHT.rotated(float(added)*TAU/72.)*(210.+float(added%4)*50.)
    e.spawn(at);e.state="chase";e.health=100000.;e.max_health=100000.;e.set_art_opacity(1.);
    if segment==9:e.slow_timer=1000.;e.slow_amount=.5
    added+=1
   var dir=game.combat.director
   dir.alive_count=added;dir.spawning=false;dir.boss_spawned=true;dir.mini_boss_spawned=true;dir.rebuild_grid();dir.rebuild_impact_grid();dir.set_physics_process(true);game.combat.auto_enabled=true
 if segment<8:
  var action:String
  if age<.45:game.hero.test_direction=Vector2.RIGHT*.65;action="SAĞ"
  elif age<.9:game.hero.test_direction=Vector2.LEFT*.65;action="SOL"
  elif age<1.35:game.hero.test_direction=Vector2.RIGHT*.65;action="HIZLI YÖN DEĞİŞTİRME"
  elif age<1.8:game.hero.test_direction=Vector2.LEFT*.65;action="HIZLI YÖN DEĞİŞTİRME"
  elif age<2.35:game.hero.test_direction=Vector2.DOWN*.65;action="ÖN GÖRÜNÜM"
  elif age<2.9:game.hero.test_direction=Vector2.UP*.65;action="ARKA GÖRÜNÜM"
  elif age<3.65:game.hero.test_direction=Vector2.RIGHT*.45;action="YÜRÜRKEN ATIŞ"
  elif age<4.4:game.hero.test_direction=Vector2.LEFT*.45;action="GERİ ÇEKİLİRKEN ATIŞ"
  elif age<5.05:game.hero.test_direction=Vector2.DOWN*.45;action="YAN ADIMDA ATIŞ"
  else:game.hero.test_direction=Vector2.ZERO;action="DURUŞ / TOPARLANMA / İSABET"
  game.combat.auto_enabled=age>=2.9
  if is_instance_valid(target):
   target.render_previous=target.global_position
   target.position=target_home+Vector2(sin(age*2.4)*16.,cos(age*1.8)*8.)
   target.render_current=target.global_position
   target.flash_age+=delta;target.slow_timer=maxf(0.,target.slow_timer-delta);target.update_art(delta);target.sprite_base_position=target.sprite.position
   game.combat.director.rebuild_impact_grid()
  title.text="%s · GODOT 4.7.2\n%s · %s"%[ProjectSettings.get_setting("application/config/version"),str(game.catalog[segment].name),action]
  tag.text="Kontrollü hareket · Gerçek mermi ve hasar hesabı\nHedef canı yükseltildi · Telefon FPS testi değildir"
  var hit_key:String=str(segment)+"impact"
  if game.combat.total_hits>hits_before and not saved.has(hit_key):saved[hit_key]=true;screenshot.call_deferred(hit_key)
  for sample in [["left",1.0],["back",2.7],["shoot",3.45],["hit",4.15],["stop",5.7]]:
   var key:String=str(segment)+str(sample[0])
   if age>float(sample[1]) and not saved.has(key):saved[key]=true;screenshot.call_deferred(key)
 else:
  game.hero.test_direction=Vector2.RIGHT.rotated(age*.9)*.65
  title.text="%s · 72 DÜŞMAN\n%s"%[ProjectSettings.get_setting("application/config/version"),"BUZ DURUMUNDA HAREKET / ATIŞ" if segment==9 else "KALABALIKTA HAREKET VE ATIŞ"]
  tag.text="Kontrollü yük · Canlar yüksek · Hasara kapalı / buz süresi uzun\n30 kare/sn video çıktısı · Telefon FPS ölçümü değildir"
  var crowd_key:String="crowd_ice" if segment==9 else "crowd"
  if age>5. and not saved.has(crowd_key):saved[crowd_key]=true;screenshot.call_deferred(crowd_key)
 return false
func screenshot(key:String)->void:
 var dir:String=OS.get_environment("MOTION_DIR")
 if dir.is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(dir.path_join(key+".png"))
func finish()->void:
 results.append({"character":segment,"real_hits":game.combat.total_hits-hits_before})
 print("REVIEW_REAL_HITS ",JSON.stringify(results))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit()
