extends CanvasLayer
signal changed()
const MODE_NAMES=["Otomatik","Akıcı","Dengeli","Yüksek"]
const LEVEL_NAMES=["Akıcı","Dengeli","Yüksek"]
const SAVE_PATH="user://settings_0074.cfg"
const UITheme=preload("res://scripts/ui_theme.gd")
const SHEET_SIZE:=Vector2(620,900)
const ROW_POSITIONS:=[Vector2(36,228),Vector2(36,310),Vector2(36,392),Vector2(36,474),Vector2(36,556),Vector2(36,664),Vector2(36,768)]
var game:Node
var mode:int=0
var level:int=1
var target_fps:int=60
var show_metrics:bool=true
var screen_shake:bool=false
var muted:bool=false
var average_ms:float=16.67
var slow_seconds:float=0.0
var fast_seconds:float=0.0
var sample_clock:float=0.0
var viewport_clock:float=0.0
var metrics:Label
var overlay:Control
var sheet:Panel
var buttons:Array[Button]=[]
var summary:Label
var ambience:Node2D
var touch_button:Button
var touch_id:int=-1
var last_error:Error=OK
var samples:Array[float]=[]
var previous_frame_usec:int=0

func setup(owner_game:Node)->void:
 game=owner_game;layer=30
 var config:=ConfigFile.new()
 if not FileAccess.file_exists(SAVE_PATH):
  for version in ["0.0.9.4","0.0.9.3","0.0.9.2","0.0.9.1","0.0.9.0","0.0.8.9","0.0.8.8","0.0.8.7","0.0.8.6","0.0.8.5","0.0.8.4","0.0.8.3","0.0.8.2","0.0.8.1","0.0.8","0.0.7.9","0.0.7.8","0.0.7.7","0.0.7.6","0.0.7.5","0.0.7.4"]:
   var previous:String=OS.get_user_data_dir().get_base_dir().path_join(version+"/settings_0074.cfg")
   if config.load(previous)==OK:
    config.save(SAVE_PATH);break
 if config.load(SAVE_PATH)==OK:
  mode=clampi(int(config.get_value("video","mode",0)),0,3)
  target_fps=int(config.get_value("video","fps",60))
  if target_fps not in [30,60,120]:target_fps=60
  show_metrics=bool(config.get_value("video","metrics",true))
  screen_shake=bool(config.get_value("video","shake",false)) if int(config.get_value("video","motion_revision",0))>=82 else false
  muted=bool(config.get_value("audio","muted",false))
 ambience=preload("res://scripts/battle_visuals.gd").new()
 game.add_child(ambience);ambience.setup(game.hero,game.interface)
 metrics=game.interface.make_label("",15,Color("d9eedb"),true)
 metrics.add_theme_color_override("font_shadow_color",Color("0d1720"))
 metrics.add_theme_constant_override("shadow_offset_y",2)
 metrics.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 metrics.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(metrics)
 build_panel()
 get_viewport().size_changed.connect(layout)
 layout();apply_settings()

func build_panel()->void:
 overlay=Control.new();add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var veil:=ColorRect.new();veil.name="Veil";veil.color=Color(.015,.025,.035,.94);veil.mouse_filter=Control.MOUSE_FILTER_STOP
 overlay.add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 sheet=Panel.new();sheet.size=SHEET_SIZE;sheet.pivot_offset=SHEET_SIZE*.5;overlay.add_child(sheet);sheet.draw.connect(_draw_sheet)
 var eyebrow:Label=UITheme.label("AYARLAR",15,Color.WHITE,true,6);eyebrow.name="Eyebrow";eyebrow.position=Vector2(36,30);eyebrow.size=Vector2(548,24);sheet.add_child(eyebrow)
 var heading:Label=UITheme.label("GÖRÜNTÜ VE AKICILIK",30,Color.WHITE,true,2);heading.name="Heading";heading.position=Vector2(36,54);heading.size=Vector2(548,46);sheet.add_child(heading)
 summary=UITheme.label("",18,Color.WHITE,false)
 summary.position=Vector2(36,118);summary.size=Vector2(548,84);summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;sheet.add_child(summary)
 for i in 7:
  var button:=Button.new();button.position=ROW_POSITIONS[i];button.size=Vector2(548,84 if i==6 else 70)
  for key in ["press_tween","enter_tween"]:button.set_meta(key,false) # ui_theme reads them with get_meta(key, null)
  sheet.add_child(button);buttons.append(button)
  if i<5:
   button.alignment=HORIZONTAL_ALIGNMENT_LEFT
   var cycle:Label=UITheme.label("‹  ›",20,Color.WHITE,true);cycle.name="Cycle";cycle.position=Vector2(470,0);cycle.size=Vector2(60,70);cycle.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;cycle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;button.add_child(cycle)
  button.pressed.connect(activate.bind(i))
 style_panel()
 overlay.hide()

