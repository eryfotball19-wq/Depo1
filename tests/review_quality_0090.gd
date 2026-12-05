extends SceneTree
var game:Node
var title:Label
var clock:float=0.
var previous:int=-1
var done:bool=false
var mode:String="showcase"
var saved:Dictionary={}
func _initialize()->void:call_deferred("start")
func start()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(720,1280)
 mode=OS.get_environment("QUALITY_VIDEO_MODE")
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 if not game.ready_for_play:done=true;quit(1);return
 game.expansion.data.unlocked=200;game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();game.quality.ambience.hide();game.quality.ambience.set_process(false);Engine.max_fps=0
 var layer:=CanvasLayer.new();layer.layer=90;root.add_child(layer)
 title=Label.new();title.position=Vector2(12,1170);title.size=Vector2(696,106);title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;title.add_theme_font_size_override("font_size",19);title.add_theme_color_override("font_color",Color("ffe3aa"));title.add_theme_color_override("font_shadow_color",Color.BLACK);title.add_theme_constant_override("shadow_outline_size",5);layer.add_child(title)
func _physics_process(delta:float)->bool:
 if game==null or done:return false
 clock+=delta
 var length:float=15. if mode=="compare" else 104.
 if clock>=length:done=true;finish.call_deferred();return false
 var segment:int=int(clock/5.) if mode=="compare" else (int(clock/2.) if clock<40. else 20+int((clock-40.)/8.))
 if segment!=previous:
  previous=segment
  var tower:int=[4,15,19][segment] if mode=="compare" else mini(20,segment+1)
  if mode!="compare" and segment>=20:
   tower=19;game.interface.set_open(true);game.select_character(segment-20)
  game.start_chapter(tower*10);game.hero.invulnerability=100000.;game.hero.test_input_enabled=true
  game.combat.director.spawn_boss()
  var boss=game.combat.director.boss
  if boss!=null:boss.position=game.hero.position+Vector2(180,-90);boss.render_previous=boss.position;boss.render_current=boss.position
 if mode!="compare" and clock>=40.:
  var phase:float=fmod(clock-40.,8.)
  if phase<1.5:game.hero.test_direction=Vector2.RIGHT*.55
  elif phase<3.:game.hero.test_direction=Vector2.LEFT*.55
  elif phase<4.5:game.hero.test_direction=Vector2.DOWN*.55
  elif phase<6.:game.hero.test_direction=Vector2.UP*.55
  elif phase<7.:game.hero.test_direction=Vector2(.4,.4)
  else:game.hero.test_direction=Vector2.ZERO
 else:
  game.hero.test_direction=Vector2.RIGHT*.12 if fmod(clock,2.)<1. else Vector2.LEFT*.12
 title.text="%s · %s\n720×1280 yerel motor kaydı · Otomatik atış açık\nTestte bölümler açık / kahraman ölümsüz\nLinux 30 kare/sn çıktı; telefon FPS ölçümü değil"%[ProjectSettings.get_setting("application/config/version"),game.content.tower((game.active_chapter-1)/10+1).name]
 var span:float=5. if mode=="compare" else (2. if clock<40. else 8.)
 if fmod(clock,span)>span*.72 and not saved.has(segment):saved[segment]=true;snapshot.call_deferred(str(segment))
 return false
func snapshot(key:String)->void:
 await RenderingServer.frame_post_draw
 var dir:String=OS.get_environment("QUALITY_VIDEO_DIR")
 if not dir.is_empty():root.get_texture().get_image().save_png(dir.path_join(key+".png"))
func finish()->void:
 print("QUALITY_REVIEW_DONE ",mode)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
