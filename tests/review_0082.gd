extends SceneTree
var game:Node
var clock:float=0.
var age:float=0.
var segment:int=-1
var done:bool=false
var title:Label
var tag:Label
var saved:Dictionary={}
var current_target:Node
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.set_process(false);game.interface.root.hide()
 game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 var layer:=CanvasLayer.new();root.add_child(layer)
 title=game.interface.make_label("",24,Color("f7e3b2"),true);title.position=Vector2(24,60);title.size=Vector2(672,100);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(title)
 tag=game.interface.make_label("",15,Color("d7e6dc"));tag.position=Vector2(24,1170);tag.size=Vector2(672,90);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;layer.add_child(tag)
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;age+=delta
 var next:int=int(clock/4.) if clock<32. else 8
 if clock>=40.:done=true;finish.call_deferred();return false
 if next!=segment:
  segment=next;age=0.;game.interface.set_open(true);game.select_character(segment if segment<8 else 4);game.reset_run();game.interface.set_open(false);game.interface.root.hide()
  game.hero.position=Vector2(1152,1628);game.hero.test_input_enabled=true;game.hero.reset_physics_interpolation();game.camera.zoom=Vector2.ONE*(1.3 if segment<8 else .8)
  game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
  for e in game.combat.targets:e.deactivate()
  game.combat.clear_transients();current_target=null
  if segment<8:
   for e in game.combat.targets:
    if e.kind=="thorn_brute":
     e.spawn(game.hero.position+Vector2(190,30));e.state="chase";e.set_art_opacity(1.);e.health=100000;e.max_health=100000;current_target=e;break
   game.combat.director.rebuild_impact_grid()
   title.text="0.0.8.2 · GODOT 4.7.2\n"+str(game.catalog[segment]["name"])+" · DÖNÜŞ VE ATIŞ"
   tag.text="Kontrollü hareket ve silah gösterimi\nHedefin canı yükseltildi · Kahraman hasarı normal"
  else:
   var added:int=0
   for e in game.combat.targets:
    if added>=72:break
    var angle:float=float(added)*TAU/72.
    var at:Vector2=game.hero.position+Vector2.RIGHT.rotated(angle)*(210.+float(added%4)*65.)
    if not game.combat.director.flow.position_free(at):at=Vector2(1152,1628)+Vector2((added%9-4)*35,(added/9-4)*35)
    e.spawn(at);e.state="chase";e.health=100000;e.max_health=100000;e.set_art_opacity(1.);added+=1
   game.combat.director.alive_count=added;game.combat.director.spawning=false;game.combat.director.boss_spawned=true;game.combat.director.mini_boss_spawned=true;game.combat.director.set_physics_process(true);game.combat.auto_enabled=true
   game.hero.invulnerability=10000.;game.quality.show_metrics=false
   title.text="0.0.8.2 · KALABALIK SAVAŞ\n72 DÜŞMAN · GERÇEK MERMİ / İSABET"
   tag.text="Kontrollü yük testi · Canlar yükseltildi\n60 kare/sn kayıt · Telefon FPS ölçümü değildir"
 if segment<8:
  if age<.65:game.hero.test_direction=Vector2.RIGHT
  elif age<1.3:game.hero.test_direction=Vector2.LEFT
  elif age<1.8:game.hero.test_direction=Vector2.DOWN
  elif age<2.3:game.hero.test_direction=Vector2.UP
  else:
   game.combat.auto_enabled=true;game.hero.test_direction=Vector2.RIGHT if age<2.8 else (Vector2.LEFT if age<3.3 else Vector2.ZERO)
  if is_instance_valid(current_target):
   current_target.flash_age+=delta;current_target.slow_timer=maxf(0.,current_target.slow_timer-delta);current_target.update_art(delta);current_target.sprite_base_position=current_target.sprite.position
  for sample in [["turn",.8],["back",2.15],["fire",3.8]]:
   if age>float(sample[1]) and not saved.has(str(segment)+str(sample[0])):
    saved[str(segment)+str(sample[0])]=true;save_shot.call_deferred(str(segment)+str(sample[0]))
 else:
  game.hero.test_direction=Vector2.RIGHT.rotated(age*.8)*.6
  game.hero.invulnerability=10000.
  if age>5. and not saved.has("crowd"):saved["crowd"]=true;save_shot.call_deferred("crowd")
 return false
func save_shot(key:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MOTION_DIR").path_join(key+".png"))
func finish()->void:
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