## Applies the active UI palette; called again on every open so menu theme changes show up.
func style_panel()->void:
 var p:=UITheme.palette()
 overlay.get_node("Veil").color=Color(p.bg_bottom,.92)
 sheet.add_theme_stylebox_override("panel",UITheme.box(Color(p.panel,.98),p.border,24,2,Color(0,0,0,.55),28))
 sheet.get_node("Eyebrow").add_theme_color_override("font_color",p.accent)
 var heading:Label=sheet.get_node("Heading");heading.add_theme_color_override("font_color",p.accent_hot)
 summary.add_theme_color_override("font_color",p.text.lerp(p.muted,.4))
 for i in buttons.size():
  var button:=buttons[i]
  UITheme.style_button(button,i==6,16,25 if i==6 else 20)
  if i<5:
   for state in ["normal","hover","pressed","focus","disabled"]:
    var box:StyleBox=button.get_theme_stylebox(state);box.content_margin_left=24
   var cycle:Label=button.get_node("Cycle");cycle.add_theme_color_override("font_color",p.accent)
 sheet.queue_redraw()

func _draw_sheet()->void:
 var p:=UITheme.palette()
 sheet.draw_line(Vector2(36,212),Vector2(SHEET_SIZE.x-36,212),Color(p.border,.8),1.2,true)
 sheet.draw_line(Vector2(36,646),Vector2(SHEET_SIZE.x-36,646),Color(p.border,.45),1.,true)
 var d:=Vector2(SHEET_SIZE.x*.5,212)
 sheet.draw_colored_polygon(PackedVector2Array([d+Vector2(0,-6),d+Vector2(6,0),d+Vector2(0,6),d+Vector2(-6,0)]),p.accent)
 for x in [22.0,SHEET_SIZE.x-22.0]:
  var sx:float=1.0 if x<100 else -1.0
  for y in [22.0,SHEET_SIZE.y-22.0]:
   var sy:float=1.0 if y<100 else -1.0
   sheet.draw_polyline(PackedVector2Array([Vector2(x,y+20*sy),Vector2(x,y),Vector2(x+20*sx,y)]),Color(p.accent,.45),1.4,true)

