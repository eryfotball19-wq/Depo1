extends RefCounted
const CELL:float=64.
const WIDTH:int=36
const HEIGHT:int=48
const NEIGHBORS=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var requested_cell:=Vector2i(-999,-999)
var rebuild_count:int=0
var geometry_key:String=""
var geometry_reuses:int=0
var blocked:=PackedByteArray()
var distance:=PackedInt32Array()
var queue:=PackedInt32Array()
var neighbors:=PackedInt32Array()
var target_cell:=Vector2i(-1,-1)
var clock:float=0.
func build(world:Node2D,clearance:float=26.0)->void:
 requested_cell=Vector2i(-999,-999);target_cell=Vector2i(-1,-1);clock=0.
 var incoming:String=world.navigation_cache_key(clearance) if world.has_method("navigation_cache_key") else ""
 if not incoming.is_empty() and incoming==geometry_key and neighbors.size()==WIDTH*HEIGHT*4:
  geometry_reuses+=1;return
 geometry_key=incoming
 blocked.resize(WIDTH*HEIGHT);distance.resize(WIDTH*HEIGHT);queue.resize(WIDTH*HEIGHT)
 for y in HEIGHT:
  for x in WIDTH:
   var at:Vector2=(Vector2(x,y)+Vector2.ONE*.5)*CELL;var solid:bool=not world.walk_rect.grow(-clearance).has_point(at)
   for record in world.obstacle_records:
    if solid:break
    var polygon:PackedVector2Array=record["polygon"]
    solid=Geometry2D.is_point_in_polygon(at,polygon)
    if not solid:
     for i in polygon.size():
      if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,polygon[i],polygon[(i+1)%polygon.size()]))<clearance*clearance:solid=true;break
   blocked[y*WIDTH+x]=1 if solid else 0
 neighbors.resize(WIDTH*HEIGHT*4);neighbors.fill(-1)
 for y in HEIGHT:
  for x in WIDTH:
   var index:int=y*WIDTH+x
   if blocked[index]!=0:continue
   var base:int=index*4
   if x>0 and blocked[index-1]==0:neighbors[base]=index-1
   if x<WIDTH-1 and blocked[index+1]==0:neighbors[base+1]=index+1
   if y>0 and blocked[index-WIDTH]==0:neighbors[base+2]=index-WIDTH
   if y<HEIGHT-1 and blocked[index+WIDTH]==0:neighbors[base+3]=index+WIDTH
 distance.fill(-1)
func cell(at:Vector2)->Vector2i:return Vector2i(floori(at.x/CELL),floori(at.y/CELL))
func inside(c:Vector2i)->bool:return c.x>=0 and c.y>=0 and c.x<WIDTH and c.y<HEIGHT
func is_free(c:Vector2i)->bool:return inside(c) and blocked[c.y*WIDTH+c.x]==0
func position_free(at:Vector2)->bool:return is_free(cell(at))
func update(delta:float,target:Vector2)->void:
 clock-=delta;var c:=cell(target)
 if c==requested_cell:return
 if clock>0:return
 requested_cell=c;target_cell=c;clock=.12;rebuild_count+=1
 if not is_free(c):
  var best:float=INF
  for y in range(c.y-4,c.y+5):
   for x in range(c.x-4,c.x+5):
    var candidate:=Vector2i(x,y)
    if is_free(candidate) and Vector2(candidate).distance_squared_to(Vector2(c))<best:best=Vector2(candidate).distance_squared_to(Vector2(c));target_cell=candidate
 if not is_free(target_cell):return
 distance.fill(-1);var head:int=0;var tail:int=1;var first:int=target_cell.y*WIDTH+target_cell.x;queue[0]=first;distance[first]=0
 while head<tail:
  var index:int=queue[head];head+=1
  var base:int=index*4;var cost:int=distance[index]+1
  for slot in 4:
   var ni:int=neighbors[base+slot]
   if ni<0 or distance[ni]>=0:continue
   distance[ni]=cost;queue[tail]=ni;tail+=1
func line_clear(a:Vector2,b:Vector2)->bool:
 var count:int=maxi(1,ceili(a.distance_to(b)/25.))
 for i in range(1,count+1):
  if not position_free(a.lerp(b,float(i)/count)):return false
 return true
func direction(at:Vector2,target:Vector2)->Vector2:
 if line_clear(at,target):return (target-at).normalized()
 var c:=cell(at)
 if not inside(c):return (target-at).normalized()
 var best:int=2147483647;var best_at:Vector2=at
 for y in range(-1,2):
  for x in range(-1,2):
   var next:Vector2i=c+Vector2i(x,y)
   if not is_free(next):continue
   if x!=0 and y!=0 and (not is_free(c+Vector2i(x,0)) or not is_free(c+Vector2i(0,y))):continue
   var cost:int=distance[next.y*WIDTH+next.x]
   if cost>=0 and cost<best:best=cost;best_at=(Vector2(next)+Vector2.ONE*.5)*CELL
 return (best_at-at).normalized()
