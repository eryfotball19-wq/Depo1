extends RefCounted
const Profiles=preload("res://scripts/attack_profiles.gd")
const Catalog=preload("res://scripts/stat_catalog.gd")
static var DEFINITIONS:Dictionary={}
static func for_id(id:String,permanent:Dictionary={},run_mods:Dictionary={})->Dictionary:
 if DEFINITIONS.is_empty():DEFINITIONS=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/characters_0053.json"))
 if not DEFINITIONS.has(id):id="buyucu"
 var result:Dictionary=DEFINITIONS[id].duplicate(true)
 for key in Catalog.ORDER:
  var spec:Dictionary=Catalog.DEFINITIONS[key];var rank:int=clampi(int(permanent.get(key,0)),0,int(spec["max"]))
  var base:float=float(result[key]);var acquired:float=float(run_mods.get(key,0))
  if spec["mode"]=="scale":result[key]=base*(1.+float(spec["step"])*rank+acquired)
  elif spec["mode"]=="flat":result[key]=base+float(spec["step"])*rank+acquired
  else:result[key]=(base+acquired)*(1.+float(spec["step"])*rank)
 if float(DEFINITIONS[id]["area_radius"])==0 and float(run_mods.get("area_radius",0))>0:
  result["area_radius"]=maxf(60.,float(run_mods["area_radius"])+20.)*(1.+.08*int(permanent.get("area_radius",0)));result["splash_ratio"]=.35
 result["crit_lifesteal"]=float(result["crit_lifesteal"])*(1.+.1*int(permanent.get("lifesteal",0)))
 var limits={"crit":[0.,.6],"crit_power":[1.,3.5],"dodge":[0.,.35],"armor_pen":[0.,.75],"lifesteal":[0.,.2],"crit_lifesteal":[0.,.3],"move":[160.,345.],"attack_speed":[.5,4.5],"range":[240.,850.],"projectile_speed":[250.,1500.],"area_radius":[0.,220.],"knockback":[0.,150.]}
 for key in limits:result[key]=clampf(float(result[key]),limits[key][0],limits[key][1])
 result["projectile_count"]=clampi(roundi(result["projectile_count"]),1,5);result["pierce"]=clampi(roundi(result["pierce"]),0,5)
 var profile:Dictionary=Profiles.for_id(id).duplicate(true)
 var cooldown:float=1./float(result["attack_speed"]);var timing:float=cooldown/float(profile["cooldown"])
 profile["windup"]=float(profile["windup"])*timing;profile["duration"]=float(profile["duration"])*timing;profile["cooldown"]=cooldown
 var count:int=int(result["projectile_count"])
 var original_times:Array=profile["release_times"].duplicate()
 var times:Array=[]
 for index in mini(count,original_times.size()):times.append(float(original_times[index])*timing)
 var extra_count:int=maxi(0,count-times.size())
 var last:float=float(times.back()) if not times.is_empty() else float(profile["windup"])
 var end:float=maxf(last,profile["duration"]-.045)
 for index in extra_count:times.append(lerpf(last,end,float(index+1)/extra_count))
 profile["release_times"]=times
 var base_count:int=int(DEFINITIONS[id]["projectile_count"]);var extra:int=maxi(0,count-base_count)
 profile["damage"]=float(result["attack"])*(base_count*(1.+extra*.2))/count
 profile["range"]=result["range"];profile["speed"]=result["projectile_speed"]
 result["profile"]=profile;result["attack_rate"]=result["attack_speed"];result["shots_per_attack"]=count;result["base_count"]=base_count
 return result
static func damage_after_armor(raw:float,armor:float,penetration:float)->int:
 if raw<=0:return 0
 return maxi(1,roundi(raw*100./(100.+maxf(0,armor)*(1.-clampf(penetration,0,.75)))))
