extends SceneTree
## Run in an isolated XDG_DATA_HOME containing the copied0.0.8.9 seed directory.
const Content=preload("res://scripts/expansion/content_catalog.gd")
var checks:Array=[]
var game:Node
var content=Content.new()
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:push_error(label)
func canonical(id:String)->String:
 if id.ends_with(".0") and content.items.has(id.trim_suffix(".0")):return id.trim_suffix(".0")
 return id
func normalized(data:Dictionary)->Dictionary:
 var result:Dictionary=data.duplicate(true);var owned:Dictionary={}
 for key:Variant in result.owned:
  var id:String=canonical(str(key));owned[id]=mini(999,int(owned.get(id,0))+int(result.owned[key]))
 result.owned=owned
 for loadout:Dictionary in result.loadouts.values():
  for slot:Variant in loadout:loadout[slot]=canonical(str(loadout[slot]))
 var sockets:Dictionary={}
 for key:Variant in result.sockets:
  var id:String=canonical(str(key))
  if id==str(key) or not sockets.has(id):sockets[id]=result.sockets[key]
 result.sockets=sockets;return result
func run()->void:
 var old_dir:String=OS.get_user_data_dir().get_base_dir().path_join("0.0.8.9")
 var names:Array[String]=["characters_0053.cfg","settings_0074.cfg","tower_campaign_v1.cfg"]
 var old:Dictionary={};var digests:Dictionary={};var seed_ok:bool=true
 for name:String in names:
  var path:String=old_dir.path_join(name);var config:=ConfigFile.new();var error:Error=config.load(path)
  check("old seed readable "+name,error==OK);seed_ok=seed_ok and error==OK
  if error==OK:old[name]=config;digests[name]=FileAccess.get_sha256(path)
  check("destination starts unseeded "+name,not FileAccess.file_exists("user://"+name))
 if not seed_ok:finish.call_deferred(old_dir,{});return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 check("version has isolated0.0.9.0destination",OS.get_user_data_dir().ends_with("0.0.9.0"))
 var chars:ConfigFile=old[names[0]]
 check("selected character preserved",game.progression.selected_character==str(chars.get_value("meta","selected_character")))
 for id:String in chars.get_section_keys("characters"):
  var expected:Dictionary=chars.get_value("characters",id);var actual:Dictionary=game.progression.for_id(id)
  for key in ["level","xp","points"]:check("character field preserved "+id+" "+key,actual[key]==expected[key])
  for rank:String in expected.get("ranks",{}):check("character rank preserved "+id+" "+rank,int(actual.ranks.get(rank,0))==int(expected.ranks[rank]))
 var quality:ConfigFile=old[names[1]]
 check("quality mode preserved",game.quality.mode==int(quality.get_value("video","mode")))
 check("FPS preference preserved",game.quality.target_fps==int(quality.get_value("video","fps")))
 check("metrics preference preserved",game.quality.show_metrics==bool(quality.get_value("video","metrics")))
 check("shake preference preserved",game.quality.screen_shake==bool(quality.get_value("video","shake")))
 check("sound preference preserved",game.quality.muted==bool(quality.get_value("audio","muted")))
 var original:Dictionary=old[names[2]].get_value("expansion","data");var expected:Dictionary=normalized(original)
 for key in ["unlocked","selected","cleared","gold","owned","gems","loadouts","sockets","starter"]:
  check("campaign field preserved "+key,game.expansion.data[key]==expected[key])
 var canonical_cases:int=0
 for key:Variant in original.owned:
  var id:String=canonical(str(key))
  if id==str(key):continue
  canonical_cases+=1
  check("legacy floating-tier loot merged without loss "+str(key),not game.expansion.data.owned.has(key) and int(game.expansion.data.owned.get(id,0))==int(expected.owned[id]))
 check("seed exercises legacy loot canonicalization",canonical_cases>0)
 for name:String in names:
  check("new migrated save exists "+name,FileAccess.file_exists("user://"+name))
  check("old save untouched "+name,FileAccess.get_sha256(old_dir.path_join(name))==digests[name])
 var persisted:=ConfigFile.new();persisted.load("user://tower_campaign_v1.cfg")
 var persisted_data:Dictionary=persisted.get_value("expansion","data")
 check("canonical rewards persisted on disk",persisted_data.owned==expected.owned and persisted_data.loadouts==expected.loadouts and persisted_data.sockets==expected.sockets)
 # A real first-clear reward must reference an equipable catalog ID, not _0.0.
 game.expansion.data.unlocked=200
 check("real chapter starts after migration",game.start_chapter(3))
 var director=game.combat.director;director.spawn_boss();var boss=director.boss;boss.state="chase";boss.health=1.;boss.receive_damage(100000.,Vector2.RIGHT)
 await process_frame;await process_frame;game.run_build.pending=0;game.finish_queued_victory()
 check("new first-clear loot ID is valid",not game.chapter_reward.is_empty() and content.items.has(str(game.chapter_reward.get("equipment",""))))
 finish.call_deferred(old_dir,{"expected_gold_from_seed":expected.gold,"expected_unlocked_from_seed":expected.unlocked,"canonical_cases":canonical_cases})
func finish(old_dir:String,details:Dictionary)->void:
 var passed:bool=true
 for item in checks:passed=passed and bool(item.passed)
 var report={"version":ProjectSettings.get_setting("application/config/version"),"passed":passed,"seeded_version":"0.0.8.9","seed_directory":old_dir,"user_directory":OS.get_user_data_dir(),"checks":checks,"details":details,"android_device_tested":false,"engine":Engine.get_version_info().string}
 var file=FileAccess.open("res://docs/save_continuity_0090.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("SAVE_CONTINUITY_0090 ",checks.size()," ",passed)
 if game!=null:
  game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame
 quit(0 if passed else 1)
