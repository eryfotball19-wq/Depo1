extends Node2D
## Cheap world-space atmosphere. It never participates in targeting or collisions.
static var glow_texture:Texture2D
var hero:Node2D
var interface:CanvasLayer
var quality_level:int=1
var visible_world:=Rect2()
var clock:float=0.0
var draw_clock:float=0.0
var motes:Array[Vector3]=[]

static func radial_texture()->Texture2D:
 if glow_texture!=null:return glow_texture
 var gradient:=Gradient.new()
 gradient.set_color(0,Color(1,1,1,.8))
 gradient.set_color(1,Color(1,1,1,0))
 gradient.add_point(.22,Color(1,1,1,.45))
 gradient.add_point(.58,Color(1,1,1,.08))
 var texture:=GradientTexture2D.new()
 texture.gradient=gradient;texture.width=64;texture.height=64
 texture.fill=GradientTexture2D.FILL_RADIAL
 texture.fill_from=Vector2(.5,.5);texture.fill_to=Vector2(1,.5)
 glow_texture=texture
 return glow_texture

func setup(player:Node2D,hud:CanvasLayer)->void:
 hero=player;interface=hud;z_index=3
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var material_add:=CanvasItemMaterial.new()
 material_add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;material=material_add
 var random:=RandomNumberGenerator.new();random.seed=740074
 for i in 80:motes.append(Vector3(random.randf_range(100,2200),random.randf_range(100,2970),random.randf()*TAU))

func _process(delta:float)->void:
 if quality_level==0 or not is_instance_valid(hero) or interface.is_blocking():
  if visible:hide()
  return
 show();clock+=delta;draw_clock-=delta
 if draw_clock<=0:
  draw_clock=1.0/30.0;queue_redraw()

func _draw()->void:
 if quality_level==0:return
 var count:int=80 if quality_level==2 else 40
 for i in count:
  var point:Vector3=motes[i]
  var at:=Vector2(point.x+sin(clock*.32+point.z)*24,point.y+cos(clock*.22+point.z)*18)
  if not visible_world.has_point(at):continue
  var pulse:float=.3+.7*pow(.5+.5*sin(clock*1.4+point.z),2)
  var ink:=Color(.65,.93,.46,.35*pulse) if i%3!=0 else Color(1,.77,.36,.32*pulse)
  draw_texture_rect(radial_texture(),Rect2(at-Vector2(14,14),Vector2(28,28)),false,ink)
  draw_circle(at,1.3,Color(ink.r,ink.g,ink.b,pulse*.65),true,-1,true)
