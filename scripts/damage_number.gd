extends RefCounted

const Styles=preload("res://scripts/damage_styles.gd")
const AtlasFont=preload("res://scripts/digit_atlas_font.gd")

static func opacity(color:Color,alpha:float)->Color:
 return Color(color.r,color.g,color.b,alpha)

static func draw(canvas:Node2D,at:Vector2,damage:int,kind:String,critical:bool,progress:float,alpha:float=1.0,magnify:float=1.0,caption_font:Font=null)->void:
 var appearance:Dictionary=Styles.for_kind(kind)
 var pop:float=sin(clampf(progress/0.22,0.0,1.0)*PI)*0.15
 var size:int=roundi((42.0 if critical else 30.0)*(1.0+pop)*magnify)
 var ink:Color=appearance["critical"] if critical else appearance["normal"]
 var text:String=str(damage)
 var entry:Dictionary=AtlasFont.for_kind(kind)
 var width:float=AtlasFont.text_width(text,size,entry)
 # Ten authored digits form every real damage value; the material colors are preserved.
 AtlasFont.draw_number(canvas,at+Vector2(1.4,2.6),text,size,kind,Color(0.025,0.03,0.025,alpha*0.70))
 AtlasFont.draw_number(canvas,at,text,size,kind,Color(1.05 if critical else 1.0,1.05 if critical else 1.0,1.05 if critical else 1.0,alpha))
 if critical:
  canvas.draw_set_transform(at)
  if caption_font == null: caption_font = ThemeDB.fallback_font
  var small_size:int=roundi(12.0*magnify)
  var label_width:float=caption_font.get_string_size("KRİTİK",HORIZONTAL_ALIGNMENT_LEFT,-1,small_size).x
  var caption:=Vector2(-label_width*0.5,-size-7)
  canvas.draw_string_outline(caption_font,caption,"KRİTİK",HORIZONTAL_ALIGNMENT_LEFT,-1,small_size,3,opacity(appearance["outline"],alpha))
  canvas.draw_string(caption_font,caption,"KRİTİK",HORIZONTAL_ALIGNMENT_LEFT,-1,small_size,opacity(ink,alpha))
  var side:float=width*0.5+8
  var accent:Color=opacity(ink,alpha*0.8)
  match kind:
   "ice","soul":
    for sign_value in [-1.0,1.0]:
     var p:=Vector2(side*sign_value,-size*0.42)
     canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(2,0),p+Vector2(0,5),p-Vector2(2,0)]),accent)
   "fire":
    canvas.draw_polyline(PackedVector2Array([Vector2(-side,1),Vector2(-side-3,-7),Vector2(-side+1,-4),Vector2(-side,-12)]),accent,1.7,true)
   "lightning":
    canvas.draw_polyline(PackedVector2Array([Vector2(-width*.3,7),Vector2(0,5),Vector2(-2,10),Vector2(width*.32,6)]),accent,1.7,true)
   "dagger","star":
    canvas.draw_line(Vector2(side-2,-size*.25),Vector2(side+3,-size*.55),accent,1.5,true)
    canvas.draw_line(Vector2(-side,-size*.3),Vector2(-side+3,-size*.6),accent,1.5,true)
   "arrow","bolt":
    canvas.draw_polyline(PackedVector2Array([Vector2(side,-size*.35-4),Vector2(side+4,-size*.35),Vector2(side,-size*.35+4)]),accent,1.5,true)
 if critical:canvas.draw_set_transform(Vector2.ZERO)
