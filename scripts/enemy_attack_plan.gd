extends RefCounted
## Shared world-space geometry for warnings and damage; chosen at commitment.
static func circle(at:Vector2,radius:float,delay:float=0.)->Dictionary:
 return {"at":at,"radius":radius,"delay":delay}
static func build(actor:Node2D,target:Vector2)->Dictionary:
 var from:Vector2=actor.global_position
 var toward:Vector2=(target-from).normalized()
 if toward==Vector2.ZERO:toward=Vector2.DOWN
 var distance:float=from.distance_to(target)
 var p:Dictionary={"mode":"slam","label":"AĞIR VURUŞ","windup":.82,"recovery":.85,"cooldown":1.45,"damage_scale":1.,"duration":.12,"from":from,"to":target,"direction":toward,"width":28.,"zones":[],"inner":94.,"outer":300.}
 if not actor.is_boss:
  match actor.kind:
   "moss_slime":
    p.merge({"mode":"hop","label":"SIÇRAMA","windup":.48,"duration":.30,"recovery":.45,"cooldown":1.15,"to":from+toward*minf(distance,150.)},true)
    p["zones"]=[circle(p["to"],34.)]
   "thorn_wolf":p.merge({"mode":"rush","label":"PENÇE HAMLESİ","windup":.55,"duration":.32,"recovery":.68,"cooldown":1.35,"to":from+toward*clampf(distance+55.,110.,285.),"width":29.},true)
   _:p["zones"]=[circle(target,62.)]
 else:
  var sequence:Array=["slam","rush","slam","rush"]
  if actor.boss_role=="alpha":sequence=["rush","rush","hop"] if actor.boss_phase==1 else ["rush","hop","rush","cascade"]
  elif actor.boss_phase==2:sequence=["slam","cascade","rush","cascade"]
  elif actor.boss_phase==3:sequence=["wave","rush","cascade","slam"]
  var mode:String=sequence[actor.attack_index%sequence.size()]
  if mode=="slam" and distance>205.:mode="rush"
  p.merge({"mode":mode,"windup":1.05,"recovery":1.05,"cooldown":1.35,"width":53.},true)
  match mode:
   "slam":p["zones"]=[circle(from+toward*minf(distance,185.),112.)]
   "rush":p.merge({"label":"EZİCİ HÜCUM","windup":1.10,"duration":.62,"recovery":1.15,"to":from+toward*clampf(distance+85.,180.,430.)},true)
   "cascade":
    p.merge({"label":"DİKEN YAĞMURU","windup":1.05,"duration":.98,"recovery":1.10},true)
    var center:Vector2=from+toward*minf(distance,370.)
    var side:Vector2=toward.orthogonal()*112.
    p["zones"]=[circle(center,72.),circle(center-side,72.,.36),circle(center+side,72.,.72)]
   "wave":p.merge({"label":"YER DALGASI","windup":1.10,"duration":.90,"recovery":1.25,"damage_scale":.85},true)
   "hop":
    p.merge({"label":"YABAN SIÇRAYIŞI","windup":.78,"duration":.40,"recovery":.80,"to":from+toward*minf(distance,285.)},true)
    p["zones"]=[circle(p["to"],65.)]
  if actor.boss_role=="alpha":
   p["windup"]=maxf(.68,float(p["windup"])-.28)
   p["width"]=36.;p["damage_scale"]=.80;p["cooldown"]=.80
   if mode=="rush":p["duration"]=.42;p["to"]=from+toward*clampf(distance+65.,130.,330.)
   if mode=="cascade":p["zones"]=[circle(target,56.),circle(target+toward.orthogonal()*110.,56.,.40)]
  if actor.boss_phase==3:p["cooldown"]=float(p["cooldown"])*.85
 return p
static func in_circle(point:Vector2,zone:Dictionary)->bool:
 return point.distance_squared_to(zone["at"])<=pow(float(zone["radius"]),2)
static func in_swept_lane(point:Vector2,from:Vector2,to:Vector2,width:float)->bool:
 return point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,from,to))<=width*width
static func wave_radius(p:Dictionary,time:float)->float:
 return lerpf(float(p["inner"])+22.,float(p["outer"])-22.,clampf(time/float(p["duration"]),0,1))
