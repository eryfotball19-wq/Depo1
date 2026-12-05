extends "res://scripts/interface.gd"
const LevelUp=preload("res://scripts/level_up_overlay.gd")
const Panels=preload("res://scripts/character_panels.gd")
const UITheme=preload("res://scripts/ui_theme.gd")
## A meter with a dark track and a soft highlight, for the themed HUD and boss bar.
class ThemedMeter extends "res://scripts/health_meter.gd":
 var track:=Color(0,0,0,.5)
 func _draw()->void:
  var radius:float=size.y*0.5;var start:=Vector2(radius,radius);var end:=Vector2(maxf(radius,size.x-radius),radius)
  draw_line(start,end,track,size.y,true);draw_circle(start,radius,track,true,-1,true);draw_circle(end,radius,track,true,-1,true)
  var portion:float=clampf(value/max_value,0,1)
  if portion<=0:return
  var filled:Vector2=start.lerp(end,portion)
  draw_line(start,filled,fill_color,size.y,true);draw_circle(start,radius,fill_color,true,-1,true);draw_circle(filled,radius,fill_color,true,-1,true)
  if size.y>=6 and filled.x-start.x>2:draw_line(start+Vector2(1,-radius*.38),filled+Vector2(-1,-radius*.38),Color(1,1,1,.28),maxf(1.,size.y*.22),true)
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
 xp_bar=ThemedMeter.new();xp_bar.position=Vector2(73,96);xp_bar.size=Vector2(166,5);xp_bar.fill_color=Color("d8bf74");xp_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(xp_bar)
 if is_instance_valid(health_bar) and health_bar.get_script()==HealthMeter:
  # Same meter, themed track: swap it in place so update_health keeps working.
  var meter:=ThemedMeter.new();meter.position=health_bar.position;meter.size=Vector2(health_bar.size.x,8);meter.fill_color=health_bar.fill_color;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
  meter.max_value=health_bar.max_value;meter.value=health_bar.value
  health_bar.add_sibling(meter);health_bar.get_parent().remove_child(health_bar);health_bar.queue_free();health_bar=meter
 skill_button=Button.new();skill_button.text="YETENEK SEÇ";skill_button.size=Vector2(166,54);apply_button(skill_button);skill_button.add_theme_font_override("font",ui_bold);skill_button.add_theme_font_size_override("font_size",17);root.add_child(skill_button);skill_button.hide();skill_button.pressed.connect(func():if is_instance_valid(panels):panels.open("perks"))
 style_hud()
## In-battle HUD colours follow the active UI palette (re-applied when a run starts).
func style_hud()->void:
 var p:=UITheme.palette()
 hud.add_theme_stylebox_override("panel",UITheme.box(Color(p.panel,.86),Color(p.border,.95),14,2,Color(0,0,0,.35),8))
 for item in [character_name,weapon_name,level_label,health_text]:
  if not is_instance_valid(item):continue
  item.add_theme_color_override("font_shadow_color",Color(0,0,0,.6));item.add_theme_constant_override("shadow_offset_y",1)
 if is_instance_valid(character_name):character_name.add_theme_color_override("font_color",p.text)
 if is_instance_valid(weapon_name):weapon_name.add_theme_color_override("font_color",p.muted)
 level_label.add_theme_color_override("font_color",p.accent);health_text.add_theme_color_override("font_color",p.text.lerp(p.muted,.3))
 xp_bar.fill_color=p.accent;xp_bar.track=Color(p.bg_bottom,.8);xp_bar.queue_redraw()
 if health_bar is ThemedMeter:health_bar.track=Color(p.bg_bottom,.8);health_bar.queue_redraw()
 if is_instance_valid(battle_text):
  battle_text.add_theme_color_override("font_color",p.accent_hot);battle_text.add_theme_color_override("font_outline_color",Color(p.bg_bottom,.85));battle_text.add_theme_constant_override("outline_size",5)
 if is_instance_valid(boss_bar):
  boss_bar.fill_color=p.primary_hot.lightened(.12);boss_bar.track=Color(p.bg_bottom,.85)
  boss_text.add_theme_color_override("font_color",p.accent_hot);boss_text.add_theme_color_override("font_outline_color",Color(p.bg_bottom,.9))
  boss_intent.add_theme_color_override("font_outline_color",Color(p.bg_bottom,.9))
  var frame:Panel=boss_bar.get_node_or_null("Frame")
  if frame!=null:frame.add_theme_stylebox_override("panel",UITheme.box(Color(p.panel,.82),Color(p.border,.95),10,2,Color(0,0,0,.3),6))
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
 battle_text=make_label("",16,Color("f5df9b"),true);battle_text.size=Vector2(320,56);battle_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;battle_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;battle_text.add_theme_constant_override("line_spacing",-2);root.add_child(battle_text)
 boss_text=make_label("DİKEN MUHAFIZI",19,Color("ffcf98"),true);boss_text.position=Vector2(110,150);boss_text.size=Vector2(500,30);boss_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;boss_text.add_theme_constant_override("outline_size",6);root.add_child(boss_text);boss_text.hide()
 boss_bar=ThemedMeter.new();boss_bar.fill_color=Color("d07e59");boss_bar.position=Vector2(110,184);boss_bar.size=Vector2(500,10);boss_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(boss_bar);boss_bar.hide()
 var frame:=Panel.new();frame.name="Frame";frame.show_behind_parent=true;frame.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.position=Vector2(-6,-5);frame.size=Vector2(512,20);boss_bar.add_child(frame)
 boss_intent=make_label("",14,Color("efbd83"),true);boss_intent.position=Vector2(85,200);boss_intent.size=Vector2(550,30);boss_intent.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;boss_intent.add_theme_constant_override("outline_size",5);root.add_child(boss_intent);boss_intent.hide()
 style_hud()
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
  style_hud()
  present_pending_perks()
