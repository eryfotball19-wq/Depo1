extends CanvasLayer

signal character_picked(index: int)
signal selection_toggled(open: bool)
const Stats = preload("res://scripts/character_stats.gd")
const HealthMeter = preload("res://scripts/health_meter.gd")
const Art = preload("res://scripts/project_art.gd")
var catalog:Array=[]
var current:int=1
var root:Control
var hud:Panel
var portrait:TextureRect
var character_name:Label
var weapon_name:Label
var health_bar:Control
var menu:Control
var menu_content:Control
var hero_image:TextureRect
var hero_name:Label
var role_label:Label
var menu_weapon:Label
var passive_title:Label
var passive_text:Label
var stat_values:Array[Label]=[]
var cards:Array[Button]=[]
var play_button:Button
var hint:Label
var is_open:bool=true
var ui_regular: Font
var ui_bold: Font
var title_font: Font

func build(entries:Array)->void:
 title_font = Art.font("res://assets/fonts/damage_b.ttf")
 ui_bold = Art.font("res://assets/fonts/ui_bold.ttf")
 ui_regular = Art.font("res://assets/fonts/ui_regular.ttf")
 catalog=entries
 root=Control.new();root.name="GameInterface";root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 build_hud()
 build_main_menu()
 get_viewport().size_changed.connect(layout)
 layout();set_current(1)
 hud.hide();menu.show()

func build_hud()->void:
 hud=Panel.new();hud.name="HealthHUD";hud.position=Vector2(18,18);hud.size=Vector2(258,84)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hud.add_theme_stylebox_override("panel",style(Color(0.035,0.065,0.06,0.86),Color(0.52,0.61,0.38,0.65),12))
 root.add_child(hud)
 portrait=TextureRect.new();portrait.position=Vector2(8,8);portrait.size=Vector2(52,64);setup_image(portrait);hud.add_child(portrait)
 character_name=make_label("",21,Color("fff5da"),true);character_name.position=Vector2(72,4);hud.add_child(character_name)
 weapon_name=make_label("",12,Color("c1d5c1"));weapon_name.position=Vector2(73,35);hud.add_child(weapon_name)
 health_bar=HealthMeter.new();health_bar.position=Vector2(73,60);health_bar.size=Vector2(166,7)
 health_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hud.add_child(health_bar)
 hint=make_label("Hareket et · Menzildeki düşmana sürekli otomatik ateş",15,Color("e1eccf"));hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hint.add_theme_color_override("font_shadow_color",Color("18251a"));hint.add_theme_constant_override("shadow_offset_y",2)
 root.add_child(hint)

