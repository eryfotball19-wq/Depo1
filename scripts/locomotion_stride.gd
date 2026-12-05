extends RefCounted
## Presentation only, driven by distance travelled, never by attack age.
## A bounded boot excursion preserves the painted limb proportions. It does
## not claim world-locked feet without authored directional firing walks.
const TRAVEL:float=8.
const LIFT:float=3.
const CONTACT:float=.55

static func foot_offset(phase:float,direction:Vector2,weight:float)->Vector2:
 var time:float=fposmod(phase,1.)
 var swing:float=clampf((time-CONTACT)/(1.-CONTACT),0.,1.)
 var travel:float=lerpf(TRAVEL,-TRAVEL,time/CONTACT) if time<CONTACT else lerpf(-TRAVEL,TRAVEL,smoothstep(0.,1.,swing))
 var lift:float=sin(swing*PI)*LIFT
 return (direction*travel-Vector2(0.,lift))*clampf(weight,0.,1.)