func update_progress(build)->void:
 level_label.text="Sv. %d"%build.level;xp_bar.max_value=build.threshold();xp_bar.value=build.experience
 skill_button.hide() # Selection opens automatically after collected EXP levels up.
 if is_instance_valid(battle_text):
  var director=controller.combat.director;var seconds:int=int(director.elapsed);battle_text.position=Vector2(get_viewport().get_visible_rect().size.x-16-battle_text.size.x,90 if skill_button.visible else 22);battle_text.visible=not is_blocking()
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
    if not button.disabled and button.get_global_rect().has_point(event.position):button.pressed.emit();get_viewport().set_input_as_handled();return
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
 var p:=UITheme.palette()
 victory_buttons.clear();victory=Control.new();victory.z_index=20;root.add_child(victory);victory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=Control.new();shade.name="Shade";victory.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 shade.draw.connect(func():
  var s:Vector2=shade.size
  shade.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(s.x,0),s,Vector2(0,s.y)]),PackedColorArray([Color(p.bg_top,.94),Color(p.bg_top,.94),Color(p.bg_bottom,.97),Color(p.bg_bottom,.97)])))
 var box:=Control.new();box.name="VictoryContent";box.size=Vector2(720,1280);box.mouse_filter=Control.MOUSE_FILTER_IGNORE;victory.add_child(box)
 box.set_meta("spin",0.);box.set_meta("reveal",0.);box.draw.connect(_draw_victory.bind(box))
 var extent:Vector2=get_viewport().get_visible_rect().size;box.scale=Vector2.ONE*minf(extent.x/720.,extent.y/1280.);box.position=(extent-box.size*box.scale)*.5
 # The first two Labels must stay title and detail: interface_007 rewrites them.
 var title:Label=UITheme.label("BÖLÜM 1 TAMAMLANDI",42,p.accent_hot,true,2);title.name="Title";title.position=Vector2(20,480);title.size=Vector2(680,66);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 title.add_theme_color_override("font_outline_color",Color(p.bg_bottom,.9));title.add_theme_constant_override("outline_size",10);title.pivot_offset=title.size*.5
 var stats:=Panel.new();stats.name="Stats";stats.position=Vector2(100,582);stats.size=Vector2(520,196);stats.mouse_filter=Control.MOUSE_FILTER_IGNORE;stats.add_theme_stylebox_override("panel",UITheme.box(Color(p.panel,.88),Color(p.border,.9),18,2,Color(0,0,0,.4),16));box.add_child(stats)
 box.add_child(title)
 var detail:Label=UITheme.label("Yosunlu Harabeler\n%02d:%02d  ·  %d canavar yenildi\nUstalık gelişimin kaydedildi."%[int(seconds)/60,int(seconds)%60,kills],23,p.text,false);detail.name="Detail";detail.position=Vector2(110,590);detail.size=Vector2(500,180);detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 detail.add_theme_constant_override("line_spacing",6);box.add_child(detail)
 var eyebrow:Label=UITheme.label("ZAFER",18,p.accent,true,10);eyebrow.name="Eyebrow";eyebrow.position=Vector2(160,446);eyebrow.size=Vector2(400,30);eyebrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(eyebrow)
 for i in 2:
  var button:=Button.new();button.text="ANA MENÜ" if i==0 else "TEKRAR OYNA";button.size=Vector2(480,76);button.position=Vector2(120,760+i*100);box.add_child(button);victory_buttons.append(button)
  button.pressed.connect(func():victory.hide();controller.reset_run();set_open(i==0))
 victory.modulate.a=0.
 _finish_victory.call_deferred(victory)
 refresh_visibility()