func build_main_menu()->void:
 menu=Control.new();menu.name="MainMenu";menu.z_index=2;menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(menu);menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var bg:=TextureRect.new();bg.texture=Art.texture("res://assets/art/forest_refined.png");bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new();shade.color=Color(0.015,0.04,0.035,0.79);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 menu.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 menu_content=Control.new();menu_content.size=Vector2(720,1280);menu_content.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(menu_content)
 var title:=make_label("KAHRAMANLAR",38,Color("f2d48c"),true);title.add_theme_font_override("font",title_font);title.position=Vector2(40,36);menu_content.add_child(title)
 var subtitle:=make_label("Karakterini seç, savaşa hazırlan.",18,Color("bdcbb8"));subtitle.position=Vector2(42,91);menu_content.add_child(subtitle)
 var ver:=make_label("0.0.5.2",15,Color("acb79b"));ver.position=Vector2(607,54);menu_content.add_child(ver)
 var stage:=Panel.new();stage.position=Vector2(55,467);stage.size=Vector2(260,36);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stage.add_theme_stylebox_override("panel",style(Color(0.02,0.06,0.04,0.65),Color(0.63,0.65,0.37,0.3),24));menu_content.add_child(stage)
 hero_image=TextureRect.new();hero_image.position=Vector2(54,144);hero_image.size=Vector2(272,354);setup_image(hero_image);menu_content.add_child(hero_image)
 hero_name=make_label("",32,Color("fff1cc"),true);hero_name.position=Vector2(364,155);hero_name.size=Vector2(314,49);menu_content.add_child(hero_name)
 role_label=make_label("",17,Color("bdcfbd"));role_label.position=Vector2(366,204);role_label.size=Vector2(310,48);role_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;menu_content.add_child(role_label)
 menu_weapon=make_label("",17,Color("e5c47f"),true);menu_weapon.position=Vector2(366,253);menu_weapon.size=Vector2(310,30);menu_content.add_child(menu_weapon)
 var names=["SALDIRI","SALDIRI HIZI","CAN","KRİTİK ŞANSI"]
 for i in range(4):
  var box:=Panel.new();box.position=Vector2(364+(i%2)*160,302+(i/2)*92);box.size=Vector2(150,82);box.mouse_filter=Control.MOUSE_FILTER_IGNORE
  box.add_theme_stylebox_override("panel",style(Color(0.055,0.09,0.08,0.86),Color(0.46,0.48,0.30,0.5),10));menu_content.add_child(box)
  var caption:=make_label(names[i],12,Color("a6b6a3"),true);caption.position=Vector2(12,10);box.add_child(caption)
  var value:=make_label("",25,Color("fff0c7"),true);value.position=Vector2(12,30);box.add_child(value);stat_values.append(value)
 var passive:=Panel.new();passive.position=Vector2(40,531);passive.size=Vector2(640,109);passive.mouse_filter=Control.MOUSE_FILTER_IGNORE
 passive.add_theme_stylebox_override("panel",style(Color(0.045,0.105,0.105,0.93),Color(0.38,0.61,0.56,0.65),14));menu_content.add_child(passive)
 passive_title=make_label("",23,Color("c0e2d0"),true);passive_title.position=Vector2(18,15);passive.add_child(passive_title)
 passive_text=make_label("",18,Color("d6e0cd"));passive_text.position=Vector2(19,55);passive_text.size=Vector2(600,42);passive_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;passive.add_child(passive_text)
 var choose:=make_label("SEKİZ FARKLI OYUN TARZI",15,Color("cab47e"),true);choose.position=Vector2(42,668);menu_content.add_child(choose)
 for i in catalog.size():
  var card:=Button.new();card.position=Vector2(40+(i%4)*163,708+(i/4)*178);card.size=Vector2(151,164)
  apply_button(card);menu_content.add_child(card);cards.append(card)
  var image:=TextureRect.new();image.position=Vector2(17,8);image.size=Vector2(117,117);setup_image(image);image.texture=make_portrait(catalog[i],false);card.add_child(image)
  var name_label:=make_label(str(catalog[i]["name"]),15,Color("e8e7cf"),true);name_label.position=Vector2(4,131);name_label.size=Vector2(143,26);name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;card.add_child(name_label)
  card.pressed.connect(_on_pick.bind(i))
 play_button=Button.new();play_button.name="Play";play_button.text="OYNA";play_button.position=Vector2(40,1094);play_button.size=Vector2(640,78)
 play_button.add_theme_font_override("font",ui_bold);play_button.add_theme_font_size_override("font_size",29)
 play_button.add_theme_color_override("font_color",Color("1d291d"));play_button.add_theme_color_override("font_hover_color",Color("162419"))
 play_button.add_theme_color_override("font_pressed_color",Color("162419"))
 play_button.add_theme_stylebox_override("normal",style(Color("c8a552"),Color("f0d58b"),14))
 play_button.add_theme_stylebox_override("hover",style(Color("e1bc63"),Color("ffe5a1"),14))
 play_button.add_theme_stylebox_override("pressed",style(Color("b08d3f"),Color("f5de9d"),14))
 play_button.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,Color("fff0bd"),14))
 menu_content.add_child(play_button);play_button.pressed.connect(func():set_open(false))
 var note:=make_label("Pasif bonuslar karakter özelliklerine uygulanır.",15,Color("a8b8a3"));note.position=Vector2(40,1201);note.size=Vector2(640,25);note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;menu_content.add_child(note)

func _on_pick(index:int)->void:
 set_current(index);character_picked.emit(index)

func set_current(index:int)->void:
 current=index
 if catalog.is_empty():return
 var entry:Dictionary=catalog[index];var stats:Dictionary=Stats.for_id(str(entry["id"]));var profile:Dictionary=stats["profile"]
 update_hud_character(entry, stats)
 hero_image.texture=make_portrait(entry,false)
 hero_name.text=str(entry["name"]);role_label.text=str(stats["role"]);menu_weapon.text=str(profile["name"])
 var shots:int=int(stats["shots_per_attack"])
 stat_values[0].text=str(profile["damage"])+( " × %d"%shots if shots>1 else "")
 stat_values[1].text=("%.2f / sn"%float(stats["attack_rate"])).replace(".",",")
 stat_values[2].text=str(roundi(float(stats["health"])))
 stat_values[3].text="%%%d"%roundi(float(stats["crit"])*100)
 passive_title.text="PASİF  ·  "+str(stats["passive"]);passive_text.text=str(stats["passive_text"])
 for i in cards.size():
  cards[i].add_theme_stylebox_override("normal",style(Color(0.12,0.23,0.20,0.96) if i==index else Color(0.035,0.065,0.06,0.93),Color("e7cc83") if i==index else Color("52634b"),12,2 if i==index else 1))

