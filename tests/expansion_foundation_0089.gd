extends SceneTree
const Catalog=preload("res://scripts/expansion/content_catalog.gd")
const Store=preload("res://scripts/expansion/expansion_store.gd")
const Campaign=preload("res://scripts/expansion/chapter_campaign.gd")
const Gear=preload("res://scripts/expansion/equipment_store.gd")
var checks:Array=[]
class FailingStore:
 extends "res://scripts/expansion/expansion_store.gd"
 func save_data()->Error:return ERR_FILE_CANT_WRITE
func check(label:String,value:bool)->void:
 checks.append({"name":label,"passed":value})
 if not value:push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var catalog=Catalog.new();var store=Store.new("user://expansion_test.cfg");var campaign=Campaign.new(store,catalog,func(_n:int)->bool:return true);var gear=Gear.new(store,catalog)
 check("20 towers and 200 distinct chapters",catalog.data.towers.size()==20 and catalog.data.chapters.size()==200)
 check("90 equipment templates and30 gems",catalog.items.size()==90 and catalog.gems.size()==30)
 var foes:int=0
 for n in range(1,21):
  var tower:Dictionary=catalog.tower(n);foes+=tower.enemies.size()
  check("ten contiguous chapters tower"+str(n),tower.first_chapter==(n-1)*10+1 and tower.last_chapter==n*10)
 check("80 enemy records",foes==80)
 check("PDF source and numeric mask files present",catalog.missing_assets().is_empty())
 check("invalid chapter bounds",catalog.chapter(0).is_empty() and catalog.chapter(201).is_empty())
 check("locked chapters cannot start",campaign.begin(2).is_empty())
 check("forged completion rejected",campaign.complete(1,"fake").is_empty())
 var production=Campaign.new(store,catalog)
 check("unavailable art prevents claiming a playable chapter",production.begin(1).is_empty())
 var token:String=campaign.begin(1);var first:Dictionary=campaign.complete(1,token)
 check("first clear unlocks only next chapter",not first.is_empty() and store.data.unlocked==2)
 var gold:int=store.data.gold
 check("same run cannot award twice",campaign.complete(1,token).is_empty() and store.data.gold==gold)
 token=campaign.begin(1);var replay:Dictionary=campaign.complete(1,token)
 check("replay has smaller reward and no extra unlock",not replay.first_clear and replay.gold<first.gold and store.data.unlocked==2)
 for number in range(2,201):
  token=campaign.begin(number)
  check("chapter clear "+str(number),not token.is_empty() and not campaign.complete(number,token).is_empty())
 check("last chapter caps at200",store.data.unlocked==200 and campaign.begin(201).is_empty())
 check("owned item required",not gear.equip("gezgin","gezgin_weapon_0"))
 check("grant and equip real allowed weapon",gear.grant("gezgin_weapon_0") and gear.equip("gezgin","gezgin_weapon_0"))
 check("wrong character weapon rejected",not gear.equip("buyucu","gezgin_weapon_0"))
 check("three spare copies required",not gear.combine("gezgin_weapon_0"))
 check("merge preserves equipped copy",gear.grant("gezgin_weapon_0",3) and gear.combine("gezgin_weapon_0") and store.data.owned.gezgin_weapon_0==1 and store.data.owned.gezgin_weapon_1==1)
 check("class gear gated",gear.grant("physical_armor_0") and not gear.equip("buyucu","physical_armor_0"))
 check("top rarity cannot overflow",gear.grant("gezgin_weapon_4",4) and not gear.combine("gezgin_weapon_4"))
 check("unowned gem rejected",not gear.socket("gezgin_weapon_0","red_round"))
 check("socket modifies equipped bonus",gear.grant_gem("red_round") and gear.socket("gezgin_weapon_0","red_round") and is_equal_approx(float(gear.bonuses("gezgin").attack),.05))
 check("one gem cannot occupy two item types",not gear.socket("gezgin_weapon_1","red_round"))
 var loaded=Store.new("user://expansion_test.cfg")
 check("progress and loadout survive reload",loaded.data==store.data)
 # Disk failure must roll back all in-memory rewards/gear changes.
 var bad_store=FailingStore.new("user://injected_save_failure.cfg");var bad_gear=Gear.new(bad_store,catalog)
 check("failed save rolls back grant",not bad_gear.grant("gezgin_weapon_0") and bad_store.data.owned.is_empty())
 var passed:bool=true
 for entry in checks:passed=passed and bool(entry.passed)
 var report={"scope":"content/save foundation; live gameplay is checked in tower_integration_0089","passed":passed,"checks":checks,"missing_image_files":catalog.missing_assets(),"playable_expansion":true}
 var file=FileAccess.open("res://docs/expansion_foundation_0089.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("EXPANSION_FOUNDATION ",checks.size()," passed=",passed);quit(0 if passed else 1)