## Runs after subclasses have added their buttons (interface_007 appends
## "SONRAKİ BÖLÜM"): ranks the buttons, then plays the entrance.
func _finish_victory(target:Control)->void:
 if not is_instance_valid(target) or target!=victory:return
 var box:Control=victory.get_node("VictoryContent")
 for node in box.get_children():
  for key in ["press_tween","enter_tween"]:
   if not node.has_meta(key):node.set_meta(key,false) # ui_theme reads them with get_meta(key, null)
 var menu_button:Button=victory_buttons[0];var retry:Button=victory_buttons[1]
 var ranked:Array=[retry,menu_button]
 if victory_buttons.size()>2:ranked=[victory_buttons[2],retry,menu_button]
 for i in ranked.size():
  var button:Button=ranked[i];var lead:bool=i==0
  button.position=Vector2(110 if lead else 140,830 if lead else 940+(i-1)*92);button.size=Vector2(500 if lead else 440,90 if lead else 74)
  button.pivot_offset=button.size*.5
  UITheme.style_button(button,lead,18,28 if lead else 22)
 victory.modulate.a=1.
 var title:Label=box.get_node("Title")
 var tween:=victory.create_tween().set_parallel(true)
 var shade:Control=victory.get_node("Shade");shade.modulate.a=0.;tween.tween_property(shade,"modulate:a",1.,.22)
 tween.tween_method(func(v:float):box.set_meta("reveal",v);box.queue_redraw(),0.,1.,.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 title.scale=Vector2.ONE*.5;title.modulate.a=0.
 tween.tween_property(title,"modulate:a",1.,.12).set_delay(.08)
 tween.tween_property(title,"scale",Vector2.ONE,.32).set_delay(.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 var risers:Array=[box.get_node("Eyebrow"),box.get_node("Stats"),box.get_node("Detail")]
 risers.append_array(ranked)
 UITheme.stagger_in(risers,.045,22.,.26)
 var spin:=box.create_tween().set_loops()
 spin.tween_method(func(v:float):box.set_meta("spin",v);box.queue_redraw(),0.,TAU,40.)
 victory.hidden.connect(spin.kill)

func _draw_victory(box:Control)->void:
 var p:=UITheme.palette();var c:=Vector2(360,342)
 var r:float=ease(float(box.get_meta("reveal",0.)),.4);var spin:float=float(box.get_meta("spin",0.))
 for i in 7:box.draw_circle(c,330.-i*42.,Color(p.glow,(.02+i*.007)*r),true,-1,true)
 for i in (24 if r>.02 else 0):
  var d:=Vector2.RIGHT.rotated(float(i)*TAU/24+spin);var side:=d.orthogonal()*(13. if i%2==0 else 7.)
  var reach:float=(300. if i%2==0 else 210.)*r
  box.draw_colored_polygon(PackedVector2Array([c+d*70+side,c+d*70-side,c+d*(70+reach)]),Color(p.glow,(.11 if i%2==0 else .07)*r))
 box.draw_circle(c,78,Color(p.bg_bottom,.9),true,-1,true)
 box.draw_arc(c,78,0,TAU,80,Color(p.accent,.95),2.5,true)
 box.draw_arc(c,90,0,TAU,80,Color(p.accent,.35*r),1.4,true)
 # Eight-pointed star crest.
 var star:=PackedVector2Array()
 for k in 16:star.append(c+Vector2.UP.rotated(float(k)*TAU/16)*(54. if k%2==0 else 24.)*lerpf(.6,1.,r))
 box.draw_colored_polygon(star,p.accent)
 var inner:=PackedVector2Array()
 for k in 16:inner.append(c+Vector2.UP.rotated(float(k)*TAU/16)*(30. if k%2==0 else 14.)*lerpf(.6,1.,r))
 box.draw_colored_polygon(inner,p.accent_hot)
 box.draw_circle(c,8,p.primary,true,-1,true)
 # Laurel sprigs either side of the crest.
 for s in [-1.,1.]:
  for k in 5:
   var a:float=PI*.5+s*(.55+k*.26);var at:=c+Vector2(cos(a),sin(a))*104.
   var leaf:=Vector2(cos(a+s*1.2),sin(a+s*1.2))*13.
   box.draw_line(at-leaf*.5,at+leaf,Color(p.accent,.8*r),5.,true)
 box.draw_line(Vector2(190,560),Vector2(530,560),Color(p.border,.8),1.2,true)
 var dm:=Vector2(360,560);box.draw_colored_polygon(PackedVector2Array([dm+Vector2(0,-6),dm+Vector2(6,0),dm+Vector2(0,6),dm+Vector2(-6,0)]),p.accent)
