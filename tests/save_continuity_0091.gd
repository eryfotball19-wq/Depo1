extends SceneTree
## Requires an isolated0.0.9.0 seed and metadata produced with the0.0.9.0 API.
## Seeds stay outside the project. Neither this fixture nor unlocked test saves
## are used by the game's normal entry scene.
const Content=preload("res://scripts/expansion/content_catalog.gd")
const SAVE_NAMES:Array[String]=["characters_0053.cfg","settings_0074.cfg","tower_campaign_v1.cfg"]
var checks:Array=[]
var game:Node
var content=Content.new()
var old_dir:String
var old_sha:Dictionary={}
var case_name:String="exact"
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:push_error(label)
func same_bonuses(actual:Dictionary,expected:Dictionary)->bool:
 if actual.size()!=expected.size():return false
 for key:Variant in expected:
  if not actual.has(key) or not is_equal_approx(float(actual[key]),float(expected[key])):return false
 return true
func run()->void:
 case_name="socket" if OS.get_environment("SAVE_CONTINUITY_CASE")=="socket" else "exact"
 old_dir=OS.get_user_data_dir().get_base_dir().path_join("0.0.9.0")
 var old:Dictionary={};var seed_ok:bool=true
 for name:String in SAVE_NAMES:
  var path:String=old_dir.path_join(name);var config:=ConfigFile.new();var error:Error=config.load(path)
  check("old0.0.9.0 seed readable "+name,error==OK);seed_ok=seed_ok and error==OK
  if error==OK:old[name]=config;old_sha[name]=FileAccess.get_sha256(path)
  check("new destination starts without save or fallback "+name,not FileAccess.file_exists("user://"+name) and not FileAccess.file_exists("user://"+name+".bak"))
 var meta_path:String=OS.get_environment("SAVE_CONTINUITY_SEED_META")
 var metadata:Variant=JSON.parse_string(FileAccess.get_file_as_string(meta_path)) if FileAccess.file_exists(meta_path) else null
 check("prior-version API metadata available",metadata is Dictionary and metadata.get("source_version","")=="0.0.9.0")
 if not seed_ok or not metadata is Dictionary:finish.call_deferred({});return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 check("actual main scene is ready",game.ready_for_play)
 check("isolated new version directory",OS.get_user_data_dir().ends_with("0.0.9.1") and ProjectSettings.get_setting("application/config/version")=="0.0.9.1")
 var chars:ConfigFile=old[SAVE_NAMES[0]]
 check("selected character preserved",game.progression.selected_character==str(chars.get_value("meta","selected_character")))
 var nondefault_rank:bool=false;var nonzero_xp:bool=false
 for id:String in chars.get_section_keys("characters"):
  var expected:Dictionary=chars.get_value("characters",id);var actual:Dictionary=game.progression.for_id(id)
  check("character record exists "+id,game.progression.profiles.has(id))
  for key in ["level","xp","points"]:check("character field preserved "+id+" "+key,actual[key]==expected[key])
  nonzero_xp=nonzero_xp or int(expected.xp)>0
  for rank:String in expected.get("ranks",{}):
   nondefault_rank=nondefault_rank or int(expected.ranks[rank])>0
   check("character rank preserved "+id+" "+rank,int(actual.ranks.get(rank,0))==int(expected.ranks[rank]))
 check("source exercises earned XP",nonzero_xp)
 check("source exercises purchased character rank",nondefault_rank)
 var quality:ConfigFile=old[SAVE_NAMES[1]]
 check("quality mode preserved",game.quality.mode==int(quality.get_value("video","mode")))
 check("FPS preference preserved",game.quality.target_fps==int(quality.get_value("video","fps")))
 check("metrics preference preserved",game.quality.show_metrics==bool(quality.get_value("video","metrics")))
 check("shake preference preserved",game.quality.screen_shake==bool(quality.get_value("video","shake")))
 check("sound preference preserved",game.quality.muted==bool(quality.get_value("audio","muted")))
 var expected:Dictionary=old[SAVE_NAMES[2]].get_value("expansion","data")
 for key in ["schema","unlocked","selected","cleared","gold","owned","gems","loadouts","sockets","starter"]:
  check("campaign field preserved exactly "+key,game.expansion.data[key]==expected[key])
 var already_canonical:bool=true
 for id:Variant in expected.owned:
  if str(id).ends_with(".0") and content.items.has(str(id).trim_suffix(".0")):already_canonical=false
 check("source already has canonical reward IDs",already_canonical)
 check("source exercises equipped items",not expected.loadouts.is_empty())
 if case_name=="socket":
  check("socket fixture uses real prior-version socket API",bool(metadata.get("socket_added_with_prior_api",false)))
  check("source exercises a nonempty equipped socket",expected.sockets.get("buyucu_weapon_0","")=="red_round" and expected.loadouts.get("buyucu",{}).get("weapon","")=="buyucu_weapon_0")
 else:
  check("exact source copy was not enriched",not bool(metadata.get("socket_added_with_prior_api",false)))
 for id:String in metadata.bonuses:
  check("equipped/socketed combat bonuses preserved "+id,same_bonuses(game.equipment.bonuses(id),metadata.bonuses[id]))
 for name:String in SAVE_NAMES:check("new migrated save exists "+name,FileAccess.file_exists("user://"+name))
 var persisted:=ConfigFile.new();var persisted_ok:bool=persisted.load("user://tower_campaign_v1.cfg")==OK
 check("migrated campaign readable on disk",persisted_ok)
 if persisted_ok:check("all migrated campaign data persisted exactly",persisted.get_value("expansion","data",{})==expected)
 # Pick an actual uncleared unlocked chapter. The0.0.9.0 seed already cleared3.
 var chapter:int=0
 for number:int in range(1,int(expected.unlocked)+1):
  if not expected.cleared.has(str(number)):chapter=number;break
 check("source has an unlocked uncleared chapter",chapter>0)
 if chapter>0:
  check("actual uncleared chapter starts after migration",game.start_chapter(chapter))
  var director=game.combat.director;director.spawn_boss();var boss=director.boss
  boss.state="chase";boss.health=1.;boss.receive_damage(100000.,Vector2.RIGHT)
  await process_frame;await process_frame;game.run_build.pending=0;game.finish_queued_victory()
  var reward:Dictionary=game.chapter_reward
  check("actual boss death produces a first-clear reward",not reward.is_empty() and bool(reward.get("first_clear",false)) and int(reward.get("chapter",0))==chapter)
  check("new first-clear equipment ID is valid",not reward.is_empty() and content.items.has(str(reward.get("equipment",""))))
  if not reward.is_empty():
   var loot:String=str(reward.get("equipment",""));var gem:String=str(reward.get("gem",""))
   check("new first-clear loot is actually owned",int(game.expansion.data.owned.get(loot,0))==mini(999,int(expected.owned.get(loot,0))+1))
   check("new first-clear gem is actually owned",content.gems.has(gem) and int(game.expansion.data.gems.get(gem,0))==mini(999,int(expected.gems.get(gem,0))+1))
   check("new first-clear gold added to migrated balance",int(game.expansion.data.gold)==int(expected.gold)+int(reward.get("gold",0)))
 finish.call_deferred({"seed_gold":expected.gold,"seed_unlocked":expected.unlocked,"source_socket_count":expected.sockets.size(),"first_clear_test_chapter":chapter,"seed_metadata":meta_path})
func finish(details:Dictionary)->void:
 for name:String in old_sha:check("old0.0.9.0 file untouched through migration and gameplay "+name,FileAccess.get_sha256(old_dir.path_join(name))==old_sha[name])
 var passed:bool=true
 for item:Dictionary in checks:passed=passed and bool(item.passed)
 var report={"version":ProjectSettings.get_setting("application/config/version"),"case":case_name,"passed":passed,"seeded_version":"0.0.9.0","seed_directory":old_dir,"user_directory":OS.get_user_data_dir(),"checks":checks,"details":details,"old_file_sha256":old_sha,"android_device_tested":false,"engine":Engine.get_version_info().string}
 var file=FileAccess.open("res://docs/save_continuity_0091_"+case_name+".json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("SAVE_CONTINUITY_0091 ",case_name," ",checks.size()," ",passed)
 if game!=null:
  game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame
 quit(0 if passed else 1)
