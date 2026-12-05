extends SceneTree
var game:Node
var clock:float=0.
var previous:int=-1
var title:Label
var finished:bool=false
var saved:Dictionary={}
var mode:String="maps"
func _initialize()->void:call_deferred("start")
func start()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(360,640)
 mode=OS.get_environment("TOWER_VIDEO_MODE")
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 if not game.ready_for_play:finished=true;quit(1);return
 game.expansion.data.unlocked=200
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.quality.ambience.hide();game.quality.ambience.set_process(false)
 var layer:=CanvasLayer.new();layer.layer=90;root.add_child(layer)
 title=Label.new();title.add_theme_font_size_override("font_size",12);title.add_theme_color_override("font_color",Color("ffe2a0"));title.add_theme_color_override("font_shadow_color",Color.BLACK);title.add_theme_constant_override("shadow_outline_size",5);title.position=Vector2(8,570);title.size=Vector2(344,66);title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;layer.add_child(title)
func _physics_process(delta:float)->bool:
 if game==null or finished:return false
 clock+=delta
 if mode=="inventory":inventory_tick()
 else:maps_tick()
 return false
func maps_tick()->void:
 if clock>=60.:finished=true;finish.call_deferred();return
 var part:int=mini(19,int(clock/3.))
 if part!=previous:
  previous=part;game.start_chapter((part+1)*10);game.interface.root.hide();game.camera.zoom=Vector2.ONE*.23;game.camera.reset_smoothing();game.hero.invulnerability=100000.;game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT*.18
  game.combat.director.spawn_boss()
  var boss=game.combat.director.boss
  if boss!=null:
   boss.position=game.hero.position+Vector2(240,-160);boss.render_previous=boss.position;boss.render_current=boss.position
 title.text="0.0.8.9 · %s · Bölüm %03d\nGerçek atış/isabet açık · Testte kahraman ölümsüz\nLinux · sabit 30 kare/sn; telefon FPS ölçümü değil"%[game.content.tower(part+1).name,(part+1)*10]
 if clock-part*3.>1.8 and not saved.has(part):saved[part]=true;snapshot.call_deferred("map-"+str(part+1))
func inventory_tick()->void:
 if clock>=24.:finished=true;finish.call_deferred();return
 var part:int=int(clock/4.)
 if part!=previous:
  previous=part;game.interface.set_open(true)
  for item:Dictionary in game.content.data.items:game.equipment.grant(item.id,4)
  for gem:Dictionary in game.content.data.gems:game.equipment.grant_gem(gem.id)
  if part==0:game.interface.content_panel.open("towers")
  elif part==1:game.interface.content_panel.chapters(17)
  elif part in [2,3]:game.interface.content_panel.open("gear")
  elif part==4:
   var id:String=str(game.catalog[game.hero.current_index].id);game.equipment.equip(id,id+"_weapon_4");game.refresh_equipment();game.interface.content_panel.open("gems");game.interface.content_panel.choose_socket(id+"_weapon_4")
  else:
   game.interface.content_panel.socket_gem("red_round")
 title.text="0.0.8.9 · Bölüm seçimi / Envanter / Kristaller\nKontrollü tanıtım: test için tüm eşyalar verilmiştir.\nLinux · sabit 30 kare/sn; telefon FPS ölçümü değil"
 game.interface.content_panel.scroll.scroll_vertical=int(fmod(clock,4.)*100.) if part in [0,2,3,4,5] else 0
 if fmod(clock,4.)>2. and not saved.has(part):saved[part]=true;snapshot.call_deferred("inventory-"+str(part))
func snapshot(name:String)->void:
 await RenderingServer.frame_post_draw
 var path:String=OS.get_environment("TOWER_VIDEO_DIR")
 if not path.is_empty():root.get_texture().get_image().save_png(path.path_join(name+".png"))
func finish()->void:
 print("TOWER_REVIEW_DONE ",mode)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
