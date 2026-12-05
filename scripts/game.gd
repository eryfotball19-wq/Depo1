extends Node2D

const HeroScript = preload("res://scripts/combat_hero.gd")
const CombatScript = preload("res://scripts/combat_manager.gd")
const WorldScript = preload("res://scripts/expansion/tower_world.gd")
const InterfaceScript = preload("res://scripts/interface_007.gd")
const JoystickScript = preload("res://scripts/touch_joystick.gd")
const Progression = preload("res://scripts/character_progression.gd")
const RunBuild = preload("res://scripts/run_build.gd")
const Stats = preload("res://scripts/character_stats.gd")
const ExperiencePickups = preload("res://scripts/experience_pickups.gd")
const CAMERA_ZOOM: float = 0.82

var catalog: Array = []
var hero: CharacterBody2D
var world: Node2D
var interface: CanvasLayer
var joystick: Control
var camera: Camera2D
var ready_for_play: bool = false
var combat: Node2D
var shake_amount: float = 0.0
var shake_clock: float = 0.0
var closing: bool = false
var pickups: Node2D
var chapter_finishing: bool = false
var perk_screen_queued: bool = false
var progression_dirty: bool = false
var save_clock: float = 0.0
var progression: RefCounted
var run_build: RefCounted
var run_active: bool = false
var run_ended: bool = false
var last_notice: String = ""
var hud_clock: float = 0.0
var reward_retry_clock:float=0.
var quality: Node
var content=preload("res://scripts/expansion/content_catalog.gd").new()
var expansion=preload("res://scripts/expansion/expansion_store.gd").new()
var equipment=preload("res://scripts/expansion/equipment_store.gd").new(expansion,content)
var campaign=preload("res://scripts/expansion/chapter_campaign.gd").new(expansion,content,func(n:int)->bool:return not content.chapter(n).is_empty())
var active_chapter:int=0
var chapter_reward:Dictionary={}

func _ready() -> void:
 process_physics_priority = -20
 get_tree().auto_accept_quit = false
 get_tree().quit_on_go_back = false
 setup_inputs()
 var manifest_path := "res://assets/art/characters.json"
 if not FileAccess.file_exists(manifest_path):
  push_error("Karakter görselleri eksik: ZIP dosyasını tamamen çıkarın.")
  return
 var manifest = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
 if not manifest is Array or manifest.size() != 8:
  push_error("Sekiz karakterlik görsel kaydı okunamadı.")
  return
 catalog = manifest
 progression = Progression.new()
 initialize_starter_equipment()
 var starting_id: String = progression.selected_character
 var starting_index := 1
 for index in catalog.size():
  if catalog[index]["id"] == starting_id:
   starting_index = index
   break
 run_build = RunBuild.new(starting_id)
 y_sort_enabled = true
 world = WorldScript.new()
 world.name = "Forest"
 add_child(world)
 if not world.build():
  var message := Label.new()
  message.text = "Harita görseli okunamadı.\nZIP dosyasını yeni bir klasöre çıkarıp projeyi tekrar aç."
  message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  message.add_theme_font_size_override("font_size", 24)
  add_child(message)
  message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  return
 hero = HeroScript.new()
 hero.name = "Player"
 hero.position = WorldScript.WORLD_SIZE * Vector2(0.50, 0.53)
 add_child(hero)
 hero.equipment_provider=equipment.bonuses
 hero.permanent_levels = progression.ranks_for(starting_id)
 hero.configure(catalog, starting_index)
 world.follow_hero(hero)
 var attack_art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/attacks.json"))
 hero.configure_attacks(attack_art)
 run_build.refresh_context(hero.combat_stats)
 camera = Camera2D.new()
 camera.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
 camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 camera.top_level = true
 camera.position = hero.global_position
 camera.process_priority = 10
 camera.name = "FollowCamera"
 camera.position_smoothing_enabled = true
 camera.position_smoothing_speed = 12.0
 camera.limit_left = 0
 camera.limit_top = 0
 camera.limit_right = int(WorldScript.WORLD_SIZE.x)
 camera.limit_bottom = int(WorldScript.WORLD_SIZE.y)
 camera.limit_smoothed = true
 hero.add_child(camera)
 hero.presentation_camera = camera
 camera.make_current()
 interface = InterfaceScript.new()
 interface.name = "HUD"
 add_child(interface)
 interface.build(catalog)
 interface.set_current(starting_index)
 interface.character_picked.connect(select_character)
 interface.selection_toggled.connect(_on_selection_toggled)
 joystick = JoystickScript.new()
 joystick.name = "TouchMovement"
 joystick.z_index = -1
 interface.root.add_child(joystick)
 combat = CombatScript.new()
 combat.name = "TrainingCombat"
 add_child(combat)
 combat.setup(hero,interface)
 combat.target_defeated.connect(_on_target_defeated)
 hero.defeated.connect(_on_hero_defeated)
 interface.bind_game(self)
 pickups = ExperiencePickups.new()
 pickups.name = "GroundExperience"
 add_child(pickups)
 pickups.setup(hero, interface)
 pickups.experience_collected.connect(_on_experience_collected)
 combat.director.chapter_completed.connect(_on_chapter_completed)
 combat.impact_happened.connect(add_shake)
 hero.combat_feedback.connect(func(kind: String, value: float):
  if kind == "hurt": add_shake(1.6 + minf(value, 30.0) * 0.12))
 get_viewport().size_changed.connect(update_camera_size)
 update_camera_size()
 camera.reset_smoothing()
 quality=preload("res://scripts/performance_settings.gd").new()
 add_child(quality);quality.setup(self)
 hero.ranged_rig.prepare_character()
 ready_for_play = true
 interface.set_open(true)

