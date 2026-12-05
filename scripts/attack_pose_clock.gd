extends RefCounted
## Presentation only: one immutable volley schedule per attack. Damage/cooldowns
## stay in CombatHero. A completed physics attack must not rewind this clock.
var engaged:bool=false
var leaving:bool=false
var chained:bool=false
var attack_id:int=-1
var previous_age:float=0.
var age:float=0.
var period:float=.5
var first_release:float=.15
var last_release:float=.15
var entry:String="w0"
var exit_entry:String="a1"
var exit_previous:float=0.
var exit_age:float=0.
const EXIT_RECOVER:float=.08
const EXIT_READY:float=.18
const EXIT_IDLE:float=.30

func reset()->void:
 engaged=false;leaving=false;chained=false;attack_id=-1
 previous_age=0.;age=0.;exit_previous=0.;exit_age=0.

func begin(id:int,profile:Dictionary,displayed:String)->void:
 chained=engaged and not leaving
 engaged=true;leaving=false;attack_id=id;entry=displayed
 previous_age=0.;age=0.;exit_previous=0.;exit_age=0.
 period=maxf(.01,float(profile.cooldown))
 first_release=float(profile.release_times[0])
 last_release=float(profile.release_times.back())

func advance(delta:float)->void:
 previous_age=age;age+=delta
 exit_previous=exit_age
 if leaving:exit_age+=delta

func stop(displayed:String)->void:
 if not engaged or leaving:return
 leaving=true;exit_entry=displayed;exit_previous=0.;exit_age=0.

func pair(a:String,b:String,t:float=0.)->Dictionary:
 return {"a":a,"b":b,"t":clampf(t,0.,1.)}

func sample(fraction:float)->Dictionary:
 if not engaged:return {}
 if leaving:
  var time:float=lerpf(exit_previous,exit_age,fraction)
  if time<EXIT_RECOVER:return pair(exit_entry,"a3",smoothstep(0.,EXIT_RECOVER,time))
  if time<EXIT_READY:return pair("a3","a0",smoothstep(EXIT_RECOVER,EXIT_READY,time))
  if time<EXIT_IDLE:return pair("a0","w0",smoothstep(EXIT_READY,EXIT_IDLE,time))
  return {}
 var time:float=lerpf(previous_age,age,fraction)
 if not chained and time<first_release*.25:
  return pair(entry,"a0",smoothstep(0.,first_release*.25,time))
 if time<first_release*.75:
  return pair("a1","a1") if chained else pair("a0","a1",smoothstep(first_release*.25,first_release*.75,time))
 if time<first_release:return pair("a1","a2",smoothstep(first_release*.75,first_release,time))
 # Multiple projectiles share one planted firing stance. Each release still
 # receives its recoil impulse, without replaying a full-body windup.
 var hold:float=last_release+minf(.02,maxf(0.,period-last_release)*.15)
 if time<=hold:return pair("a2","a2")
 if time<period:return pair("a2","a1",smoothstep(hold,period,time))
 return pair("a1","a1")
