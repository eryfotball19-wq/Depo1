extends SceneTree
var checks:Array=[]
var game:Node
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:push_error(label)
func run()->void:
 var previous:String=OS.get_user_data_dir().get_base_dir().path_join("0.0.9.1")
 var configs:Dictionary={};var hashes:Dictionary={}
 for name:String in ["characters_0053.cfg","settings_0074.cfg","tower_campaign_v1.cfg"]:
  var config:=ConfigFile.new();check("source exists "+name,config.load(previous.path_join(name))==OK)
  configs[name]=config;hashes[name]=FileAccess.get_sha256(previous.path_join(name))
  check("destination fresh "+name,not FileAccess.file_exists("user://"+name))
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 check("main scene ready",game.ready_for_play)
 for name:String in configs:
  var actual:=ConfigFile.new();check("migrated file readable "+name,actual.load("user://"+name)==OK)
  var expected:ConfigFile=configs[name]
  for section:String in expected.get_sections():
   for key:String in expected.get_section_keys(section):
    check("preserved "+name+"/"+section+"/"+key,actual.get_value(section,key)==expected.get_value(section,key))
  check("old file unchanged "+name,FileAccess.get_sha256(previous.path_join(name))==hashes[name])
 var passed:bool=true
 for item:Dictionary in checks:passed=passed and item.passed
 var file=FileAccess.open(OS.get_environment("SAVE_REPORT"),FileAccess.WRITE);file.store_string(JSON.stringify({"passed":passed,"checks":checks,"source":"0.0.9.1","target":"0.0.9.2","android_device_tested":false},"  "));file.close()
 print("SAVE0092 ",checks.size()," ",passed)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if passed else 1)
