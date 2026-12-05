extends SceneTree
## Ordinary game stats and spawns; only movement and legitimate perk presses are piloted.
const ORDER=[0,3]
var game:Node
var clock:float=0.
var segment:int=-1
var caption:Label
var card_clock:float=0.
var done:bool=false
var shots:Array=[]
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 caption=game.interface.make_label("",17,Color("f4e4b2"),true);caption.position=Vector2(25,1200);caption.size=Vector2(670,60);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 game.interface.root.add_child(caption);game.quality.show_metrics=false;game.quality.mode=3;game.quality.apply_settings();Engine.max_fps=0
func _physics_process(delta:float)->bool:
 if done or not is_instance_valid(game) or not game.ready_for_play:return false
 clock+=delta
 var next:int=int(clock/8.)
 if next>=ORDER.size():done=true;finish.call_deferred();return false
 if next!=segment:
  segment=next;game.interface.set_open(true);game.select_character(ORDER[segment]);game.reset_run();game.interface.set_open(false);game.hero.test_input_enabled=true;game.hero.ranged_rig.use_procedural_legs=OS.get_environment("LEGACY_WALK")!="1"
  caption.text="%s  ·  %s\nNormal oyun kuralları · hareket girdisi otomatik"%["ÖNCEKİ ADIM DÜZENİ" if OS.get_environment("LEGACY_WALK")=="1" else "2. AŞAMA · YENİ ADIM DÜZENİ",game.catalog[ORDER[segment]]["name"]]
 if game.interface.level_up.visible:
  card_clock+=delta
  if card_clock>.6 and not game.interface.level_up.busy:game.interface.level_up.cards[0].pressed.emit();card_clock=0
  return false
 var phase:float=fmod(clock,8.)
 var desired:=Vector2.RIGHT.rotated(phase*.72)
 game.hero.test_direction=desired
 if phase>4. and segment not in shots and DisplayServer.get_name()!="headless":shots.append(segment);save_shot.call_deferred(segment)
 return false
func save_shot(index:int)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SHOWCASE_DIR").path_join("combat_%d.png"%index))
func finish()->void:
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);game.combat.director.set_physics_process(false)
 await game.combat.audio.drain();game.queue_free();await process_frame;quit()
