extends "res://scripts/attack_pose_clock.gd"
## Archer presentation retains the gameplay release schedule, but gives the
## recovery drawing a real interval between shots.
func sample(fraction:float)->Dictionary:
 if not engaged or leaving:return super.sample(fraction)
 var time:float=lerpf(previous_age,age,fraction)
 if not chained and time<first_release*.23:
  return pair(entry,"a0",smoothstep(0.,first_release*.23,time))
 if time<first_release*.72:
  return pair("a0","a1",smoothstep(first_release*.23,first_release*.72,time)) if not chained else pair("a1","a1")
 if time<first_release:
  return pair("a1","a2",smoothstep(first_release*.72,first_release,time))
 var hold:float=last_release+minf(.025,(period-last_release)*.1)
 if time<=hold:return pair("a2","a2")
 var recover:float=lerpf(hold,period,.60)
 if time<recover:return pair("a2","a3",smoothstep(hold,recover,time))
 return pair("a3","a1",smoothstep(recover,period,time))
