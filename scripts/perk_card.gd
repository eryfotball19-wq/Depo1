extends Button
## The card ornament and each perk's emblem are native drawing commands.
var perk_id:String="force"
var ink:=Color("eec779")
var rank:int=1
var rarity:String="SALDIRI"

func configure(host:CanvasLayer,id:String,perk:Dictionary,next_rank:int)->void:
 perk_id=id;ink=Color(perk["color"]);rank=next_rank
 size=Vector2(632,208);pivot_offset=size*.5
 host.apply_button(self)
 add_theme_stylebox_override("normal",host.style(Color("112b27"),ink.darkened(.40),16,2))
 add_theme_stylebox_override("hover",host.style(Color("1e3930"),ink.lightened(.15),16,2))
 add_theme_stylebox_override("pressed",host.style(Color("2d4536"),Color("fff0bb"),16,3))
 add_theme_stylebox_override("disabled",host.style(Color("112b27"),ink.darkened(.40),16,2))
 add_theme_stylebox_override("focus",host.style(Color(0,0,0,0),Color("ffe7a2"),16,2))
 var defense:bool=id in ["vitality","siphon","renewal","evasion"]
 rarity="DAYANIKLILIK" if defense else ("HAREKET & SİLAH" if id in ["stride","reach","flight","multishot","expanse","impact"] else "SALDIRI")
 add_text(host,rarity,13,ink.darkened(.08),Vector2(166,20),Vector2(410,22),true)
 add_text(host,perk["name"],29,Color("fff0cc"),Vector2(164,51),Vector2(425,45),true)
 add_text(host,perk["description"],20,Color("cfdfd0"),Vector2(166,107),Vector2(420,53),false)
 add_text(host,"KADEME %d / %d"%[rank,perk["max"]],13,ink,Vector2(166,174),Vector2(240,25),true)
 var choose:=add_text(host,"SEÇ  ›",15,Color("f5df9f"),Vector2(476,172),Vector2(106,27),true)
 choose.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 mouse_entered.connect(queue_redraw);mouse_exited.connect(queue_redraw)

func add_text(host:CanvasLayer,value:String,font_size:int,color:Color,at:Vector2,extent:Vector2,bold:bool)->Label:
 var item:Label=host.make_label(value,font_size,color,bold);item.position=at;item.size=extent;item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;item.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(item);return item

func line(a:Vector2,b:Vector2,width:float=3.0)->void:draw_line(a,b,ink.lightened(.2),width,true)
func arrow(a:Vector2,b:Vector2)->void:
 line(a,b);var d:Vector2=(a-b).normalized();line(b,b+d.rotated(.65)*12);line(b,b+d.rotated(-.65)*12)

func _draw()->void:
 # Fine corner inlays and an inset seal match the existing forest / gold UI.
 var border:=Color("b9a267")
 for x in [14.0,618.0]:
  var sign_x:float=1.0 if x<100 else -1.0
  for y in [14.0,194.0]:
   var sign_y:float=1.0 if y<100 else -1.0
   draw_polyline(PackedVector2Array([Vector2(x,y+18*sign_y),Vector2(x,y),Vector2(x+20*sign_x,y)]),border,1.3,true)
 draw_line(Vector2(164,99),Vector2(585,99),Color(ink.r,ink.g,ink.b,.17),1,true)
 draw_circle(Vector2(86,100),58,Color(ink.r,ink.g,ink.b,.055),true,-1,true)
 draw_arc(Vector2(86,100),53,0,TAU,64,Color(ink.r,ink.g,ink.b,.24),1,true)
 var seal:=PackedVector2Array([Vector2(86,43),Vector2(133,70),Vector2(133,127),Vector2(86,155),Vector2(39,127),Vector2(39,70),Vector2(86,43)])
 draw_colored_polygon(seal,Color("0b201e"));draw_polyline(seal,Color(ink.r,ink.g,ink.b,.65),1.7,true)
 draw_set_transform(Vector2(86,100))
 match perk_id:
  "force":
   arrow(Vector2(-24,22),Vector2(24,-22));line(Vector2(-17,-2),Vector2(1,16),4);line(Vector2(-28,20),Vector2(-19,29),5)
  "haste":
   for x in [-19.0,4.0]:draw_polyline(PackedVector2Array([Vector2(x-5,-20),Vector2(x+13,0),Vector2(x-5,20)]),ink,4,true)
  "vitality","siphon","renewal":
   var heart:=PackedVector2Array([Vector2(0,24),Vector2(-25,-2),Vector2(-25,-15),Vector2(-14,-23),Vector2(-5,-22),Vector2(0,-16),Vector2(5,-22),Vector2(14,-23),Vector2(25,-15),Vector2(25,-2)])
   draw_colored_polygon(heart,ink.darkened(.3));draw_polyline(heart,ink,2,true)
   if perk_id=="vitality":line(Vector2(-10,-2),Vector2(10,-2),4);line(Vector2(0,-12),Vector2(0,8),4)
   elif perk_id=="siphon":draw_arc(Vector2.ZERO,34,.1,PI*1.9,36,ink,2,true);arrow(Vector2(28,18),Vector2(33,0))
   else:line(Vector2(-9,0),Vector2(9,0),3);line(Vector2(0,-9),Vector2(0,9),3)
  "focus","execution":
   draw_arc(Vector2.ZERO,23,0,TAU,48,ink,2,true);draw_circle(Vector2.ZERO,8,ink,true,-1,true)
   for d in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:line(d*16,d*32,2)
   if perk_id=="execution":line(Vector2(-22,22),Vector2(22,-22),4)
  "breaker":
   var shield:=PackedVector2Array([Vector2(-24,-24),Vector2(24,-24),Vector2(21,10),Vector2(0,29),Vector2(-21,10),Vector2(-24,-24)])
   draw_polyline(shield,ink,3,true);draw_polyline(PackedVector2Array([Vector2(6,-23),Vector2(-6,-5),Vector2(6,2),Vector2(-6,25)]),ink.lightened(.4),3,true)
  "piercing":
   line(Vector2(-12,-29),Vector2(-12,28),2);line(Vector2(12,-29),Vector2(12,28),2);arrow(Vector2(-31,10),Vector2(31,-10))
  "evasion","stride":
   draw_polyline(PackedVector2Array([Vector2(-6,-24),Vector2(-12,6),Vector2(22,19),Vector2(27,26),Vector2(-19,26),Vector2(-24,14),Vector2(-18,-24)]),ink,3,true)
   line(Vector2(-31,0),Vector2(-17,0),2);line(Vector2(-33,10),Vector2(-21,10),2)
  "reach","flight":
   arrow(Vector2(-28,0),Vector2(29,0));line(Vector2(-23,-13),Vector2(-5,-13),2);line(Vector2(-25,13),Vector2(-7,13),2)
   if perk_id=="reach":line(Vector2(29,-21),Vector2(29,21),2)
  "multishot":
   for y in [-19.0,0.0,19.0]:arrow(Vector2(-28,y*.55),Vector2(27,y))
  "expanse":
   draw_circle(Vector2.ZERO,7,ink,true,-1,true)
   for angle in 6:var d:=Vector2.RIGHT.rotated(float(angle)*TAU/6);arrow(d*13,d*33)
  "impact":
   draw_colored_polygon(PackedVector2Array([Vector2(-14,-30),Vector2(15,-30),Vector2(9,1),Vector2(26,1),Vector2(-4,32),Vector2(-1,9),Vector2(-20,9)]),ink)
 draw_set_transform(Vector2.ZERO)