func _physics_process(delta: float) -> void:
 if not ready_for_play: return
 hero.touch_direction = joystick.direction
 reward_retry_clock-=delta
 if chapter_finishing and run_build.pending==0 and reward_retry_clock<=0.:
  reward_retry_clock=1.;finish_queued_victory()
 if run_build.pending > 0 and run_active and not interface.is_blocking() and not perk_screen_queued:
  perk_screen_queued = true
  _present_perks.call_deferred()
 if progression_dirty:
  save_clock += delta
  if save_clock >= 3.0:
   progression_dirty = progression.save_progress() != OK
   save_clock = 0.0
 hud_clock -= delta
 if hud_clock <= 0.0:
  hud_clock = 0.10
  interface.update_health(hero.current_health,hero.max_health)
  interface.update_progress(run_build)
 shake_clock += delta
 # Exponential falloff: a sharp initial jolt that settles smoothly instead of
 # stopping dead at a linear zero.
 shake_amount = 0.0 if shake_amount < 0.05 else shake_amount * exp(-14.0 * delta)
 camera.offset = Vector2(sin(shake_clock*23),cos(shake_clock*29))*shake_amount if quality.screen_shake else Vector2.ZERO
 var half_view: Vector2 = get_viewport_rect().size / camera.zoom * 0.5
 var room: Vector2 = WorldScript.WORLD_SIZE - half_view - Vector2.ONE * 38
 if hero.position.x < half_view.x+38 or hero.position.x > room.x or hero.position.y < half_view.y+38 or hero.position.y > room.y:
  camera.offset = Vector2.ZERO
 if hero.travelled_distance > 65 and interface.hint.visible:
  interface.hint.hide()

## Camera shake budget in pixels. Kills and crits add a little, being hit adds more.
const SHAKE_LIMIT: float = 3.2
func add_shake(strength: float) -> void:
 shake_amount = minf(SHAKE_LIMIT, shake_amount + strength * 0.45)

func select_character(index: int) -> void:
 index = posmod(index,catalog.size())
 if index == hero.current_index and run_build != null:
  interface.set_current(index)
  return
 var id: String = catalog[index]["id"]
 if not progression.choose_character(id):
  last_notice = "Karakter seçimi kaydedilemedi. Tekrar dene."
  return
 progression_dirty = false
 save_clock = 0.0
 pickups.clear()
 chapter_finishing = false
 combat.clear_transients()
 combat.reset_targets()
 combat.locked_target = null
 combat.current_target = null
 run_build = RunBuild.new(id)
 hero.permanent_levels = progression.ranks_for(id)
 hero.run_modifiers = {}
 run_ended = false
 last_notice = ""
 hero.set_character(index)
 hero.ranged_rig.prepare_character()
 run_build.refresh_context(hero.combat_stats)
 interface.set_current(index)

func _notification(what: int) -> void:
 if what == NOTIFICATION_WM_CLOSE_REQUEST and ready_for_play and not closing:
  close_game()
 elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and ready_for_play and not closing:
  interface.pause_run("focus_lost")
 elif what == NOTIFICATION_APPLICATION_PAUSED and ready_for_play and not closing:
  interface.pause_run("background")
  progression_dirty = progression.save_progress() != OK
 elif what == NOTIFICATION_WM_GO_BACK_REQUEST and ready_for_play and not closing:
  interface.back()

func close_game() -> void:
 closing = true
 ready_for_play = false
 hero.frozen = true
 combat.set_physics_process(false)
 for target in combat.targets:
  if is_instance_valid(target): target.paused = true
 progression.save_progress()
 await combat.audio.drain()
 get_tree().quit()

