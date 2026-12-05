extends SceneTree
const Progression=preload("res://scripts/character_progression.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var old_path:String=OS.get_user_data_dir().get_base_dir().path_join("0.0.6/characters_0053.cfg")
 DirAccess.make_dir_recursive_absolute(old_path.get_base_dir())
 var old:=ConfigFile.new();old.set_value("characters","buyucu",{"level":3,"xp":14,"points":2,"ranks":{"attack":2}});old.save(old_path)
 DirAccess.remove_absolute("user://characters_0053.cfg")
 var store=Progression.new();var profile:Dictionary=store.for_id("buyucu")
 var passed:bool=profile["level"]==3 and profile["points"]==2 and profile["ranks"].get("attack",0)==2
 print("MIGRATION_006 ",passed," ",profile);quit(0 if passed else 1)
