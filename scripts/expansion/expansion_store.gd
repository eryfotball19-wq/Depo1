extends RefCounted
## A separate save; existing character/quality saves are never overwritten.
var path:String
var data:Dictionary={"schema":1,"starter":false,"unlocked":1,"selected":1,"cleared":{},"gold":0,"owned":{},"gems":{},"loadouts":{},"sockets":{}}
var last_error:Error=OK
func _init(save_path:String="user://tower_campaign_v1.cfg")->void:
 path=save_path
 migrate_previous()
 var config:=ConfigFile.new()
 if config.load(path)!=OK and config.load(path+".bak")!=OK:return
 var stored:Variant=config.get_value("expansion","data",{})
 if not stored is Dictionary or stored.get("schema",0)!=1:return
 for key in ["cleared","owned","gems","loadouts","sockets"]:
  if stored.get(key) is Dictionary:data[key]=stored[key].duplicate(true)
 for key in ["cleared","owned","gems"]:
  for entry in data[key].keys():
   var value:Variant=data[key][entry]
   if not (value is int or value is float):data[key].erase(entry)
   else:data[key][entry]=clampi(int(value),0,1000000)
 for entry in data.loadouts.keys():
  if not data.loadouts[entry] is Dictionary:data.loadouts.erase(entry)
 for entry in data.sockets.keys():
  if not data.sockets[entry] is String:data.sockets.erase(entry)
 data.unlocked=clampi(int(stored.get("unlocked",1)),1,200)
 data.selected=clampi(int(stored.get("selected",1)),1,int(data.unlocked))
 data.starter=bool(stored.get("starter",false))
 data.gold=clampi(int(stored.get("gold",0)),0,100000000)
 if canonicalize_rewards():last_error=save_data()
func commit(previous:Dictionary)->bool:
 last_error=save_data()
 if last_error!=OK:data=previous;return false
 return true
func save_data()->Error:
 var error:Error=DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 if error!=OK and error!=ERR_ALREADY_EXISTS:return error
 var config:=ConfigFile.new();config.set_value("expansion","data",data)
 error=config.save(path+".tmp")
 if error!=OK:return error
 if FileAccess.file_exists(path):
  if FileAccess.file_exists(path+".bak"):DirAccess.remove_absolute(path+".bak")
  error=DirAccess.rename_absolute(path,path+".bak")
  if error!=OK:return error
 error=DirAccess.rename_absolute(path+".tmp",path)
 if error!=OK and FileAccess.file_exists(path+".bak"):DirAccess.rename_absolute(path+".bak",path)
 return error

func migrate_previous()->void:
 if path!="user://tower_campaign_v1.cfg" or FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):return
 for version:String in ["0.0.9.4","0.0.9.3","0.0.9.2","0.0.9.1","0.0.9.0","0.0.8.9"]:
  var previous:String=OS.get_user_data_dir().get_base_dir().path_join(version+"/tower_campaign_v1.cfg")
  for candidate:String in [previous,previous+".bak"]:
   var old:=ConfigFile.new()
   if old.load(candidate)!=OK:continue
   var value:Variant=old.get_value("expansion","data",{})
   if not value is Dictionary or int(value.get("schema",0))!=1:continue
   DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
   last_error=old.save(path)
   if last_error==OK:return

func canonicalize_rewards()->bool:
 var valid:Dictionary={}
 var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/expansion/catalog.json"))
 for item:Dictionary in catalog.items:valid[str(item.id)]=true
 var changed:bool=false
 for id:Variant in data.owned.keys():
  var old_id:String=str(id)
  if not old_id.ends_with(".0"):continue
  var corrected:String=old_id.trim_suffix(".0")
  if not valid.has(corrected):continue
  data.owned[corrected]=mini(999,int(data.owned.get(corrected,0))+int(data.owned[id]));data.owned.erase(id);changed=true
  for character:Variant in data.loadouts:
   for slot:Variant in data.loadouts[character]:
    if str(data.loadouts[character][slot])==old_id:data.loadouts[character][slot]=corrected
  if data.sockets.has(old_id):
   if not data.sockets.has(corrected):data.sockets[corrected]=data.sockets[old_id]
   data.sockets.erase(old_id)
 return changed