func _on_selection_toggled(open: bool) -> void:
 if open:
  hero.cancel_attack()
  if progression_dirty:
   progression_dirty = progression.save_progress() != OK
   save_clock = 0.0
 if not open:
  if run_ended: reset_run()
  run_active = true
 hero.frozen = open
 joystick.enabled = not open
 joystick.visible = not open
 joystick.reset()

func _input(event: InputEvent) -> void:
 if not ready_for_play or not event is InputEventKey or not event.pressed or event.echo:
  return
 if event.keycode == KEY_ESCAPE:
  interface.back()
  get_viewport().set_input_as_handled()
 elif event.keycode == KEY_F11:
  var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
  get_viewport().set_input_as_handled()

func update_camera_size() -> void:
 if not is_instance_valid(camera): return
 var size := get_viewport_rect().size
 var bounds:Rect2=world.map_bounds if active_chapter>0 else Rect2(Vector2.ZERO,WorldScript.WORLD_SIZE)
 camera.limit_left=roundi(bounds.position.x);camera.limit_top=roundi(bounds.position.y);camera.limit_right=roundi(bounds.end.x);camera.limit_bottom=roundi(bounds.end.y)
 var fill_zoom := maxf(size.x / bounds.size.x, size.y / bounds.size.y)
 camera.zoom = Vector2.ONE * maxf(.74 if active_chapter>0 else CAMERA_ZOOM, fill_zoom + 0.02)

func setup_inputs() -> void:
 var bindings := {
  "move_left": [KEY_A, KEY_LEFT],
  "move_right": [KEY_D, KEY_RIGHT],
  "move_up": [KEY_W, KEY_UP],
  "move_down": [KEY_S, KEY_DOWN]
 }
 for action in bindings:
  if not InputMap.has_action(action): InputMap.add_action(action, 0.12)
  for code in bindings[action]:
   var key := InputEventKey.new()
   key.physical_keycode = code
   InputMap.action_add_event(action, key)

func stats_for_index(index: int, include_run := true) -> Dictionary:
 var id: String = catalog[index]["id"]
 var modifiers: Dictionary = run_build.modifiers if include_run and run_build.character_id == id else {}
 var combined:Dictionary=modifiers.duplicate(true)
 for key in equipment.bonuses(id):combined[key]=float(combined.get(key,0))+float(equipment.bonuses(id)[key])
 return Stats.for_id(id, progression.ranks_for(id), combined)

func buy_upgrade(key: String, index := -1) -> bool:
 var target_index: int = hero.current_index if index == -1 else index
 if target_index < 0 or target_index >= catalog.size():
  return false
 var id: String = catalog[target_index]["id"]
 if not progression.buy(id,key):
  last_notice = "Nitelik sınırı veya yeterli puanını kontrol et."
  if progression.last_error != OK: last_notice = "Gelişim kaydedilemedi. Puanın korunuyor."
  return false
 last_notice = "Gelişim kaydedildi."
 progression_dirty = false
 save_clock = 0.0
 if target_index == hero.current_index:
  hero.apply_build(progression.ranks_for(id), run_build.modifiers)
  run_build.refresh_context(hero.combat_stats)
 interface.set_current(hero.current_index)
 return true

func pick_perk(id: String) -> bool:
 if not run_build.pick(id): return false
 hero.apply_build(progression.ranks_for(run_build.character_id),run_build.modifiers)
 run_build.refresh_context(hero.combat_stats)
 interface.set_current(hero.current_index)
 return true

func reset_run() -> void:
 if active_chapter>0:campaign.begin(active_chapter)
 chapter_reward={}
 if is_instance_valid(hero.ranged_rig):
  hero.ranged_rig.reset()
  hero.ranged_rig.prepare_character()
 hero.release_automatic_aim()
 hero.backpedal_state=false
 var id: String = catalog[hero.current_index]["id"]
 run_build = RunBuild.new(id)
 hero.apply_build(progression.ranks_for(id),{})
 run_build.refresh_context(hero.combat_stats)
 hero.current_health = hero.max_health
 hero.invulnerability = 0.0
 hero.hurt_time = 0.0
 hero.velocity = Vector2.ZERO
 hero.actual_velocity = Vector2.ZERO
 hero.facing_direction = Vector2.DOWN
 hero.rest_time = 0.0
 hero.position = WorldScript.WORLD_SIZE * Vector2(0.50,0.53)
 hero.reset_physics_interpolation()
 hero.sync_presentation(true)
 camera.global_position = hero.global_position
 camera.reset_smoothing()
 camera.force_update_scroll()
 pickups.clear()
 chapter_finishing = false
 combat.clear_transients()
 combat.reset_targets()
 combat.locked_target = null
 combat.current_target = null
 run_ended = false
 combat.auto_enabled = true
 run_active = not interface.is_open
 last_notice = ""
 interface.set_current(hero.current_index)

