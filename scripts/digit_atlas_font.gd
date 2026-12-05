extends RefCounted

const Art = preload("res://scripts/project_art.gd")
static var catalog:Dictionary={}
static var cache:Dictionary={}

static func warm_up(kind:String="arrow")->void:
 if catalog.is_empty():
  catalog=JSON.parse_string(FileAccess.get_file_as_string("res://assets/damage_atlases/catalog.json"))
 for_kind(kind)

static func for_kind(kind:String)->Dictionary:
 if cache.has(kind):return cache[kind]
 if catalog.is_empty():
  catalog=JSON.parse_string(FileAccess.get_file_as_string("res://assets/damage_atlases/catalog.json"))
 var id:String=str(catalog["kind_to_hero"].get(kind,"gezgin"))
 var entry:Dictionary=catalog["styles"][id].duplicate(true)
 entry["image"]=Art.texture(str(entry["texture"]))
 entry["native_scale"]=(entry["image"] as Texture2D).get_size()/Vector2(entry["source_size"][0],entry["source_size"][1])
 cache[kind]=entry
 return entry

static func text_width(text:String,height:float,entry:Dictionary)->float:
 var cursor:float=0.0
 var right:float=0.0
 for character in text:
  if not entry["glyphs"].has(character):continue
  var glyph:Dictionary=entry["glyphs"][character]
  var factor:float=height/float(glyph["cap_height"])
  right=maxf(right,cursor+float(glyph["core_width"])*factor)
  cursor+=float(glyph["advance"])*factor
 return right

static func draw_number(canvas:Node2D,baseline:Vector2,text:String,height:float,kind:String,color:Color)->void:
 var entry:Dictionary=for_kind(kind)
 var texture:Texture2D=entry["image"]
 var native_scale:Vector2=entry["native_scale"]
 var cursor:float=-text_width(text,height,entry)*0.5
 for character in text:
  if not entry["glyphs"].has(character):continue
  var glyph:Dictionary=entry["glyphs"][character]
  var factor:float=height/float(glyph["cap_height"])
  var r:Array=glyph["rect"]
  var source:=Rect2(Vector2(r[0],r[1])*native_scale,Vector2(r[2],r[3])*native_scale)
  var bearing:=Vector2(glyph["bearing"][0],glyph["bearing"][1])
  var destination:=Rect2(baseline+Vector2(cursor,0)-bearing*factor,Vector2(r[2],r[3])*factor)
  canvas.draw_texture_rect_region(texture,destination,source,color,false)
  cursor+=float(glyph["advance"])*factor
