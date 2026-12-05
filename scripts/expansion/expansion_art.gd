extends RefCounted
const Art=preload("res://scripts/project_art.gd")
static var textures:Dictionary={}
static var resident:Dictionary={}
static var resident_sizes:Dictionary={}
static var resident_order:Array[String]=[]
static var resident_bytes:int=0
const RESIDENT_BUDGET:int=32*1024*1024
static var shared_cutout:ShaderMaterial
static var texture_builds:int=0
static var texture_bytes:int=0
static func texture(spec:Dictionary,limit:int=0)->Texture2D:
 if spec.is_empty():return null
 var key:String=str(spec.texture)+str(spec.region)+str(spec.get("mask",""))+"/"+str(limit)
 if resident.has(key):
  resident_order.erase(key);resident_order.append(key);return resident[key]
 if textures.has(key):
  var prior:Texture2D=textures[key].get_ref()
  if prior!=null:return prior
 var r:Array=spec.region
 var direct_path:String=str(spec.get("thumbnail","")) if limit>=384 and spec.has("thumbnail") else (str(spec.texture) if limit==0 and not spec.has("mask") and float(r[0])==0. and float(r[1])==0. else "")
 if not direct_path.is_empty():
  var source:Texture2D=Art.texture(direct_path)
  if source!=null and (direct_path!=str(spec.texture) or (source.get_width()==int(r[2]) and source.get_height()==int(r[3]))):
   var direct:=AtlasTexture.new();direct.atlas=source;direct.region=Rect2(0,0,source.get_width(),source.get_height());direct.filter_clip=true
   return remember(key,direct,int(source.get_width()*source.get_height()*4*4/3.))
 var crop:Image
 if spec.has("rgba"):
  var bytes:PackedByteArray=FileAccess.get_file_as_bytes(spec.rgba).decompress(int(r[2])*int(r[3])*4,FileAccess.COMPRESSION_GZIP)
  if bytes.size()!=int(r[2])*int(r[3])*4:return null
  crop=Image.create_from_data(r[2],r[3],false,Image.FORMAT_RGBA8,bytes)
 else:
  var source:Image=Image.load_from_file(spec.texture) if FileAccess.file_exists(spec.texture) else Art.texture(spec.texture).get_image()
  if source.is_compressed():source.decompress()
  crop=source.get_region(Rect2i(r[0],r[1],r[2],r[3]));crop.convert(Image.FORMAT_RGBA8)
  if spec.has("mask"):
   var mask:PackedByteArray=FileAccess.get_file_as_bytes(spec.mask).decompress(int(r[2])*int(r[3]),FileAccess.COMPRESSION_GZIP)
   var pixels:PackedByteArray=crop.get_data()
   if mask.size()!=int(r[2])*int(r[3]):return null
   for i in mask.size():pixels[i*4+3]=mask[i]
   crop=Image.create_from_data(r[2],r[3],false,Image.FORMAT_RGBA8,pixels)
 crop.fix_alpha_edges()
 if limit>0 and maxi(crop.get_width(),crop.get_height())>limit:
  var scale:float=float(limit)/maxi(crop.get_width(),crop.get_height())
  crop.resize(maxi(1,roundi(crop.get_width()*scale)),maxi(1,roundi(crop.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
 crop.generate_mipmaps()
 var result:=AtlasTexture.new();result.atlas=ImageTexture.create_from_image(crop)
 result.region=Rect2(0,0,crop.get_width(),crop.get_height());result.filter_clip=true
 return remember(key,result,crop.get_data_size())
static func remember(key:String,result:Texture2D,size:int)->Texture2D:
 texture_builds+=1;texture_bytes+=size
 textures[key]=weakref(result)
 resident[key]=result;resident_sizes[key]=size;resident_order.append(key);resident_bytes+=size
 while resident_bytes>RESIDENT_BUDGET and resident_order.size()>1:
  var victim:String=resident_order.pop_front();resident_bytes-=int(resident_sizes[victim]);resident_sizes.erase(victim);resident.erase(victim)
 return result
static func material(spec:Dictionary)->ShaderMaterial:
 if spec.is_empty() or not spec.has("mask"):return null
 if shared_cutout==null:
  shared_cutout=ShaderMaterial.new();shared_cutout.shader=preload("res://assets/quality_0090/rgba_sprite.gdshader")
 return shared_cutout