func _on_target_defeated(_target: Node) -> void:
 if not run_active or hero.current_health <= 0: return
 pickups.drop(_target.global_position,int(_target.stats.get("xp",24)))
 progression.add_experience(run_build.character_id,int(_target.stats.get("mastery",6)),false)
 progression_dirty = true
 interface.update_progress(run_build)

func _on_hero_defeated() -> void:
 _finish_defeat.call_deferred()

func _finish_defeat() -> void:
 if hero.current_health > 0 or run_ended: return
 run_active = false
 run_ended = true
 combat.set_defense_enabled(false)
 combat.clear_transients()
 progression_dirty = progression.save_progress() != OK
 interface.show_defeat(combat.director.elapsed,combat.director.kills)

func _on_experience_collected(amount:int,_at:Vector2)->void:
 if not run_active or hero.current_health<=0:return
 var gained:int=run_build.add_experience(amount)
 interface.update_progress(run_build)
 if gained>0 and run_build.pending>0 and not perk_screen_queued:
  perk_screen_queued=true
  _present_perks.call_deferred()

func _present_perks()->void:
 perk_screen_queued=false
 interface.present_pending_perks()

func _on_chapter_completed()->void:
 chapter_finishing=true
 _show_chapter_result.call_deferred()

func _show_chapter_result()->void:
 if not combat.director.completed:return
 combat.auto_enabled=false;hero.cancel_attack();combat.clear_transients()
 pickups.collect_all()
 progression.save_progress();progression_dirty=false
 if run_build.pending>0:interface.present_pending_perks()
 else:finish_queued_victory()

func finish_queued_victory()->void:
 if not chapter_finishing or run_build.pending>0:return
 if active_chapter>0 and chapter_reward.is_empty():
  chapter_reward=campaign.complete(active_chapter,campaign.active_token,str(catalog[hero.current_index].id))
  if chapter_reward.is_empty():
   last_notice="Bölüm ödülü kaydedilemedi. Yeniden denenecek.";return
 chapter_finishing=false;run_active=false
 interface.show_victory(combat.director.elapsed,combat.director.kills)

func initialize_starter_equipment()->void:
 if expansion.data.get("starter",false):return
 var old:Dictionary=expansion.data.duplicate(true)
 for item:Dictionary in content.data.items:
  if int(item.tier)==0:expansion.data.owned[item.id]=maxi(1,int(expansion.data.owned.get(item.id,0)))
 expansion.data.starter=true;expansion.commit(old)
func start_chapter(number:int)->bool:
 if not campaign.is_unlocked(number):return false
 interface.set_open(true);combat.clear_transients()
 for actor in combat.targets:actor.deactivate()
 var stage:Dictionary=content.chapter(number);var tower:Dictionary=content.tower((number-1)/10+1)
 world.configure(int(tower.number),tower)
 combat.director.flow.build(world);combat.director.heavy_flow.build(world,38.);combat.director.boss_flow.build(world,48.)
 combat.director.configure_stage(stage,tower);active_chapter=number
 reset_run();update_camera_size();interface.set_open(false)
 play_chapter_intro(number,str(tower.get("name","")))
 return true

## Short title card over a dark fade so a new chapter (and its new map) does
## not appear with a hard cut. Input passes through; the run is already live.
func play_chapter_intro(number:int,tower_name:String)->void:
 var previous:Node=interface.root.get_node_or_null("ChapterIntro")
 if previous!=null:previous.name="ChapterIntroOld";previous.queue_free()
 var fade:=ColorRect.new();fade.name="ChapterIntro";fade.color=Color(.01,.02,.015,.92);fade.mouse_filter=Control.MOUSE_FILTER_IGNORE;fade.z_index=40
 interface.root.add_child(fade);fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var title:Label=interface.make_label("BÖLÜM %03d"%number+("\n"+tower_name if tower_name!="" else ""),34,Color("f4d68b"),true)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 fade.add_child(title);title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var tween:=fade.create_tween()
 tween.tween_interval(.35);tween.tween_property(fade,"modulate:a",0.,.45).set_trans(Tween.TRANS_SINE);tween.tween_callback(fade.queue_free)
func next_chapter()->bool:
 return start_chapter(active_chapter+1) if active_chapter>0 and active_chapter<200 else false
func refresh_equipment()->void:
 hero.apply_build(progression.ranks_for(str(catalog[hero.current_index].id)),run_build.modifiers)
 run_build.refresh_context(hero.combat_stats);interface.set_current(hero.current_index)
