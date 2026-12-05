extends RefCounted
const PERKS={
 "force":{"name":"Güçlü Atış","stat":"attack","amount":0.12,"weight":10.,"max":3,"description":"Saldırı gücü +%12","color":"eec779"},
 "haste":{"name":"Hızlı Eller","stat":"attack_speed","amount":0.10,"weight":9.,"max":3,"description":"Saldırı hızı +%10","color":"f2da8e"},
 "vitality":{"name":"Yaşam Gücü","stat":"health","amount":0.15,"weight":8.,"max":3,"description":"Azami can +%15","color":"9add9b"},
 "focus":{"name":"Kritik Odak","stat":"crit","amount":0.06,"weight":8.,"max":3,"description":"Kritik şansı +6 puan","color":"d4a4f4"},
 "execution":{"name":"Yıkıcı İsabet","stat":"crit_power","amount":0.25,"weight":7.,"max":3,"description":"Kritik hasar çarpanı +0,25","color":"e7a5d6"},
 "breaker":{"name":"Zırh Kıran","stat":"armor_pen","amount":0.10,"weight":7.,"max":3,"description":"Zırh delme +10 puan","color":"d5c3a2"},
 "piercing":{"name":"Delici Mermi","stat":"pierce","amount":1.,"weight":5.,"max":2,"description":"Mermi bir ek hedeften geçer","color":"c8dc93"},
 "siphon":{"name":"Yaşam Bağı","stat":"lifesteal","amount":0.02,"weight":6.,"max":3,"description":"Doğrudan isabetlerde %2 can çalma","color":"78ddc4"},
 "renewal":{"name":"Yenilenme","stat":"regen","amount":0.5,"weight":6.,"max":3,"description":"Saniyede +0,5 can yenileme","color":"99e3aa"},
 "evasion":{"name":"Çeviklik","stat":"dodge","amount":0.04,"weight":6.,"max":3,"description":"Kaçınma şansı +4 puan","color":"acd9ed"},
 "stride":{"name":"Hafif Adım","stat":"move","amount":0.08,"weight":7.,"max":3,"description":"Hareket hızı +%8","color":"b9df89"},
 "reach":{"name":"Uzun Menzil","stat":"range","amount":0.10,"weight":7.,"max":3,"description":"Saldırı menzili +%10","color":"d5d3a3"},
 "flight":{"name":"Hızlı Mermi","stat":"projectile_speed","amount":0.15,"weight":7.,"max":3,"description":"Mermi hızı +%15","color":"afd6ef"},
 "multishot":{"name":"Çoklu Atış","stat":"projectile_count","amount":1.,"weight":3.,"max":2,"description":"Seriye ek mermi; toplam hasar +%20","color":"f1c47e"},
 "expanse":{"name":"Geniş Etki","stat":"area_radius","amount":30.,"weight":5.,"max":3,"description":"Alan varsa büyür; yoksa küçük alan açar","color":"edaf85"},
 "impact":{"name":"Sarsıcı Güç","stat":"knockback","amount":0.25,"weight":6.,"max":3,"description":"Geri itme +%25","color":"e7bd95"}}
var character_id:String
var level:int=1
var experience:int=0
var pending:int=0
var owned:Dictionary={}
var modifiers:Dictionary={}
var offer:Array[String]=[]
var context:Dictionary={}
var rng:=RandomNumberGenerator.new()
func _init(id:String="buyucu",seed_value:int=0)->void:
 character_id=id
 if seed_value==0:rng.randomize()
 else:rng.seed=seed_value
func threshold()->int:return roundi(100.*pow(1.20,level-1))
func add_experience(amount:int)->int:
 if amount<=0:return 0
 experience+=amount;var gained:int=0
 while experience>=threshold() and level<50:
  experience-=threshold();level+=1
  if pending<remaining_capacity():pending+=1
  gained+=1
 if pending>0 and offer.is_empty():roll_offer()
 return gained
func roll_offer()->void:
 offer.clear();var candidates:Array[String]=[]
 for id in PERKS:
  if can_offer(id):candidates.append(id)
 for index in mini(3,candidates.size()):
  var total:float=0
  for id in candidates:total+=weight_for(id)
  var ticket:float=rng.randf()*total;var chosen:String=candidates.back()
  for id in candidates:
   ticket-=weight_for(id)
   if ticket<=0:chosen=id;break
  offer.append(chosen);candidates.erase(chosen)
func weight_for(id:String)->float:
 var favored={"ruh_ustasi":["siphon","renewal"],"suikastci":["focus","execution"],"atesci":["expanse","impact"],"avci":["breaker","piercing"],"golge":["stride","evasion"],"buyucu":["focus","expanse"],"gezgin":["stride","reach"],"firtina_ustasi":["haste","flight"]}
 return float(PERKS[id]["weight"])*(1.25 if id in favored.get(character_id,[]) else 1.)
func can_offer(id:String)->bool:
 if int(owned.get(id,0))>=int(PERKS[id]["max"]):return false
 var stat:String=PERKS[id]["stat"]
 var limits={"crit":0.6,"crit_power":3.5,"armor_pen":.75,"pierce":5.,"lifesteal":.2,"dodge":.35,"move":345.,"range":850.,"projectile_speed":1500.,"projectile_count":5.,"area_radius":220.,"knockback":150.,"attack_speed":4.5}
 return not limits.has(stat) or float(context.get(stat,0))<float(limits[stat])-.0001
func remaining_capacity()->int:
 var total:int=0
 for id in PERKS:
  if can_offer(id):total+=int(PERKS[id]["max"])-int(owned.get(id,0))
 return total
func refresh_context(stats:Dictionary)->void:
 context=stats;pending=mini(pending,remaining_capacity())
 var valid:bool=not offer.is_empty()
 for id in offer:valid=valid and can_offer(id)
 if pending>0 and not valid:roll_offer()
 if pending<=0:offer.clear()
func pick(id:String)->bool:
 if pending<=0 or not id in offer or not PERKS.has(id):return false
 var perk:Dictionary=PERKS[id]
 if int(owned.get(id,0))>=int(perk["max"]):return false
 owned[id]=int(owned.get(id,0))+1
 var stat:String=perk["stat"];modifiers[stat]=float(modifiers.get(stat,0))+float(perk["amount"])
 pending-=1;pending=mini(pending,remaining_capacity());offer.clear()
 if pending>0:roll_offer()
 return true
