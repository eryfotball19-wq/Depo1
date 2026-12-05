extends RefCounted
## Ground targeting contours are intentionally absent. Anticipation is carried
## by body pose, color, sound and the boss attack name; damage plans are unchanged.
static func draw(canvas:Node2D,actor:Node2D)->void:
 if actor.state!="active" or actor.attack_plan.is_empty():return
 if actor.attack_plan["mode"]=="wave":
  # Only the actual travelling dust is shown: no targeting outline or circles.
  var p:Dictionary=actor.attack_plan
  var radius:float=preload("res://scripts/enemy_attack_plan.gd").wave_radius(p,actor.active_age)
  var center:Vector2=actor.to_local(p["from"])
  for i in 16:
   var dir:=Vector2.RIGHT.rotated(float(i)*TAU/16.)
   var at:Vector2=center+dir*radius
   var side:Vector2=dir.orthogonal()*(4.+float(i%3))
   canvas.draw_colored_polygon(PackedVector2Array([at-side,at+dir*6.,at+side]),Color(.78,.65,.37,.58))
  return
 if actor.attack_plan["mode"]!="cascade":return
 for i in actor.attack_plan["zones"].size():
  if not actor.fired_zones.has(i):continue
  var zone:Dictionary=actor.attack_plan["zones"][i]
  thorns(canvas,actor.to_local(zone["at"]),float(zone["radius"]),actor.active_age-float(zone["delay"]))
static func thorns(canvas:Node2D,center:Vector2,radius:float,age:float)->void:
 if age<0. or age>.28:return
 var emerge:float=sin(minf(age/.075,1.)*PI*.5)*(1.-smoothstep(.16,.28,age))
 if emerge<.005:return
 for i in 7:
  var at:Vector2=center+Vector2.RIGHT.rotated(i*TAU/6.)*radius*.48 if i<6 else center
  var tip:Vector2=at+Vector2(float(i%3-1)*7.,-(27.+float(i%3)*5.)*emerge)
  canvas.draw_colored_polygon(PackedVector2Array([at-Vector2(6,0),tip,at+Vector2(5,2)]),Color("a09250"))
  canvas.draw_colored_polygon(PackedVector2Array([at,tip,at+Vector2(5,2)]),Color("475e3a"))
