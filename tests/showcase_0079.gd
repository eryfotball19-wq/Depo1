extends SceneTree
## Normal rules for the first eight hero shots; labelled test setups afterwards.
const END_TIMES=[2.,4.,6.,8.,10.,12.,14.,16.,22.,28.,34.,44.,52.,60.,70.]
var game:Node
var clock:float=0.
var local_clock:float=0.
var segment:int=-1
var caption:Label
var tag:Label
var card_clock:float=0.
var done:bool=false
var enemy:Node
var saved:Dictionary={}
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 caption=game.interface.make_label("",19,Color("f4e4b2"),true);caption.position=Vector2(24,1134);caption.size=Vector2(672,70);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;game.interface.root.add_child(caption)
 tag=game.interface.make_label("",13,Color("c3d7cc"));tag.position=Vector2(25,1214);tag.size=Vector2(670,42);tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;game.interface.root.add_child(tag)
 game.quality.show_metrics=false;game.quality.mode=3;game.quality.apply_settings();Engine.max_fps=0
func setup_segment(index:int)->void:
 enemy=null;local_clock=0.
 var character:int=index if index<8 else ([0,3,2,3,1,4,7][index-8])
 game.interface.set_open(true);game.select_character(character);game.reset_run();game.interface.set_open(false)
 game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation();game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 if index<8:
  caption.text="YUMUŞAK DÖNÜŞ · %s"%game.catalog[character]["name"]
  tag.text="0.0.7.9 · Normal kurallar · hareket girdisi otomatik";return
 var director=game.combat.director;director.spawning=false
 for e in director.enemies:e.deactivate()
 director.alive_count=0;game.combat.clear_transients()
 var kind:String="moss_slime" if index==8 else ("thorn_wolf" if index in [9,11] else "thorn_brute")
 var offset:=Vector2(0,-125 if index==8 else (-80 if index==10 else -205))
 for e in director.enemies:
  if e.kind==kind and not e.enabled:enemy=e;break
 enemy.spawn(game.hero.position+offset);enemy.state="chase";enemy.attack_cooldown=.35;enemy.hit_material.set_shader_parameter("opacity",1.)
 director.alive_count=1
 if index==11:
  enemy.promote_alpha();director.mini_boss=enemy;director.mini_boss_spawned=true
 elif index>=12:
  enemy.promote_boss();director.boss=enemy;director.boss_spawned=true
  enemy.boss_phase=index-11;enemy.health=enemy.max_health*([1.,.66,.28][index-12]);enemy.attack_index=1 if index==13 else 0
 caption.text=["YOSUN SLIME · İŞARETLİ SIÇRAMA","DİKEN KURDU · YÖNÜ KİLİTLİ HAMLE","DİKEN DEVİ · AĞIR ALAN VURUŞU","SÜRÜ LİDERİ · HAMLE VE SIÇRAYIŞ","MUHAFIZ I · VURUŞ / HÜCUM","MUHAFIZ II · SIRALI DİKENLER","MUHAFIZ III · YER DALGASI"][index-8]
 tag.text="Kontrollü test · düşman yerleşimi ve boss evresi seçildi\nHareket otomatik · temel can / hasar değerleri"
 game.combat.auto_enabled=false
func pilot()->Vector2:
 if not is_instance_valid(enemy) or not enemy.alive:return Vector2.ZERO
 if enemy.state in ["windup","active"] and not enemy.attack_plan.is_empty():
  var p:Dictionary=enemy.attack_plan
  if p["mode"]=="rush":
   var nearest:Vector2=Geometry2D.get_closest_point_to_segment(game.hero.position,p["from"],p["to"])
   if game.hero.position.distance_to(nearest)>float(p["width"])+48.:return Vector2.ZERO
   return (p["direction"] as Vector2).orthogonal()
  elif p["mode"]=="wave":return (enemy.position-game.hero.position).normalized() if game.hero.position.distance_to(enemy.position)>82. else Vector2.ZERO
  else:
   for zone in p["zones"]:
    if game.hero.position.distance_to(zone["at"])<float(zone["radius"])+40.:return Vector2.RIGHT
 return Vector2.ZERO
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta;local_clock+=delta
 var next:int=0
 while next<END_TIMES.size() and clock>=END_TIMES[next]:next+=1
 if next>=END_TIMES.size():done=true;finish.call_deferred();return false
 if next!=segment:segment=next;setup_segment(segment)
 if game.interface.level_up.visible:
  card_clock+=delta
  if card_clock>.60 and not game.interface.level_up.busy:game.interface.level_up.cards[0].pressed.emit();card_clock=0.
  return false
 if segment<8:
  game.hero.test_direction=Vector2.RIGHT if int(local_clock/.46)%2==0 else Vector2.LEFT
  if local_clock>1.4:shot("hero_%d"%segment)
 else:
  game.hero.test_direction=pilot();game.combat.auto_enabled=local_clock>2.
  if is_instance_valid(enemy):
   if enemy.state=="windup" and enemy.attack_age>.30:shot("warning_%d"%segment)
   if enemy.state=="active":shot("active_%d"%segment)
   if enemy.state=="recover":shot("recover_%d"%segment)
 return false
func shot(key:String)->void:
 if saved.has(key) or DisplayServer.get_name()=="headless":return
 saved[key]=true;save_shot.call_deferred(key)
func save_shot(key:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SHOWCASE_DIR").path_join(key+".png"))
func finish()->void:
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false)
 var file=FileAccess.open("res://docs/showcase_0079.json",FileAccess.WRITE);file.store_string(JSON.stringify({"duration":clock,"segments":15,"ordinary_rules_seconds":16,"controlled_setups_seconds":54,"screenshots":saved.keys(),"device":"Linux software OpenGL; not Android"},"  "));file.close()
 await game.combat.audio.drain();game.queue_free();await process_frame;quit()
