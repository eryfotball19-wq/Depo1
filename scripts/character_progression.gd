extends RefCounted
const Catalog=preload("res://scripts/stat_catalog.gd")
const IDS=["gezgin","buyucu","suikastci","avci","atesci","ruh_ustasi","golge","firtina_ustasi"]
const DEFAULT_CHARACTER := "buyucu"
const VIP_MAX_LEVEL := 12
var path:String
var profiles:Dictionary={}
var last_error:Error=OK
var selected_character := DEFAULT_CHARACTER
func _init(save_path:String="user://characters_0053.cfg")->void:
 path=save_path
 for id in IDS:profiles[id]={"level":1,"xp":0,"points":1,"ranks":{}}
 migrate_previous_save()
 load_progress()
func for_id(id:String)->Dictionary:return profiles.get(id,{"level":1,"xp":0,"points":0,"ranks":{}}).duplicate(true)
func ranks_for(id:String)->Dictionary:return for_id(id)["ranks"]
func threshold(level:int)->int:return 120+maxi(0,level-1)*80

func vip_status() -> Dictionary:
 var total := 0
 for profile: Dictionary in profiles.values():
  total += int(profile["xp"])
  for level in range(1, int(profile["level"])):
   total += threshold(level)
 var requirements: Array[int] = [0]
 var rank := 1
 for level in range(1, VIP_MAX_LEVEL):
  requirements.append(requirements.back() + threshold(level))
  if total >= requirements.back():
   rank = level + 1
 return {"rank": rank, "xp": total, "requirements": requirements}

func choose_character(id: String) -> bool:
 if not profiles.has(id):
  return false
 if selected_character == id:
  return true
 var previous := selected_character
 selected_character = id
 if save_progress() != OK:
  selected_character = previous
  return false
 return true

func add_experience(id:String,amount:int,persist:bool=true)->int:
 if not profiles.has(id) or amount<=0:return 0
 var entry:Dictionary=profiles[id];entry["xp"]+=amount
 var gained:int=0
 while entry["xp"]>=threshold(entry["level"]) and entry["level"]<100:
  entry["xp"]-=threshold(entry["level"]);entry["level"]+=1;entry["points"]+=1;gained+=1
 if persist:save_progress()
 return gained
func buy(id:String,key:String)->bool:
 if not profiles.has(id) or not Catalog.DEFINITIONS.has(key):return false
 var entry:Dictionary=profiles[id];var spec:Dictionary=Catalog.DEFINITIONS[key]
 var rank:int=int(entry["ranks"].get(key,0));var cost:int=int(spec["cost"])
 if rank>=int(spec["max"]) or int(entry["points"])<cost:return false
 entry["points"]-=cost;entry["ranks"][key]=rank+1
 if save_progress()!=OK:entry["points"]+=cost;entry["ranks"][key]=rank;return false
 return true
func load_progress()->void:
 var config:=ConfigFile.new();var error:Error=config.load(path)
 if error!=OK:error=config.load(path+".bak")
 if error!=OK:return
 var selected := str(config.get_value("meta", "selected_character", DEFAULT_CHARACTER))
 selected_character = selected if selected in IDS else DEFAULT_CHARACTER
 for id in IDS:
  var stored:Variant=config.get_value("characters",id,{})
  if not stored is Dictionary:continue
  var entry:Dictionary=profiles[id]
  for key in ["level","xp","points"]:
   var value:Variant=stored.get(key,entry[key])
   if value is int or value is float:entry[key]=clampi(int(value),1 if key=="level" else 0,100 if key=="level" else 1000000)
  var ranks:Variant=stored.get("ranks",{})
  if ranks is Dictionary:
   for key in Catalog.ORDER:
    var value:Variant=ranks.get(key,0)
    if value is int or value is float:entry["ranks"][key]=clampi(int(value),0,int(Catalog.DEFINITIONS[key]["max"]))
func save_progress()->Error:
 var config:=ConfigFile.new();config.set_value("meta","version",2)
 config.set_value("meta", "selected_character", selected_character)
 for id in IDS:config.set_value("characters",id,profiles[id])
 var error:Error=DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 if error!=OK and error!=ERR_ALREADY_EXISTS:last_error=error;return error
 last_error=config.save(path+".tmp")
 if last_error!=OK:return last_error
 if FileAccess.file_exists(path):
  if FileAccess.file_exists(path+".bak"):DirAccess.remove_absolute(path+".bak")
  last_error=DirAccess.rename_absolute(path,path+".bak")
  if last_error!=OK:return last_error
 last_error=DirAccess.rename_absolute(path+".tmp",path)
 if last_error!=OK and FileAccess.file_exists(path+".bak"):DirAccess.rename_absolute(path+".bak",path)
 return last_error

func migrate_previous_save()->void:
 if path!="user://characters_0053.cfg" or FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):return
 for previous_version in ["0.0.9.4","0.0.9.3","0.0.9.2","0.0.9.1","0.0.9.0","0.0.8.9","0.0.8.8","0.0.8.7","0.0.8.6","0.0.8.5","0.0.8.4","0.0.8.3","0.0.8.2","0.0.8.1","0.0.8","0.0.7.9","0.0.7.8","0.0.7.7", "0.0.7.6", "0.0.7.5", "0.0.7.4", "0.0.7.3", "0.0.7.2", "0.0.7.1", "0.0.7", "0.0.6.2", "0.0.6.1", "0.0.6", "0.0.5.4", "0.0.5.3"]:
  var previous:String=OS.get_user_data_dir().get_base_dir().path_join(previous_version+"/characters_0053.cfg")
  for candidate in [previous,previous+".bak"]:
   if not FileAccess.file_exists(candidate):continue
   var old:=ConfigFile.new()
   if old.load(candidate)!=OK or not old.has_section("characters"):continue
   DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
   if old.save(path)==OK:return
