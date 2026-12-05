extends Control
## A run stays in the world until the player explicitly chooses the main menu.
var host:CanvasLayer
var game:Node
var mode:String=""
var reason:String=""
var panel:Panel
var heading:Label
var detail:Label
var primary:Button
var secondary:Button
var touch_id:int=-1
var touch_target:Button
var touch_origin:=Vector2.ZERO

func setup(ui:CanvasLayer,controller:Node)->void:
 host=ui;game=controller;name="RunOverlay";z_index=24
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new();shade.color=Color(.012,.025,.025,.82);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=Panel.new();panel.size=Vector2(620,570);add_child(panel)
 panel.add_theme_stylebox_override("panel",host.style(Color("13271e"),Color("b2a16a"),20,2))
 heading=host.make_label("",30,Color("ffe1a0"),true);heading.position=Vector2(30,34);heading.size=Vector2(560,60);heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;panel.add_child(heading)
 detail=host.make_label("",20,Color("d6e6cd"));detail.position=Vector2(38,112);detail.size=Vector2(544,198);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;panel.add_child(detail)
 primary=Button.new();primary.position=Vector2(50,334);primary.size=Vector2(520,76);host.apply_button(primary);primary.add_theme_font_override("font",host.ui_bold);primary.add_theme_font_size_override("font_size",25);panel.add_child(primary);primary.pressed.connect(activate_primary)
 secondary=Button.new();secondary.text="ANA MENÜ";secondary.position=Vector2(50,438);secondary.size=Vector2(520,70);host.apply_button(secondary);secondary.add_theme_font_override("font",host.ui_bold);secondary.add_theme_font_size_override("font_size",22);panel.add_child(secondary);secondary.pressed.connect(activate_menu)
 get_viewport().size_changed.connect(layout);layout();hide()

func open_pause(cause:String)->void:
 if mode=="defeat" or game.run_ended:return
 mode="pause";reason=cause;heading.text="OYUN DURAKLATILDI";primary.text="DEVAM ET"
 detail.text=("Uygulama odağını kaybetti.\n" if cause=="focus_lost" else ("Uygulama arka plana geçti.\n" if cause=="background" else ""))+"Koşun korunuyor. Hazır olduğunda kaldığın yerden devam et."
 touch_id=-1;touch_target=null;show();host.fade_in(self,.14);host.refresh_visibility();primary.grab_focus()

func open_defeat(seconds:float,kills:int)->void:
 mode="defeat";reason="health_zero";heading.text="KAHRAMANIN YENİLDİ";primary.text="YENİDEN OYNA"
 detail.text="Canın tükendi.\n\n%02d:%02d  ·  %d canavar yenildi\nUstalık gelişimin kaydedildi."%[int(seconds)/60,int(seconds)%60,kills]
 touch_id=-1;touch_target=null;show();host.fade_in(self,.35);host.refresh_visibility();primary.grab_focus()

func dismiss()->void:
 hide();mode="";reason="";touch_id=-1;touch_target=null
 primary.release_focus();secondary.release_focus()

func activate_primary()->void:
 if not visible:return
 var retry:bool=mode=="defeat"
 dismiss()
 if retry:game.reset_run()
 host.refresh_visibility();host.present_pending_perks()

func activate_menu()->void:
 if not visible:return
 dismiss();host.set_open(true)

func layout()->void:
 var extent:Vector2=get_viewport_rect().size
 panel.scale=Vector2.ONE*minf((extent.x-36.)/620.,(extent.y-60.)/570.)
 panel.position=(extent-panel.size*panel.scale)*.5

func _input(event:InputEvent)->void:
 if not visible:return
 if event is InputEventScreenTouch:
  if event.pressed and touch_id<0:
   touch_id=event.index;touch_origin=event.position;touch_target=null
   for button in [primary,secondary]:
    if button.get_global_rect().has_point(event.position):touch_target=button;break
  elif not event.pressed and event.index==touch_id:
   var button:Button=touch_target;touch_id=-1;touch_target=null
   if is_instance_valid(button) and button.get_global_rect().has_point(event.position) and event.position.distance_to(touch_origin)<24.:button.pressed.emit()
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:get_viewport().set_input_as_handled()
