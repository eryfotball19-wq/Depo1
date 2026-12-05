extends SceneTree
var body:Node2D
var visual:Node2D
var fixed_body:Node2D
var fixed_visual:Node2D
var before:=Vector2(40,48)
var after:=Vector2(40,48)
var ticks:int=0
var frames:int=0
var captures:Array=[]
var busy:bool=false
func _initialize()->void:call_deferred("start")
func marker(parent:Node2D,tint:Color)->void:
 var square:=Polygon2D.new();square.polygon=PackedVector2Array([Vector2(-3,-3),Vector2(3,-3),Vector2(3,3),Vector2(-3,3)]);square.color=tint;parent.add_child(square)
func start()->void:
 root.size=Vector2i(240,160);Engine.max_fps=0
 body=Node2D.new();root.add_child(body);body.position=after
 visual=Node2D.new();visual.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF;body.add_child(visual);marker(visual,Color.RED)
 fixed_body=Node2D.new();fixed_body.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF;root.add_child(fixed_body);fixed_body.position=after+Vector2(0,40)
 fixed_visual=Node2D.new();fixed_visual.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF;fixed_body.add_child(fixed_visual);marker(fixed_visual,Color.GREEN)
func _physics_process(delta:float)->bool:
 if body==null:return false
 before=after;after+=Vector2(180.*delta,0.);ticks+=1
 body.position=after;fixed_body.position=after+Vector2(0,40)
 return false
func _process(_delta:float)->bool:
 if body==null or busy:return false
 var f:float=Engine.get_physics_interpolation_fraction()
 var expected:Vector2=before.lerp(after,f)
 visual.global_position=expected;fixed_visual.global_position=expected+Vector2(0,40)
 frames+=1
 if frames>4 and frames<20:
  busy=true;capture.call_deferred(f,expected,frames,ticks)
 if frames>=20:
  var file=FileAccess.open("/workspace/artifacts/jitter-0086/interpolation-repro.json",FileAccess.WRITE);file.store_string(JSON.stringify(captures,"  "));file.close();print(JSON.stringify(captures));quit()
 return false

func capture(f:float,expected:Vector2,number:int,tick:int)->void:
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 var sums:Array=[0.,0.];var counts:Array=[0,0]
 for y in range(40,95):
  for x in range(10,120):
   var c:Color=im.get_pixel(x,y)
   if c.r>.8 and c.g<.2:sums[0]+=x+.5;counts[0]+=1
   if c.g>.8 and c.r<.2:sums[1]+=x+.5;counts[1]+=1
 captures.append({"frame":number,"ticks":tick,"fraction":f,"expected":expected.x,"inherited_render_x":sums[0]/maxi(1,counts[0]),"off_render_x":sums[1]/maxi(1,counts[1])})
 busy=false
