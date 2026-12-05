extends Control
var fill_color:Color=Color("6cc973")

var max_value:float=100.0:
 set(next):
  if is_equal_approx(max_value,maxf(1.0,next)):return
  max_value=maxf(1.0,next)
  queue_redraw()
var value:float=100.0:
 set(next):
  if is_equal_approx(value,next):return
  value=next
  queue_redraw()

func _draw()->void:
 var radius:float=size.y*0.5
 var start:=Vector2(radius,radius)
 var end:=Vector2(maxf(radius,size.x-radius),radius)
 draw_line(start,end,Color("263a29"),size.y,true)
 draw_circle(start,radius,Color("263a29"),true,-1,true)
 draw_circle(end,radius,Color("263a29"),true,-1,true)
 var portion:float=clampf(value/max_value,0,1)
 if portion>0:
  var filled:Vector2=start.lerp(end,portion)
  draw_line(start,filled,fill_color,size.y,true)
  draw_circle(start,radius,fill_color,true,-1,true)
  draw_circle(filled,radius,fill_color,true,-1,true)
