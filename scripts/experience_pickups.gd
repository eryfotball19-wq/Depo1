extends Node2D
## Fixed-capacity, batched ground crystals. Only collection grants run EXP.
signal experience_collected(amount:int, at:Vector2)
const CAPACITY:int=384
const MAGNET_RADIUS:float=112.0
const COLLECT_RADIUS:float=26.0
var hero:CharacterBody2D
var interface:CanvasLayer
var items:Array[Dictionary]=[]
var active_count:int=0
var total_dropped:int=0
var total_collected:int=0
var merged_drops:int=0
var clock:float=0.0
var glow:Node2D
var flashes:Array[Dictionary]=[]
var ray:=PhysicsRayQueryParameters2D.new()

func setup(player:CharacterBody2D,hud:CanvasLayer)->void:
 hero=player;interface=hud;z_index=-2;physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 for i in CAPACITY:
  items.append({"active":false,"pos":Vector2.ZERO,"home":Vector2.ZERO,"value":0,"age":0.0,"phase":float(i)*2.39996,"flying":false})
 for i in 24:flashes.append({"active":false,"pos":Vector2.ZERO,"age":0.0})
 ray.collision_mask=1;ray.hit_from_inside=true
 glow=Node2D.new();add_child(glow)
 var additive:=CanvasItemMaterial.new();additive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;glow.material=additive
 glow.draw.connect(draw_glow)

func drop(at:Vector2,amount:int)->void:
 if amount<=0:return
 total_dropped+=amount
 for item in items:
  if item["active"]:continue
  item["active"]=true;item["pos"]=at;item["home"]=at;item["value"]=amount;item["age"]=0.0;item["flying"]=false
  active_count+=1;queue_redraw();glow.queue_redraw();return
 # Preserve all EXP on saturation by merging into the nearest existing crystal.
 var nearest:Dictionary=items[0];var distance:float=INF
 for item in items:
  var d:float=at.distance_squared_to(item["pos"])
  if d<distance:distance=d;nearest=item
 nearest["value"]+=amount;merged_drops+=1

func clear()->void:
 for item in items:item["active"]=false
 for flash in flashes:flash["active"]=false
 active_count=0;total_dropped=0;total_collected=0;merged_drops=0;clock=0
 queue_redraw()
 if is_instance_valid(glow):glow.queue_redraw()

func collect(item:Dictionary)->void:
 if not item["active"]:return
 var amount:int=item["value"];var at:Vector2=item["pos"]
 item["active"]=false;active_count-=1;total_collected+=amount
 for flash in flashes:
  if flash["active"]:continue
  flash["active"]=true;flash["pos"]=hero.global_position+Vector2(0,-24);flash["age"]=0;break
 experience_collected.emit(amount,at)

func collect_all()->void:
 # Chapter completion banks remaining crystals through the same EXP event.
 var amount:int=0
 for item in items:
  if item["active"]:amount+=int(item["value"]);item["active"]=false
 active_count=0;total_collected+=amount
 if amount>0:experience_collected.emit(amount,hero.global_position)
 queue_redraw();glow.queue_redraw()

func _physics_process(delta:float)->void:
 if not is_instance_valid(hero) or interface.is_blocking() or hero.current_health<=0:return
 clock+=delta
 var was_animated:bool=active_count>0
 for item in items:
  if not item["active"]:continue
  item["age"]+=delta
  if float(item["age"])<0.32:continue
  var to_player:Vector2=hero.global_position-(item["pos"] as Vector2)
  if not item["flying"] and to_player.length_squared()<=MAGNET_RADIUS*MAGNET_RADIUS:
   ray.from=hero.global_position+Vector2(0,-5);ray.to=item["pos"]
   if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():item["flying"]=true
  if item["flying"]:
   var target:Vector2=hero.global_position+Vector2(0,-15)
   item["pos"]=(item["pos"] as Vector2).move_toward(target,delta*660.0)
   if (item["pos"] as Vector2).distance_squared_to(target)<=COLLECT_RADIUS*COLLECT_RADIUS:
    collect(item)
    # Opening a level-up is deferred; never collect the same slot twice.
 for flash in flashes:
  if flash["active"]:
   was_animated=true;flash["age"]+=delta;flash["active"]=float(flash["age"])<0.36
 if was_animated or active_count>0:queue_redraw();glow.queue_redraw()

func art_position(item:Dictionary)->Vector2:
 var age:float=item["age"]
 var lift:float=sin(minf(1.0,age/0.32)*PI)*23.0 if age<0.32 else 1.5+sin(clock*2.8+float(item["phase"]))*1.8
 return (item["pos"] as Vector2)+Vector2(0,-6-lift)

func draw_glow()->void:
 for item in items:
  if not item["active"]:continue
  var at:Vector2=art_position(item);var size:float=1.25 if int(item["value"])>=64 else 1.0
  glow.draw_circle(at,16.0*size,Color(.08,.68,.61,.06),true,-1,true)
  glow.draw_circle(at,10.0*size,Color(.12,.85,.81,.10),true,-1,true)
 for flash in flashes:
  if not flash["active"]:continue
  var t:float=float(flash["age"])/.36
  glow.draw_arc(flash["pos"],lerpf(8,32,t),0,TAU,28,Color(.4,1,.85,(1-t)*.55),2,true)

func _draw()->void:
 for item in items:
  if not item["active"]:continue
  var at:Vector2=art_position(item);var s:float=1.3 if int(item["value"])>=64 else 1.0
  var gold:bool=int(item["value"])>=300
  var ink:=Color("f5cd78") if gold else Color("55eacb")
  var points:=PackedVector2Array([Vector2(0,-9),Vector2(6,-3),Vector2(5,5),Vector2(0,9),Vector2(-5,5),Vector2(-6,-3)])
  draw_set_transform(item["pos"],0,Vector2(1,.36));draw_circle(Vector2(1,0),9*s,Color(.01,.04,.02,.24),true,-1,true)
  draw_set_transform(at,0,Vector2.ONE*s)
  draw_colored_polygon(points,ink.darkened(.4));draw_polyline(PackedVector2Array([points[0],points[1],points[2],points[3],points[4],points[5],points[0]]),ink,1.2,true)
  draw_colored_polygon(PackedVector2Array([points[0],Vector2(0,1),points[5]]),ink.lightened(.48))
  draw_colored_polygon(PackedVector2Array([points[0],points[1],Vector2(0,1)]),ink)
  draw_line(Vector2(0,1),Vector2(0,7),ink.lightened(.18),1.1,true)
  draw_circle(Vector2(-1,-4),1.2,Color("effff2"),true,-1,true)
 draw_set_transform(Vector2.ZERO)
