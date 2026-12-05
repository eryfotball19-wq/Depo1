extends RefCounted
const Art=preload("res://scripts/project_art.gd")
var views:Dictionary={}
var textures:Dictionary={}
var builds:int=0
var bytes:int=0
var preparation_ms:float=0.
var cache_hits:int=0
var cache_fallbacks:int=0
func prepare(path:String,use_prepared_cache:bool=true)->void:
 if not views.is_empty():return
 var start:int=Time.get_ticks_usec()
 var definition:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 views=definition.views
 var sources:Dictionary={}
 var fingerprints:Dictionary={}
 var max_size:int=int(definition.get("cache_max_size",256))
 for key:String in views:
  var view:Dictionary=views[key];var frames:Array[Texture2D]=[]
  for entry:Dictionary in view.frames:
   var source_path:String=str(entry.get("texture",view.texture))
   var image:Image
   var cache:Dictionary=entry.get("cache",{})
   if use_prepared_cache and not cache.is_empty() and FileAccess.file_exists(str(cache.path)):
    var valid:bool=int(cache.width)<=max_size and int(cache.height)<=max_size
    if FileAccess.file_exists(source_path):
     if not fingerprints.has(source_path):fingerprints[source_path]=FileAccess.get_sha256(source_path)
     valid=valid and fingerprints[source_path]==str(cache.source_sha256)
    if valid:
     var payload:PackedByteArray=FileAccess.get_file_as_bytes(str(cache.path)).decompress(int(cache.size),FileAccess.COMPRESSION_GZIP)
     if payload.size()==int(cache.size):
      image=Image.create_from_data(int(cache.width),int(cache.height),true,Image.FORMAT_RGBA8,payload);cache_hits+=1
   if image==null:
    cache_fallbacks+=1
    if not sources.has(source_path):
     var source:Texture2D=Art.texture(source_path);var full:Image=source.get_image()
     if full.is_compressed():full.decompress()
     sources[source_path]=full
    var r:Array=entry.region;image=(sources[source_path] as Image).get_region(Rect2i(r[0],r[1],r[2],r[3]))
    image.convert(Image.FORMAT_RGBA8)
    var pixels:PackedByteArray=image.get_data()
    for at in range(3,pixels.size(),4):
     if pixels[at]<16:pixels[at]=0
    image=Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels)
    image.fix_alpha_edges()
    if maxi(image.get_width(),image.get_height())>max_size:
     var ratio:float=float(max_size)/maxi(image.get_width(),image.get_height())
     image.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
    image.generate_mipmaps()
   bytes+=image.get_data_size();builds+=1
   frames.append(ImageTexture.create_from_image(image))
  textures[key]=frames
 preparation_ms=(Time.get_ticks_usec()-start)/1000.
func get_view(row:int)->Dictionary:return views.get(str(row),{})
func get_frames(row:int)->Array[Texture2D]:return textures[str(row)]
func gait_frame(row:int,key:int,released:bool)->int:
 var view:Dictionary=get_view(row)
 var sequence:Array=view.release if released and view.release.size()==view.gait.size() else view.gait
 return int(sequence[posmod(key,sequence.size())])
func has_release(row:int)->bool:
 var view:Dictionary=get_view(row)
 return not view.release.is_empty() and view.release.size()==view.gait.size()
