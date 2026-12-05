extends SceneTree
var game:Node
var time:float=0.
var stage:int=-1
var caption:Label
var saved:Dictionary={}
var done:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT*.4
 game.combat.auto_enabled=true;game.hero.invulnerability=100000
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 var layer:=CanvasLayer.new();layer.layer=40;root.add_child(layer)
 caption=game.interface.make_label("",17,Color("ffe4ac"),true);caption.position=Vector2(20,1120);caption.size=Vector2(680,110);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(caption)
func _physics_process(delta:float)->bool:
 if not is_instance_valid(game) or done:return false
 time+=delta
 if time>=14.:done=true;finish.call_deferred();return false
 var next:int=int(time/2.)
 if next!=stage:
  stage=next
  match stage:
   0:caption.text="0.0.8.5 · Normal savaş sistemi / otomatik hareket\nKahraman bu kısa gösterimde hasara kapalı"
   1:
    game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    caption.text="ODAK KAYBI DENEMESİ\nAna menü açılmaz; koşu duraklatılır."
   2:
    game.interface.run_overlay.primary.pressed.emit()
    game.hero.test_direction=Vector2.UP*.4
    caption.text="DEVAM ET\nKonum, can, EXP ve savaş süresi korunur."
   3:
    game.interface.back()
    caption.text="GERİ TUŞU DENEMESİ\nAynı duraklatma ekranı açılır."
   4:
    game.interface.run_overlay.primary.pressed.emit()
    game.hero.invulnerability=0;game.hero.take_damage(100000,1.)
    caption.text="KONTROLLÜ YENİLGİ DENEMESİ · Canı test kodu sıfırlar\nAna menüye sessiz dönüş yerine yenilgi açıklanır."
   5:
    game.interface.run_overlay.primary.pressed.emit()
    game.hero.invulnerability=100000
    caption.text="YENİDEN OYNA\nYeni koşu tam can ve başlangıç seviyesiyle açılır."
   6:caption.text="0.0.8.5 · Bulut / Linux / Godot 4.7.2\n30 kare/sn sabit video çıktısı; Android FPS ölçümü değildir."
 if not saved.has(stage) and fmod(time,2.)>1.:
  saved[stage]=true;screenshot.call_deferred(str(stage))
 return false
func screenshot(key:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MOTION_DIR").path_join("lifecycle-"+key+".png"))
func finish()->void:
 print("LIFECYCLE_VIDEO_0085_DONE")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit()
