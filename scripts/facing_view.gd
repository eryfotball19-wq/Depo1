extends RefCounted
## Visual direction only: never filters player movement or projectile physics.
static func choose(direction:Vector2,row:int,mirrored:bool)->Dictionary:
 if direction.length_squared()<.01:return {"row":row,"mirrored":mirrored}
 var d:Vector2=direction.normalized();var x:float=absf(d.x);var y:float=absf(d.y)
 if row==2:
  if y>x*1.25 and y>.25:row=1 if d.y<0 else 0
 elif x>y*1.35 and x>.25:row=2
 elif y>.25:row=1 if d.y<0 else 0
 if row==2:
  if x>.25:mirrored=d.x<0
 else:mirrored=false
 return {"row":row,"mirrored":mirrored}
