extends Control
const Card=preload("res://scripts/perk_card.gd")
const RunBuild=preload("res://scripts/run_build.gd")
const Art = preload("res://scripts/project_art.gd")
var host:CanvasLayer
var game:Node
var content:Control
var cards:Array[Button]=[]
var busy:bool=false
var entrance:Tween
var clock:float=0.0
var touch_id:int=-1
var touch_origin:=Vector2.ZERO

func setup(ui:CanvasLayer,controller:Node)->void:
 host=ui;game=controller;z_index=18;mouse_filter=Control.MOUSE_FILTER_STOP;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 get_viewport().size_changed.connect(layout);hide()

func open()->void:
 if game.run_build.pending<=0:return
 show();rebuild();host.refresh_visibility()

func dismiss()->void:
 if is_instance_valid(entrance):entrance.kill()
 hide();busy=false;touch_id=-1

func text(value:String,size_px:int,color:Color,at:Vector2,extent:Vector2,bold:bool=true)->Label:
 var label:Label=host.make_label(value,size_px,color,bold);label.position=at;label.size=extent;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(label);return label

func rebuild()->void:
 if is_instance_valid(entrance):entrance.kill()
 for child in get_children():remove_child(child);child.queue_free()
 cards.clear();busy=true;touch_id=-1;clock=0
 var backdrop:=TextureRect.new();backdrop.texture=Art.texture("res://assets/art/forest_refined.png");backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(backdrop);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new();shade.color=Color(.012,.035,.030,.91);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 content=Control.new();content.size=Vector2(720,1280);content.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(content);content.draw.connect(draw_ornament)
 text("YENİ BİR GÜÇ",15,Color("a5c2ad"),Vector2(80,41),Vector2(560,30))
 var title:=text("SEVİYE ATLADIN",40,Color("ffe1a0"),Vector2(36,80),Vector2(648,61))
 title.add_theme_color_override("font_shadow_color",Color(.02,.03,.02,.9));title.add_theme_constant_override("shadow_offset_y",3)
 var portrait:=TextureRect.new();portrait.texture=host.make_portrait(host.catalog[host.current],false);host.setup_image(portrait);portrait.position=Vector2(311,165);portrait.size=Vector2(98,120);content.add_child(portrait)
 text("SEVİYE  %d"%game.run_build.level,23,Color("ffe4aa"),Vector2(215,289),Vector2(290,44))
 text("Üç yetenekten birini seç, savaşa daha güçlü dön.",19,Color("cadbc6"),Vector2(40,348),Vector2(640,35),false)
 entrance=create_tween();entrance.set_parallel(true)
 for i in game.run_build.offer.size():
  var id:String=game.run_build.offer[i];var card:=Card.new();card.configure(host,id,RunBuild.PERKS[id],int(game.run_build.owned.get(id,0))+1)
  var at:=Vector2(44,411+i*228);card.position=at+Vector2(0,22);card.modulate.a=0;content.add_child(card);cards.append(card)
  card.pressed.connect(func():choose(id,card))
  entrance.tween_property(card,"position",at,.28).set_delay(i*.055).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
  entrance.tween_property(card,"modulate:a",1.,.23).set_delay(i*.055)
 entrance.chain().tween_callback(func():busy=false)
 text("BİR SEÇİM YAP  ·  SAVAŞ DURAKLATILDI",15,Color("cbbf94"),Vector2(40,1134),Vector2(640,36))
 var queued:int=game.run_build.pending-1
 text("%d ek seçim sırada"%queued if queued>0 else "Topladığın EXP yeni yetenekler kazandırır.",16,Color("90ae9d"),Vector2(40,1182),Vector2(640,34),false)
 layout()

func choose(id:String,card:Button)->void:
 if busy or not visible or not id in game.run_build.offer:return
 busy=true;touch_id=-1
 for other in cards:other.disabled=true
 card.add_theme_stylebox_override("disabled",host.style(Color("344b39"),Color("ffe5a2"),16,3))
 var selected:=create_tween()
 selected.tween_property(card,"scale",Vector2.ONE*1.025,.10).set_trans(Tween.TRANS_QUAD)
 selected.tween_property(card,"scale",Vector2.ONE,.10)
 selected.tween_callback(func():
  if not game.pick_perk(id):busy=false;return
  if game.run_build.pending>0:rebuild()
  else:dismiss();host.refresh_visibility();game.finish_queued_victory())

func _process(delta:float)->void:
 if not visible or not is_instance_valid(content):return
 clock+=delta;content.queue_redraw()

func draw_ornament()->void:
 var center:=Vector2(360,226)
 for i in 16:
  var angle:float=float(i)*TAU/16+clock*.025;var d:=Vector2.RIGHT.rotated(angle)
  content.draw_line(center+d*79,center+d*(105+sin(float(i)*2.7)*18),Color(.94,.75,.35,.13),1.3,true)
 content.draw_circle(center,73,Color(.82,.67,.29,.055),true,-1,true)
 content.draw_arc(center,72,0,TAU,72,Color("bd9e59"),1.4,true)
 content.draw_arc(center,77,.2,PI-.2,40,Color(.88,.74,.43,.25),1,true)
 var badge:=PackedVector2Array([Vector2(220,288),Vector2(500,288),Vector2(514,310),Vector2(500,333),Vector2(220,333),Vector2(206,310),Vector2(220,288)])
 content.draw_colored_polygon(badge,Color("152b23"));content.draw_polyline(badge,Color("ba9b57"),1.5,true)
 for x in [46.0,674.0]:
  content.draw_line(Vector2(x,54),Vector2(x,1198),Color(.76,.64,.35,.10),1,true)
 for i in 14:
  var at:=Vector2(60+fposmod(float(i)*137.,600.),fposmod(float(i)*197.-clock*9.,1230.))
  content.draw_circle(at,1.1,Color(.9,.78,.46,.10+.12*sin(clock+float(i))),true,-1,true)

func layout()->void:
 if not is_instance_valid(content):return
 var extent:Vector2=get_viewport_rect().size;var factor:float=minf(extent.x/720.,extent.y/1280.)
 content.scale=Vector2.ONE*factor;content.position=(extent-Vector2(720,1280)*factor)*.5

func _input(event:InputEvent)->void:
 if not visible:return
 if event is InputEventScreenTouch:
  if event.pressed and touch_id<0:touch_id=event.index;touch_origin=event.position
  elif not event.pressed and event.index==touch_id:
   touch_id=-1
   if event.position.distance_to(touch_origin)<18:
    for card in cards:
     if card.get_global_rect().has_point(event.position):card.pressed.emit();break
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:get_viewport().set_input_as_handled()
