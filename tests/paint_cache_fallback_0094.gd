extends SceneTree
const Set=preload("res://scripts/whole_paint_set_0094.gd")
var checks:Array=[]
func digest(data:PackedByteArray)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(data);return ctx.finish().hex_encode()
func load_sample(definition:Dictionary)->RefCounted:
 var path:String="user://paint_cache_probe.json";var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(definition));file.close()
 var result=Set.new();result.prepare(path);return result
func _initialize()->void:
 var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/character_0094/whole_archer_views.json"))
 var sample:Dictionary=original.duplicate(true);sample.views={"0":original.views["0"].duplicate(true)};sample.views["0"].frames=[original.views["0"].frames[0].duplicate(true)]
 var cached=load_sample(sample)
 var reference:String=digest(cached.get_frames(0)[0].get_image().get_data())
 checks.append({"name":"ready cache loads directly","passed":cached.cache_hits==1 and cached.cache_fallbacks==0})
 sample.views["0"].frames[0].cache.source_sha256="outdated source"
 var stale=load_sample(sample)
 checks.append({"name":"source edit invalidates derived cache without changing pixels","passed":stale.cache_hits==0 and stale.cache_fallbacks==1 and digest(stale.get_frames(0)[0].get_image().get_data())==reference})
 sample.views["0"].frames[0].cache.path="res://assets/character_0094/missing_probe.rgba.gz"
 var missing=load_sample(sample)
 checks.append({"name":"missing cache falls back to original drawing","passed":missing.cache_hits==0 and missing.cache_fallbacks==1 and digest(missing.get_frames(0)[0].get_image().get_data())==reference})
 var passed:bool=true
 for item:Dictionary in checks:passed=passed and item.passed
 var file=FileAccess.open("res://docs/paint_cache_fallback_0094.json",FileAccess.WRITE);file.store_string(JSON.stringify({"passed":passed,"checks":checks},"  "));file.close();print("PAINT_CACHE_FALLBACK ",checks.size()," ",passed);quit(0 if passed else 1)
