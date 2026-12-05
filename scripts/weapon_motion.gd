extends Node2D
## Aim and cast animation is independent of the locomotion sprite's frame.
var hero:CharacterBody2D
var ink:=Color.WHITE
func setup(player:CharacterBody2D)->void:
 hero=player;z_index=6
func _process(_delta:float)->void:
 if not is_instance_valid(hero):return
 # The current combat rig and pooled combat renderer own this presentation.
 # Keep this helper only for a legacy actor without the continuous rig.
 if is_instance_valid(hero.ranged_rig) and hero.ranged_rig.supported():
  hide();return
 visible=not hero.frozen and hero.current_health>0 and (hero.attack_active or hero.aim_hold>0.0) and hero.profile.get("kind","") not in ["arrow","bolt"]
 if visible:queue_redraw()
func _draw()->void:
 if not visible or hero.profile.is_empty():return
 var direction:Vector2=hero.attack_direction.normalized()
 var side:Vector2=direction.orthogonal()
 var origin:Vector2=to_local(hero.muzzle_position())
 var kind:String=hero.profile["kind"]
 var age:float=hero.attack_age
 var charge:float=clampf(age/maxf(.01,float(hero.profile["windup"])),0,1) if hero.attack_active else 0.0
 var release:float=maxf(0,1.-maxf(0,age-float(hero.profile["windup"]))*14.) if age>=float(hero.profile["windup"]) and hero.attack_active else 0.
 ink=hero.profile["color"]
 if kind in ["arrow","bolt"]:
  return # The actual authored weapon and hands belong to RangedCombatRig.
 elif kind in ["ice","fire","soul","lightning"]:
  # Four orbiting facets converge into the firing socket, then recoil outward.
  var radius:float=lerpf(25,9,charge)+release*9
  for i in 4:
   var axis:=Vector2.RIGHT.rotated(i*TAU/4.+age*5.)
   var at:Vector2=origin+axis*radius
   var tip:float=5+charge*3
   draw_colored_polygon(PackedVector2Array([at+axis*tip,at+axis.orthogonal()*2,at-axis*tip*.6,at-axis.orthogonal()*2]),Color(ink, .45+charge*.5))
  draw_arc(origin,radius*.65,direction.angle()+age*3,direction.angle()+age*3+PI*1.4,20,Color(ink,.4+charge*.3),1.7,true)
 else:
  # A short metallic fan makes the throw visible during full-speed locomotion.
  var reach:float=18+release*22
  draw_arc(origin,reach,direction.angle()-.55,direction.angle()+.55,12,Color(ink,.35+release*.55),2,true)
