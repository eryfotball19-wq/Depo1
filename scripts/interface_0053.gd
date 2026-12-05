extends "res://scripts/interface.gd"
const LevelUp=preload("res://scripts/level_up_overlay.gd")
const Panels=preload("res://scripts/character_panels.gd")
var level_up:Control
var controller:Node
var panels:Control
var details_button:Button
var mastery_button:Button
var skill_button:Button
var menu_note:Label
var level_label:Label
var health_text:Label
var battle_text:Label
var boss_text:Label
var boss_bar:Control
var boss_intent:Label
var victory:Control
var victory_buttons:Array[Button]=[]
var xp_bar:Control
func build_hud()->void:
 super.build_hud();hud.size.y=110
 level_label=make_label("Sv. 1",12,Color("dace9c"),true);level_label.position=Vector2(73,73);hud.add_child(level_label)
 health_text=make_label("",12,Color("cce4cb"));health_text.position=Vector2(143,73);health_text.size=Vector2(97,20);health_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;hud.add_child(health_text)
 xp_bar=HealthMeter.new();xp_bar.position=Vector2(73,96);xp_bar.size=Vector2(166,4);xp_bar.fill_color=Color("d8bf74");hud.add_child(xp_bar)
 skill_button=Button.new();skill_button.text="YETENEK SEÇ";skill_button.size=Vector2(166,54);apply_button(skill_button);skill_button.add_theme_font_override("font",ui_bold);skill_button.add_theme_font_size_override("font_size",17);root.add_child(skill_button);skill_button.hide();skill_button.pressed.connect(func():if is_instance_valid(panels):panels.open("perks"))
func build_main_menu()->void:
 super.build_main_menu()
 for node in menu_content.get_children():
  if node is Label and node.text=="0.0.5.2":node.text="0.0.6.2"
  if node is Label and node.text.begins_with("Pasif bonuslar"):node.hide()
  if node is Label and node.text=="Karakterini seç, savaşa hazırlan.":node.text="Bölüm 1 · Yosunlu Harabeler"
 passive_text.add_theme_font_size_override("font_size",17)
 details_button=Button.new();details_button.text="TÜM ÖZELLİKLER  ›";details_button.position=Vector2(364,485);details_button.size=Vector2(310,32);apply_button(details_button);details_button.add_theme_font_override("font",ui_bold);details_button.add_theme_font_size_override("font_size",14);menu_content.add_child(details_button);details_button.pressed.connect(func():if is_instance_valid(panels):panels.open("stats"))
 mastery_button=Button.new();mastery_button.text="GELİŞTİR";mastery_button.position=Vector2(40,1094);mastery_button.size=Vector2(305,78);apply_button(mastery_button);mastery_button.add_theme_font_override("font",ui_bold);mastery_button.add_theme_font_size_override("font_size",25);menu_content.add_child(mastery_button);mastery_button.pressed.connect(func():if is_instance_valid(panels):panels.open("mastery"))
 play_button.position.x=367;play_button.size.x=313;play_button.text="BÖLÜM 1’E GİR";play_button.add_theme_font_size_override("font_size",22)
 menu_note=make_label("Ustalık kalıcıdır; bölüm yetenekleri koşuya aittir.",15,Color("a8b8a3"));menu_note.position=Vector2(40,1201);menu_note.size=Vector2(640,44);menu_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;menu_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;menu_content.add_child(menu_note)
func set_current(index:int)->void:
 super.set_current(index)
 if catalog.is_empty():return
 var stats:Dictionary=controller.stats_for_index(index) if is_instance_valid(controller) else Stats.for_id(str(catalog[index]["id"]))
 var shots:int=int(stats["shots_per_attack"])
 stat_values[0].text=str(roundi(float(stats["profile"]["damage"])))+(" × %d"%shots if shots>1 else "")
 stat_values[1].text=("%.2f / sn"%stats["attack_rate"]).replace(".",",");stat_values[2].text=str(roundi(stats["health"]));stat_values[3].text="%%%d"%roundi(stats["crit"]*100)
 if is_instance_valid(controller):
  var data:Dictionary=controller.progression.for_id(str(catalog[index]["id"]))
  menu_note.text="Ustalık Sv. %d · %d puan  |  Karakter değişince koşu yetenekleri yenilenir."%[data["level"],data["points"]]
  if controller.hero.current_index==index:update_health(controller.hero.current_health,controller.hero.max_health)