func _animate_open()->void:
 var fit:float=sheet.scale.x
 overlay.modulate.a=0.;sheet.scale=Vector2.ONE*fit*.94
 var tween:=overlay.create_tween().set_parallel(true)
 tween.tween_property(overlay,"modulate:a",1.,.16).set_trans(Tween.TRANS_SINE)
 tween.tween_property(sheet,"scale",Vector2.ONE*fit,.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 UITheme.stagger_in(buttons,.03,16.,.22)

func activate(index:int)->void:
 match index:
  0:mode=(mode+1)%4
  1:target_fps={30:60,60:120,120:30}[target_fps]
  2:show_metrics=not show_metrics
  3:screen_shake=not screen_shake
  4:muted=not muted
  5:
   mode=0;target_fps=60;show_metrics=true;screen_shake=false;muted=false
  6:close_panel();return
 apply_settings();save_settings();refresh_labels()

func apply_settings()->void:
 level=1 if mode==0 else mode-1
 # Physics is always 60 Hz, even with a 30 or 120 FPS rendering limit.
 Engine.max_fps=target_fps
 AudioServer.set_bus_mute(0,muted)
 slow_seconds=0;fast_seconds=0
 apply_level()

func apply_level()->void:
 game.combat.quality_level=level
 game.world.apply_quality(level)
 ambience.quality_level=level
 for enemy in game.combat.targets:enemy.visual_hz=[20.0,30.0,60.0][level]
 var materials:Array=game.world.foreground_materials.values()
 if game.world.terrain_material!=null:materials.append(game.world.terrain_material)
 for material in materials:material.set_shader_parameter("detail_quality",level)
 changed.emit()

func save_settings()->void:
 var config:=ConfigFile.new()
 config.set_value("video","mode",mode);config.set_value("video","fps",target_fps)
 config.set_value("video","metrics",show_metrics);config.set_value("video","shake",screen_shake)
 config.set_value("video","motion_revision",82)
 config.set_value("audio","muted",muted)
 last_error=config.save(SAVE_PATH)

func open_panel()->void:
 game.interface.home.close_panel();overlay.show();style_panel();layout();_animate_open();refresh_labels();buttons[0].grab_focus()
func close_panel()->void:
 overlay.hide();touch_button=null;touch_id=-1
func refresh_labels()->void:
 summary.text="0.0.9.5 · %s\nKalite ayarı efekt yoğunluğunu değiştirir. Düşman sayısı ve saldırılar tüm ayarlarda aynıdır."%LEVEL_NAMES[level]
 if last_error!=OK:summary.text="Ayarlar bu oturumda uygulandı fakat kaydedilemedi."
 buttons[0].text="GRAFİK  ·  "+MODE_NAMES[mode]
 buttons[1].text="KARE SINIRI  ·  %d FPS"%target_fps
 buttons[2].text="FPS GÖSTERGESİ  ·  "+("AÇIK" if show_metrics else "KAPALI")
 buttons[3].text="EKRAN SARSINTISI  ·  "+("AÇIK" if screen_shake else "KAPALI")
 buttons[4].text="SES  ·  "+("KAPALI" if muted else "AÇIK")
 buttons[5].text="VARSAYILANA DÖN"
 buttons[6].text="GERİ"

func layout()->void:
 var extent:=get_viewport().get_visible_rect().size
 metrics.position=Vector2(maxf(10,extent.x-320),extent.y-102);metrics.size=Vector2(300,55)
 if is_instance_valid(sheet):
  sheet.scale=Vector2.ONE*minf((extent.x-40)/SHEET_SIZE.x,(extent.y-60)/SHEET_SIZE.y)
  sheet.position=(extent-SHEET_SIZE)*.5

func _process(delta:float)->void:
 if not is_instance_valid(game) or not game.ready_for_play:return
 var now:int=Time.get_ticks_usec()
 var frame_ms:float=float(now-previous_frame_usec)/1000. if previous_frame_usec>0 else 0.
 previous_frame_usec=now
 var blocked:bool=game.interface.is_blocking()
 metrics.visible=show_metrics and not blocked
 viewport_clock-=delta
 if viewport_clock<=0:
  viewport_clock=.10
  var canvas:Transform2D=game.get_viewport().get_canvas_transform().affine_inverse()
  var size:Vector2=game.get_viewport_rect().size
  var area:=Rect2(canvas*Vector2.ZERO,Vector2.ZERO).expand(canvas*size).grow(160)
  game.combat.visible_world=area;ambience.visible_world=area
  for enemy in game.combat.targets:enemy.render_visible=area.has_point(enemy.position)
 if blocked or delta<=0 or frame_ms<=0.:
  previous_frame_usec=0
  return
 var ms:float=frame_ms
 average_ms=lerpf(average_ms,ms,1.0-exp(-2.0*delta))
 samples.append(ms)
 if samples.size()>120:samples.pop_front()
 sample_clock+=delta
 if mode==0 and DisplayServer.get_name()!="headless":
  var budget:float=1000.0/target_fps
  if average_ms>budget*1.20:slow_seconds+=delta;fast_seconds=0
  elif average_ms<budget*1.06:fast_seconds+=delta;slow_seconds=maxf(0,slow_seconds-delta)
  else:slow_seconds=maxf(0,slow_seconds-delta);fast_seconds=0
  if slow_seconds>2.5 and level>0:
   level-=1;slow_seconds=0;fast_seconds=0;apply_level()
  elif fast_seconds>15.0 and level<1:
   level+=1;fast_seconds=0;slow_seconds=0;apply_level()
 if sample_clock>=.5:
  sample_clock=0
  var sorted:Array[float]=samples.duplicate();sorted.sort()
  var total_ms:float=0.
  for sample in samples:total_ms+=sample
  var actual_fps:int=roundi(1000.*samples.size()/maxf(.01,total_ms))
  var p95:float=sorted[mini(sorted.size()-1,int(sorted.size()*.95))]
  metrics.text="0.0.9.5 · %d FPS\nP95 %.1f ms · %d düşman · %s"%[actual_fps,p95,game.combat.director.alive_count,LEVEL_NAMES[level]]

func _input(event:InputEvent)->void:
 if not overlay.visible:return
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  close_panel();get_viewport().set_input_as_handled();return
 if event is InputEventScreenTouch:
  get_viewport().set_input_as_handled()
  if event.pressed and touch_id==-1:
   touch_id=event.index;touch_button=null
   for button in buttons:
    if button.get_global_rect().has_point(event.position):touch_button=button;break
  elif not event.pressed and event.index==touch_id:
   var selected:=touch_button;touch_button=null;touch_id=-1
   if not event.canceled and is_instance_valid(selected) and selected.get_global_rect().has_point(event.position):selected.pressed.emit()
