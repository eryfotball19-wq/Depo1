extends SceneTree
func _initialize()->void:
 var previous:String=OS.get_user_data_dir().get_base_dir().path_join("0.0.7.4")
 DirAccess.make_dir_recursive_absolute(previous)
 var old:=ConfigFile.new()
 old.set_value("meta","selected_character","atesci")
 old.set_value("characters","atesci",{"level":7,"xp":95,"points":4,"ranks":{"attack":2}})
 assert(old.save(previous.path_join("characters_0053.cfg"))==OK)
 var progression=load("res://scripts/character_progression.gd").new()
 var profile:Dictionary=progression.for_id("atesci")
 var passed:bool=profile["level"]==7 and profile["xp"]==95 and profile["points"]==4 and profile["ranks"].get("attack")==2 and progression.selected_character=="atesci"
 var result={"passed":passed,"from":"0.0.7.4","to":"0.0.7.5","profile":profile}
 var file=FileAccess.open("res://docs/migration_0075.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 print("MIGRATION_0075 ",JSON.stringify(result));quit(0 if passed else 1)