func update_health(value:float,maximum:float)->void:
 super.update_health(value,maximum)
 if is_instance_valid(health_text):health_text.text="%d / %d"%[ceili(value),roundi(maximum)]
func bind_game(game:Node)->void:
 controller=game;panels=Panels.new();root.add_child(panels);panels.setup(self,game)
 level_up=LevelUp.new();root.add_child(level_up);level_up.setup(self,game);set_current(current)
 battle_text=make_label("",17,Color("f5df9b"),true);battle_text.size=Vector2(176,74);battle_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;root.add_child(battle_text)
 boss_text=make_label("DİKEN MUHAFIZI",18,Color("ffcf98"),true);boss_text.position=Vector2(110,152);boss_text.size=Vector2(500,30);boss_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(boss_text);boss_text.hide()
 boss_bar=HealthMeter.new();boss_bar.fill_color=Color("d07e59");boss_bar.position=Vector2(110,184);boss_bar.size=Vector2(500,8);root.add_child(boss_bar);boss_bar.hide()
 boss_intent=make_label("",14,Color("efbd83"),true);boss_intent.position=Vector2(85,198);boss_intent.size=Vector2(550,30);boss_intent.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(boss_intent);boss_intent.hide()
func is_blocking()->bool:return is_open or (is_instance_valid(panels) and panels.visible) or (is_instance_valid(victory) and victory.visible) or (is_instance_valid(level_up) and level_up.visible)
func refresh_visibility()->void:
 var modal:bool=(is_instance_valid(panels) and panels.visible) or (is_instance_valid(level_up) and level_up.visible);menu.visible=is_open and not modal;hud.visible=not is_blocking()
 hint.visible=not is_blocking() and (not is_instance_valid(controller) or controller.hero.travelled_distance<65)
 selection_toggled.emit(is_blocking())
 if is_instance_valid(controller):update_progress(controller.run_build)
func set_open(value:bool)->void:
 if is_instance_valid(victory):victory.hide()
 if is_instance_valid(level_up):level_up.dismiss()
 is_open=value
 if is_instance_valid(panels) and panels.visible:panels.hide()
 refresh_visibility()
 if value and current<cards.size():cards[current].grab_focus()
 if not value:
  if is_instance_valid(play_button):play_button.release_focus()
  present_pending_perks()
func update_progress(build)->void:
 level_label.text="Sv. %d"%build.level;xp_bar.max_value=build.threshold();xp_bar.value=build.experience
 skill_button.hide() # Selection opens automatically after collected EXP levels up.
 if is_instance_valid(battle_text):
  var director=controller.combat.director;var seconds:int=int(director.elapsed);battle_text.position=Vector2(get_viewport().get_visible_rect().size.x-198,90 if skill_button.visible else 24);battle_text.visible=not is_blocking()
  battle_text.text="BÖLÜM %03d · %02d:%02d\n%s · %d yenildi"%[maxi(1,controller.active_chapter),seconds/60,seconds%60,"MUHAFIZ" if director.boss_spawned else "DALGA %d / 3"%director.wave,director.kills]
  var boss=director.boss
  if not is_instance_valid(boss) or not boss.alive:boss=director.mini_boss
  boss_text.visible=is_instance_valid(boss) and boss.alive and not is_blocking();boss_bar.visible=boss_text.visible;boss_intent.visible=boss_text.visible
  if boss_bar.visible:
   boss_bar.max_value=boss.max_health;boss_bar.value=boss.health
   boss_text.text=boss.boss_name+(" · III" if boss.boss_phase==3 else (" · II" if boss.boss_phase==2 else " · I"))
   boss_intent.text="AÇIK VERDİ · %15 EK HASAR" if boss.state=="recover" else (str(boss.attack_plan.get("label","")) if boss.state in ["windup","active"] else "")
   boss_intent.modulate=Color("9de4c9") if boss.state=="recover" else Color.WHITE
