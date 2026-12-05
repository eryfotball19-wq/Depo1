extends RefCounted
var store:RefCounted
var catalog:RefCounted
func _init(saved:RefCounted,content:RefCounted)->void:store=saved;catalog=content
func grant(id:String,count:int=1)->bool:
 if not catalog.items.has(id) or count<1 or count>999:return false
 var old:Dictionary=store.data.duplicate(true)
 store.data.owned[id]=mini(999,int(store.data.owned.get(id,0))+count)
 return store.commit(old)
func equip(character:String,id:String)->bool:
 if not catalog.data.character_classes.has(character) or not catalog.items.has(id) or int(store.data.owned.get(id,0))<1:return false
 var item:Dictionary=catalog.items[id]
 if item.character!="" and item.character!=character:return false
 if item["class"]!=catalog.data.character_classes[character]:return false
 var old:Dictionary=store.data.duplicate(true)
 if not store.data.loadouts.has(character):store.data.loadouts[character]={}
 store.data.loadouts[character][item.slot]=id
 return store.commit(old)
func unequip(character:String,slot:String)->bool:
 if not store.data.loadouts.has(character) or not store.data.loadouts[character].has(slot):return false
 var old:Dictionary=store.data.duplicate(true);store.data.loadouts[character].erase(slot)
 return store.commit(old)
func combine(id:String)->bool:
 if not catalog.items.has(id):return false
 var entry:Dictionary=catalog.items[id]
 if int(entry.tier)>=4:return false
 var reserved:int=0
 for loadout:Dictionary in store.data.loadouts.values():
  if id in loadout.values():reserved=1
 if int(store.data.owned.get(id,0))-reserved<3:return false
 var old:Dictionary=store.data.duplicate(true);var next_id:String=entry.family+"_"+str(int(entry.tier)+1)
 store.data.owned[id]=int(store.data.owned[id])-3
 if int(store.data.owned[id])==0:store.data.sockets.erase(id)
 store.data.owned[next_id]=mini(999,int(store.data.owned.get(next_id,0))+1)
 return store.commit(old)
func purchase(id:String)->bool:
 if not catalog.items.has(id) or int(catalog.items[id].tier)!=0 or int(store.data.gold)<80 or int(store.data.owned.get(id,0))>=999:return false
 var old:Dictionary=store.data.duplicate(true)
 store.data.gold-=80;store.data.owned[id]=mini(999,int(store.data.owned.get(id,0))+1)
 return store.commit(old)
func unsocket(id:String)->bool:
 if not store.data.sockets.has(id):return false
 var old:Dictionary=store.data.duplicate(true);store.data.sockets.erase(id)
 return store.commit(old)
func grant_gem(id:String)->bool:
 if not catalog.gems.has(id):return false
 var old:Dictionary=store.data.duplicate(true);store.data.gems[id]=mini(999,int(store.data.gems.get(id,0))+1)
 return store.commit(old)
func socket(item_id:String,gem_id:String)->bool:
 if not catalog.items.has(item_id) or not catalog.gems.has(gem_id) or int(store.data.owned.get(item_id,0))<1:return false
 var used:int=0
 for key:String in store.data.sockets:
  if key!=item_id and store.data.sockets[key]==gem_id:used+=1
 if int(store.data.gems.get(gem_id,0))<=used:return false
 var old:Dictionary=store.data.duplicate(true);store.data.sockets[item_id]=gem_id
 return store.commit(old)
func bonuses(character:String)->Dictionary:
 var result:Dictionary={}
 for id:String in store.data.loadouts.get(character,{}).values():
  if not catalog.items.has(id) or int(store.data.owned.get(id,0))<1:continue
  var item:Dictionary=catalog.items[id]
  result[item.stat]=float(result.get(item.stat,0.))+float(item.bonus)
  var gem_id:String=str(store.data.sockets.get(id,""))
  if catalog.gems.has(gem_id):
   var gem:Dictionary=catalog.gems[gem_id];result[gem.stat]=float(result.get(gem.stat,0.))+float(gem.bonus)
 return result