func update_hud_character(entry: Dictionary, stats: Dictionary) -> void:
 character_name.text = str(entry["name"])
 weapon_name.text = str(stats["profile"]["name"])
 portrait.texture = make_portrait(entry, true)
 update_health(float(stats["health"]), float(stats["health"]))

func update_health(value:float,maximum:float)->void:
 health_bar.max_value=maximum;health_bar.value=value

func set_open(value:bool)->void:
 is_open=value;menu.visible=value;hud.visible=not value
 hint.visible=not value
 selection_toggled.emit(value)
 if value and current<cards.size():cards[current].grab_focus()
 if not value:play_button.release_focus()

func layout()->void:
 var size:Vector2=get_viewport().get_visible_rect().size
 var factor:float=minf(size.x/720.0,size.y/1280.0)
 menu_content.scale=Vector2.ONE*factor;menu_content.position=(size-Vector2(720,1280)*factor)*0.5
 hint.position=Vector2(150,size.y-48);hint.size=Vector2(maxf(200,size.x-300),28)

func make_portrait(entry:Dictionary,head_only:bool)->AtlasTexture:
 var r:Array=entry["regions"][0];var image:=AtlasTexture.new();image.atlas=Art.texture(str(entry["texture"]))
 image.region=Rect2(r[0],r[1],r[2],float(r[3])*(0.64 if head_only else 1.0));return image

func setup_image(image:TextureRect)->void:
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var mat:=ShaderMaterial.new();mat.shader=preload("res://assets/art/character_cutout.gdshader");image.material=mat

func _input(event:InputEvent)->void:
 if not is_open or not event is InputEventScreenTouch or not event.pressed:return
 if is_instance_valid(play_button) and play_button.get_global_rect().has_point(event.position):
  set_open(false);get_viewport().set_input_as_handled();return
 for i in cards.size():
  if cards[i].get_global_rect().has_point(event.position):
   _on_pick(i);get_viewport().set_input_as_handled();return

func make_label(text:String,size:int,color:Color=Color.WHITE,bold:bool=false)->Label:
 var l:=Label.new();l.text=text;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_font_override("font",ui_bold if bold else ui_regular);l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",color);return l

func style(background:Color,border:Color,radius:int,border_size:int=1)->StyleBoxFlat:
 var s:=StyleBoxFlat.new();s.bg_color=background;s.border_color=border;s.set_border_width_all(border_size);s.set_corner_radius_all(radius);return s

func apply_button(button:Button)->void:
 button.add_theme_stylebox_override("normal",style(Color("13271e"),Color("58684b"),12))
 button.add_theme_stylebox_override("hover",style(Color("244632"),Color("d6c284"),12))
 button.add_theme_stylebox_override("pressed",style(Color("30543a"),Color("ffe0a2"),12))
 button.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,Color("e6d194"),12))
 add_press_feedback(button)

## A short squeeze on press and a springy release, scaled around the centre,
## so every styled button responds to touch instead of only changing colour.
func add_press_feedback(button:Button)->void:
 if button.has_meta("press_feedback"):return
 button.set_meta("press_feedback",true)
 var center:=func():button.pivot_offset=button.size*.5
 button.resized.connect(center);center.call()
 button.button_down.connect(func():_tween_scale(button,Vector2.ONE*.95,.06,Tween.TRANS_QUAD))
 button.button_up.connect(func():_tween_scale(button,Vector2.ONE,.16,Tween.TRANS_BACK))

func _tween_scale(node:Control,target:Vector2,time:float,transition:Tween.TransitionType)->void:
 var previous=node.get_meta("press_tween") if node.has_meta("press_tween") else null
 if previous is Tween and previous.is_valid():previous.kill()
 if not node.is_inside_tree():node.scale=target;return
 var tween:=node.create_tween().set_trans(transition).set_ease(Tween.EASE_OUT)
 tween.tween_property(node,"scale",target,time);node.set_meta("press_tween",tween)

## Fades a freshly shown panel in rather than popping it onto the screen.
func fade_in(node:CanvasItem,time:float=.18)->void:
 var previous=node.get_meta("fade_tween") if node.has_meta("fade_tween") else null
 if previous is Tween and previous.is_valid():previous.kill()
 node.modulate.a=0.
 if not node.is_inside_tree():node.modulate.a=1.;return
 var tween:=node.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
 tween.tween_property(node,"modulate:a",1.,time);node.set_meta("fade_tween",tween)
