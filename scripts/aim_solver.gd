extends RefCounted
## Constant-velocity interception; no arbitrary lateral offset on homing shots.
static func intercept(offset:Vector2,target_velocity:Vector2,speed:float,max_time:float)->Vector2:
 if offset.length_squared()<.0001:return Vector2.RIGHT
 var a:float=target_velocity.length_squared()-speed*speed
 var b:float=2.*offset.dot(target_velocity)
 var c:float=offset.length_squared()
 var time:float=-1.
 if absf(a)<.0001:
  if absf(b)>.0001:time=-c/b
 else:
  var discriminant:float=b*b-4.*a*c
  if discriminant>=0:
   var root:float=sqrt(discriminant)
   var first:float=(-b-root)/(2.*a)
   var second:float=(-b+root)/(2.*a)
   if first>0:time=first
   if second>0 and (time<0 or second<time):time=second
 if time<=0 or time>max_time:return offset.normalized()
 return (offset+target_velocity*time).normalized()
