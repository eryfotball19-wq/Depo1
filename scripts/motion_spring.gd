extends RefCounted
## Closed-form critically damped motion. Stable at different fixed-step sizes.
static func scalar(value:float,velocity:float,target:float,omega:float,delta:float)->Vector2:
 var error:float=value-target
 var c:float=velocity+omega*error
 var decay:float=exp(-omega*delta)
 return Vector2(target+(error+c*delta)*decay,(velocity-omega*c*delta)*decay)
static func vector(value:Vector2,velocity:Vector2,target:Vector2,omega:float,delta:float)->Array[Vector2]:
 var error:Vector2=value-target
 var c:Vector2=velocity+error*omega
 var decay:float=exp(-omega*delta)
 return [target+(error+c*delta)*decay,(velocity-c*omega*delta)*decay]
static func heading(value:float,velocity:float,target:float,omega:float,max_speed:float,delta:float)->Vector2:
 var goal:float=value+wrapf(target-value,-PI,PI)
 var next:Vector2=scalar(value,velocity,goal,omega,delta)
 var step:float=clampf(next.x-value,-max_speed*delta,max_speed*delta)
 return Vector2(wrapf(value+step,-PI,PI),clampf(next.y,-max_speed,max_speed))
