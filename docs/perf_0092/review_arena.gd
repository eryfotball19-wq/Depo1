extends SceneTree
var game:Node
var age:float=0.
var chapter:int=-1
var label:Label
var done:bool=false
func _initialize()->void:call_deferred("start")
func start()->void:
 root.size=Vector2i(720,1280)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.expansion.data.unlocked=200;game.interface.root.hide();game.quality.show_metrics=false;game.quality.mode=2;game.quality.apply_settings();Engine.max_fps=0
 var layer:=CanvasLayer.new();root.add_child(layer);var panel:=Panel.new();panel.position=Vector2(4,1032);panel.size=Vector2(712,244);var box:=StyleBoxFlat.new();box.bg_color=Color(0.025,0.035,0.05,.92);panel.add_theme_stylebox_override("panel",box);layer.add_child(panel);label=Label.new();label.position=Vector2(12,1040);label.size=Vector2(696,230);label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_font_size_override("font_size",20);label.add_theme_color_override("font_color",Color("fff0bd"));layer.add_child(label)
func _physics_process(delta:float)->bool:
 if game==null or done:return false
 age+=delta
 if age>=24.:done=true;finish.call_deferred();return false
 var next:int=int(age/8.)
 if next!=chapter:
  chapter=next;game.start_chapter([1,10,21][chapter]);game.interface.root.hide();game.hero.test_input_enabled=true;game.hero.invulnerability=100000.
 game.hero.test_direction=Vector2.RIGHT.rotated(age*.65)*.5
 label.text="0.0.9.2 · Geniş arena / gerçek savaş\nAlan: %.0f × %.0f dünya birimi\nSıradan düşmanların canı azaltıldı\nTestte kahraman ölümsüz; düşman canları normal\nLinux / Godot4.7.2 · 720×1280 / sabit30çıktı\nTelefon FPS ölçümü değil; karakter animasyonları henüz yenilenmedi"%[game.world.walk_rect.size.x,game.world.walk_rect.size.y]
 return false
func finish()->void:
 print("ARENA_REVIEW_DONE")
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
