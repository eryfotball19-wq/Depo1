extends SceneTree
const Set=preload("res://scripts/whole_paint_set_0094.gd")
const INDEX="res://assets/character_0094/whole_archer_views.json"
func digest(data:PackedByteArray)->String:
 var context:=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(data);return context.finish().hex_encode()
func _initialize()->void:call_deferred("run")
func run()->void:
 var raw=Set.new();raw.prepare(INDEX,false)
 var definition:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(INDEX))
 var output:String="res://assets/character_0094/prepared"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 var written:int=0
 for row:String in definition.views:
  var view:Dictionary=definition.views[row]
  for number in view.frames.size():
   var entry:Dictionary=view.frames[number];var image:Image=raw.get_frames(int(row))[number].get_image()
   var payload:PackedByteArray=image.get_data();var compressed:PackedByteArray=payload.compress(FileAccess.COMPRESSION_GZIP)
   var path:String=output+"/r"+row+"_"+str(number)+".rgba.gz";var temporary:String=path+".tmp"
   var file=FileAccess.open(temporary,FileAccess.WRITE);file.store_buffer(compressed);file.close()
   if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
   var error:Error=DirAccess.rename_absolute(temporary,path)
   if error!=OK:push_error("Could not write prepared paint "+path);quit(1);return
   written+=compressed.size()
   var source_path:String=str(entry.get("texture",view.texture))
   entry.cache={"path":path,"width":image.get_width(),"height":image.get_height(),"size":payload.size(),"source_sha256":FileAccess.get_sha256(source_path)}
 var file=FileAccess.open(INDEX,FileAccess.WRITE);file.store_string(JSON.stringify(definition,"  "));file.close()
 var cached=Set.new();cached.prepare(INDEX)
 var checks:Array=[];var passed:bool=true
 for row:String in definition.views:
  for number in definition.views[row].frames.size():
   var first:Image=raw.get_frames(int(row))[number].get_image();var second:Image=cached.get_frames(int(row))[number].get_image()
   var same:bool=first.get_size()==second.get_size() and digest(first.get_data())==digest(second.get_data())
   checks.append({"view":int(row),"frame":number,"pixel_and_mip_payload_identical":same});passed=passed and same
 var report={"version":"0.0.9.4","passed":passed,"checks":checks,"raw_preparation_ms":raw.preparation_ms,"cached_preparation_ms":cached.preparation_ms,"cache_hits":cached.cache_hits,"cache_fallbacks":cached.cache_fallbacks,"texture_bytes":cached.bytes,"compressed_cache_bytes":written,"environment":"Linux official Godot4.7.2 headless, same process, warm OS source/cache files, no recording or other Godot processes. Asset preparation only, not Android FPS.","android_tested":false}
 file=FileAccess.open("res://docs/prepared_cache_0094.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("PAINT_CACHE0094 ",JSON.stringify(report))
 quit(0 if passed and cached.cache_fallbacks==0 else 1)
