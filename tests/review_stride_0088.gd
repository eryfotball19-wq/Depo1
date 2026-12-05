extends SceneTree
## Same before/after fixture: actual shots/hits remain on. Target AI, health,
## position and movement input are controlled only by this test.
const SECONDS_PER_CHARACTER:float=8.
var game:Node
var clock:float=0.
var character:int=-1
var target:Node2D
var title:Label
var caption:Label
var done:bool=false
var saved:Dictionary={}
var results:Array=[]
var start_shots:int=0
var start_hits:int=0
var start_distance:float=0.
var fast_mode:bool=false

func _initialize()->void:call_deferred("start")

func start()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(360,640)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.quality.ambience.set_process(false);game.quality.ambience.hide()
 game.interface.root.hide();game.camera.position_smoothing_enabled=true
 var layer:=CanvasLayer.new();layer.transform=Transform2D(0.,Vector2(.5,.5),0.,Vector2.ZERO);root.add_child(layer)
 title=game.interface.make_label("",23,Color("ffe3ad"),true);title.position=Vector2(10,30);title.size=Vector2(700,110);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(title)
 caption=game.interface.make_label("",15,Color("dce8d6"));caption.position=Vector2(10,1110);caption.size=Vector2(700,145);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(caption)

func record_result()->void:
 results.append({"character":character,"shots":game.combat.released_projectiles-start_shots,"hits":game.combat.total_hits-start_hits,"distance":game.hero.travelled_distance-start_distance})

func _physics_process(delta:float)->bool:
 if done or game==null:return false
 clock+=delta
 if clock>=SECONDS_PER_CHARACTER*8.:done=true;finish.call_deferred();return false
 var next:int=mini(7,int(clock/SECONDS_PER_CHARACTER))
 if next!=character:
  if character>=0:record_result()
  character=next;fast_mode=false
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for enemy in game.combat.targets:enemy.deactivate()
  game.combat.clear_transients();game.combat.auto_enabled=true
  game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.invulnerability=100000.
  game.camera.zoom=Vector2.ONE*.90;game.camera.reset_smoothing();game.camera.force_update_scroll()
  target=game.combat.targets[80];target.spawn(game.hero.position+Vector2(130,0));target.state="chase";target.health=10000000.;target.max_health=10000000.;target.set_art_opacity(1.)
  start_shots=game.combat.released_projectiles;start_hits=game.combat.total_hits;start_distance=game.hero.travelled_distance
 var age:float=fmod(clock,SECONDS_PER_CHARACTER)
 var directions:Array[Vector2]=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]
 var step:int=mini(3,int(age))
 var target_direction:Vector2=directions[step]
 var motion:Vector2=target_direction*.45
 var action:String=["SAĞA YÜRÜYÜŞ + ATIŞ","SOLA YÜRÜYÜŞ + ATIŞ","GERİ YÜRÜYÜŞ + ATIŞ","İLERİ YÜRÜYÜŞ + ATIŞ"][step]
 var snapshot:String=["right","left","back","forward"][step]
 if age>=4.:
  target_direction=Vector2.RIGHT
  if age<5.:
   motion=Vector2.UP*.45;action="YANA YÜRÜYÜŞ / AYNI HEDEFE ATIŞ";snapshot="strafe"
  elif age<6.:
   motion=Vector2.ZERO;action="DUR / OTOMATİK ATIŞ SÜRÜYOR";snapshot="stop"
  elif age<7.:
   motion=Vector2.DOWN*.45;action="YENİDEN YÜRÜ / OTOMATİK ATIŞ";snapshot="resume"
  else:
   if not fast_mode:
    fast_mode=true;game.hero.apply_build({}, {"projectile_count":4.,"attack_speed":3.})
   motion=directions[int(age*3.)%4]*.45;action="HIZLI BEŞLİ ATIŞ / YÖN DEĞİŞİMİ";snapshot="fast"
 game.hero.test_direction=motion
 target.render_previous=target.position
 target.position=game.hero.position+target_direction*130.;target.render_current=target.position;target.velocity=Vector2.ZERO
 target.flash_age+=delta;target.slow_timer=maxf(0.,target.slow_timer-delta);target.update_art(delta);target.sprite_base_position=target.sprite.position
 game.combat.director.rebuild_impact_grid()
 title.text="%s · %s\nOTOMATİK ATIŞ AÇIK\n%s"%[ProjectSettings.get_setting("application/config/version"),game.catalog[character].name,action]
 caption.text="Gerçek mermi / hasar / isabet · Kontrollü hedef\nHedef yapay zekâsı kapalı / yüksek can\nYürü · yana hareket et · dur · yeniden yürü\n30 kare/sn motor çıktısı; telefon FPS ölçümü değil"
 var within:float=fmod(age,1.)
 if within>.70 and within<.82:
  var key:String=str(character)+"-"+snapshot
  if not saved.has(key):saved[key]=true;screenshot.call_deferred(key)
 # A same-facing sequence makes alternating feet inspectable as actual pixels.
 if age>4.1 and age<4.9:
  var sample:int=int((age-4.1)*10.)
  var key:String="feet-"+str(character)+"-"+str(sample)
  if not saved.has(key):saved[key]=true;screenshot.call_deferred(key)
 return false

func screenshot(key:String)->void:
 var directory:String=OS.get_environment("STRIDE_VIDEO_DIR")
 if directory.is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(directory.path_join(key+".png"))

func finish()->void:
 record_result()
 var directory:String=OS.get_environment("STRIDE_VIDEO_DIR")
 if not directory.is_empty():
  var file=FileAccess.open(directory.path_join("real-attacks.json"),FileAccess.WRITE);file.store_string(JSON.stringify(results,"  "));file.close()
 print("STRIDE_REVIEW ",JSON.stringify(results))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
