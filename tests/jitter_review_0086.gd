extends SceneTree
## Deterministic walk/turn/stop only. No combat or enemy changes.
var game:Node
var frame:int=0
var character:int=-1
var title:Label
var tag:Label
var saved:Dictionary={}
var history:Array=[]
var done:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(360,640)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.interface.root.hide();game.quality.ambience.set_process(false);game.quality.ambience.hide();game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for e in game.combat.targets:e.deactivate()
 game.camera.position_smoothing_enabled=OS.get_environment("JITTER_SMOOTH")=="1";game.camera.zoom=Vector2.ONE*.825
 var layer:=CanvasLayer.new();layer.transform=Transform2D(0.,Vector2(.5,.5),0.,Vector2.ZERO);root.add_child(layer)
 title=game.interface.make_label("",23,Color("ffe3ad"),true);title.position=Vector2(12,42);title.size=Vector2(696,100);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(title)
 tag=game.interface.make_label("",16,Color("dce9d6"));tag.position=Vector2(16,1160);tag.size=Vector2(688,76);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(tag)
func _process(_delta:float)->bool:
 if done or game==null:return false
 frame+=1
 var rate:int=int(OS.get_environment("JITTER_RATE")) if not OS.get_environment("JITTER_RATE").is_empty() else 90
 var time:float=float(frame)/rate*2.
 if time>=48.:done=true;finish.call_deferred();return false
 var next:int=mini(7,int(time/6.))
 if next!=character:
  character=next
  game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation();game.hero.presentation_primed=false
  game.camera.zoom=Vector2.ONE*.825;game.camera.reset_smoothing();game.camera.force_update_scroll()
 var age:float=fmod(time,6.)
 var action:String
 if age<1.:game.hero.test_direction=Vector2.RIGHT*.45;action="SABİT HIZLA YÜRÜME"
 elif age<1.5:game.hero.test_direction=Vector2.ZERO;action="DURUŞ / TOPARLANMA"
 elif age<2.2:game.hero.test_direction=Vector2.LEFT*.45;action="SOLA DÖNÜŞ"
 elif age<2.7:game.hero.test_direction=Vector2.UP*.45;action="ARKAYA DÖNÜŞ"
 elif age<3.2:game.hero.test_direction=Vector2.DOWN*.45;action="ÖNE DÖNÜŞ"
 elif age<4.2:game.hero.test_direction=(Vector2.RIGHT if int(age*10.)%2==0 else Vector2.LEFT)*.45;action="HIZLI SAĞ / SOL"
 elif age<4.8:game.hero.test_direction=Vector2(1,.9+sin(age*70.)*.025).normalized()*.35;action="ÇAPRAZ YÖNDE KÜÇÜK GİRİŞ DALGALANMASI"
 else:game.hero.test_direction=Vector2.ZERO;action="TAM DURUŞ"
 title.text="%s · %s\n%s"%[ProjectSettings.get_setting("application/config/version"),game.catalog[character].name,action]
 tag.text="Yalnızca hareket / dönüş / duruş\nGodot 4.7.2 · Kontrollü görüntü kaydı · Telefon FPS testi değil"
 var key:String=str(character)+("stop" if age>1.25 and age<1.45 else "turn" if age>2.5 and age<2.65 else "idle" if age>5.65 else "walk" if age>.65 and age<.8 else "")
 if key.length()>1 and not saved.has(key):saved[key]=true;screenshot.call_deferred(key)
 history.append({"character":character,"time":time,"video_time":time*.5,"physics":Engine.get_physics_frames(),"fraction":game.hero.presentation_fraction,"pose":game.hero.ranged_rig.rendered_pair.duplicate(),"row":game.hero.ranged_rig.aim_row,"flip":game.hero.ranged_rig.aim_mirrored})
 return false
func screenshot(key:String)->void:
 var folder:String=OS.get_environment("MOTION_DIR")
 if folder.is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(key+".png"))
func finish()->void:
 var output:String=OS.get_environment("MOTION_DIR")
 if not output.is_empty():
  var file=FileAccess.open(output.path_join("poses.json"),FileAccess.WRITE);file.store_string(JSON.stringify(history));file.close()
 print("JITTER_REVIEW_DONE")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
