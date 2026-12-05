extends RefCounted
var store:RefCounted
var catalog:RefCounted
var readiness:Callable
var active_chapter:int=0
var active_token:String=""
func _init(saved:RefCounted,content:RefCounted,ready_check:Callable=Callable())->void:
 store=saved;catalog=content;readiness=ready_check
func is_unlocked(number:int)->bool:return number>=1 and number<=int(store.data.unlocked) and number<=200
func can_enter(number:int)->bool:
 if not is_unlocked(number):return false
 return bool(readiness.call(number)) if readiness.is_valid() else catalog.chapter_art_ready(number)
func select(number:int)->bool:
 if not is_unlocked(number):return false
 var previous:Dictionary=store.data.duplicate(true);store.data.selected=number
 return store.commit(previous)
func begin(number:int)->String:
 if not can_enter(number) or not select(number):return ""
 active_chapter=number;active_token=str(Time.get_ticks_usec())+"-"+str(get_instance_id())
 return active_token
func abandon()->void:active_chapter=0;active_token=""
func complete(number:int,token:String,character:String="")->Dictionary:
 if token.is_empty() or token!=active_token or number!=active_chapter:return {}
 var previous:Dictionary=store.data.duplicate(true);var key:String=str(number)
 var first:bool=not store.data.cleared.has(key);var chapter:Dictionary=catalog.chapter(number)
 var reward:int=int(chapter.first_clear_gold if first else chapter.replay_gold)
 store.data.gold=mini(100000000,int(store.data.gold)+reward)
 store.data.cleared[key]=int(store.data.cleared.get(key,0))+1
 if first and number==int(store.data.unlocked):store.data.unlocked=mini(200,number+1)
 var loot:String="";var gem_id:String=""
 if first and catalog.data.character_classes.has(character):
  var slot:String=["weapon","head","armor","gloves","boots","accessory"][(number-1)%6]
  var family:String=character+"_weapon" if slot=="weapon" else str(catalog.data.character_classes[character])+"_"+slot
  loot=family+"_"+str(int(chapter.equipment_tier))
  gem_id=str(catalog.data.gems[(number-1)%30].id)
  store.data.owned[loot]=mini(999,int(store.data.owned.get(loot,0))+1)
  store.data.gems[gem_id]=mini(999,int(store.data.gems.get(gem_id,0))+1)
 if not store.commit(previous):return {}
 abandon()
 return {"chapter":number,"first_clear":first,"gold":reward,"unlocked":store.data.unlocked,"equipment":loot,"gem":gem_id}
