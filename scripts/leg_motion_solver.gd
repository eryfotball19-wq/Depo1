extends RefCounted
## Equal-length two-bone solve in ground XY + height Z; projection is (x,y-z).
static func knee(hip:Vector3,foot:Vector3,length:float,pole:Vector3)->Vector3:
 var offset:Vector3=foot-hip
 var distance:float=clampf(offset.length(),.001,length*2.-.001)
 var axis:Vector3=offset.normalized() if offset.length_squared()>.000001 else Vector3.DOWN
 var bend:Vector3=pole-axis*pole.dot(axis)
 if bend.length_squared()<.0001:bend=Vector3.RIGHT-axis*axis.x
 bend=bend.normalized()
 return hip+axis*distance*.5+bend*sqrt(maxf(0,length*length-distance*distance*.25))
static func project(point:Vector3)->Vector2:
 return Vector2(point.x,point.y-point.z)
static func smooth_progress(value:float)->float:
 value=clampf(value,0,1)
 return value*value*value*(value*(value*6.-15.)+10.)