func present_pending_perks()->void:
 if not is_instance_valid(controller) or not is_instance_valid(level_up):return
 if controller.run_build.pending<=0 or is_open or panels.visible or level_up.visible:return
 if controller.run_active or controller.chapter_finishing:level_up.open()

func back()->void:
 if is_instance_valid(level_up) and level_up.visible:
  if level_up.busy:return
  level_up.dismiss();set_open(true);return
 if is_instance_valid(victory) and victory.visible:controller.reset_run();set_open(true);return
 if is_instance_valid(panels) and panels.visible:panels.close()
 else:set_open(not is_open)
func layout()->void:
 super.layout()
 if is_instance_valid(skill_button):skill_button.position=Vector2(get_viewport().get_visible_rect().size.x-184,25)
 if is_instance_valid(victory):
  var box:Control=victory.get_node_or_null("VictoryContent")
  if box!=null:
   var extent:Vector2=get_viewport().get_visible_rect().size;box.scale=Vector2.ONE*minf(extent.x/720.,extent.y/1280.);box.position=(extent-box.size*box.scale)*.5
func _input(event:InputEvent)->void:
 if is_instance_valid(level_up) and level_up.visible:return
 if is_instance_valid(victory) and victory.visible:
  if event is InputEventScreenTouch and event.pressed:
   for button in victory_buttons:
    if button.get_global_rect().has_point(event.position):button.pressed.emit();get_viewport().set_input_as_handled();return
  return
 if is_instance_valid(panels) and panels.visible:return
 if event is InputEventScreenTouch and event.pressed:
  if skill_button.visible and skill_button.get_global_rect().has_point(event.position):skill_button.pressed.emit();get_viewport().set_input_as_handled();return
  if is_open:
   for item in [details_button,mastery_button]:
    if is_instance_valid(item) and item.get_global_rect().has_point(event.position):item.pressed.emit();get_viewport().set_input_as_handled();return
 super._input(event)
func apply_button(button:Button)->void:
 super.apply_button(button);button.add_theme_stylebox_override("disabled",style(Color("102019"),Color("344738"),12));button.add_theme_color_override("font_disabled_color",Color("718677"))

func show_victory(seconds:float,kills:int)->void:
 if is_instance_valid(victory):victory.queue_free()
 victory_buttons.clear();victory=Control.new();victory.z_index=20;root.add_child(victory);victory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new();shade.color=Color(.015,.04,.025,.93);victory.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var box:=Control.new();box.name="VictoryContent";box.size=Vector2(720,1280);victory.add_child(box)
 var extent:Vector2=get_viewport().get_visible_rect().size;box.scale=Vector2.ONE*minf(extent.x/720.,extent.y/1280.);box.position=(extent-box.size*box.scale)*.5
 var title:=make_label("BÖLÜM 1 TAMAMLANDI",34,Color("f4d68b"),true);title.position=Vector2(40,330);title.size=Vector2(640,70);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(title)
 var detail:=make_label("Yosunlu Harabeler\n\n%02d:%02d  ·  %d canavar yenildi\n\nUstalık gelişimin kaydedildi."%[int(seconds)/60,int(seconds)%60,kills],23,Color("d5e7cc"));detail.position=Vector2(60,435);detail.size=Vector2(600,270);detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(detail)
 for i in 2:
  var button:=Button.new();button.text="ANA MENÜ" if i==0 else "TEKRAR OYNA";button.position=Vector2(120,760+i*100);button.size=Vector2(480,76);apply_button(button);button.add_theme_font_override("font",ui_bold);button.add_theme_font_size_override("font_size",25);box.add_child(button);victory_buttons.append(button)
  button.pressed.connect(func():victory.hide();controller.reset_run();set_open(i==0))
 fade_in(victory,.3)
 refresh_visibility()
