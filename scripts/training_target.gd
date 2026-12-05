extends StaticBody2D
signal defeated(target:Node)
const Stats=preload("res://scripts/character_stats.gd")
const Art = preload("res://scripts/project_art.gd")
var max_health:float=220.
var health:float=220.
var armor:float=0.
var alive:bool=true
var respawn_timer:float=0.
var home:Vector2
var push_velocity:=Vector2.ZERO
var slow_amount:float=0.
var slow_timer:float=0.
var status_art:Node2D
var status_font:Font=Art.font("res://assets/fonts/ui_bold.ttf")
var collision_shape:CollisionShape2D
var spawn_serial:int=0
var status_style:=StyleBoxFlat.new()

var hit_count: int = 0
var total_damage: int = 0
var hit_age: float = 10.0
var recoil: Vector2 = Vector2.ZERO
var selected: bool = false
var sprite: Sprite2D
var material_flash: ShaderMaterial
var rest_position: Vector2
var art_scale: float = 1.0
var impact_radius: float = 28.0
var feedback: Node2D
var paused: bool = false
var impact_offset: Vector2 = Vector2(3,-73)

func setup(entry: Dictionary) -> void:
 collision_layer = 1
 collision_mask = 2
 var shape := CollisionShape2D.new()
 var circle := CircleShape2D.new()
 circle.radius = 22
 collision_shape=shape
 shape.shape = circle
 shape.position = Vector2(0,-8)
 add_child(shape)
 feedback = Node2D.new()
 feedback.z_index = -1
 feedback.draw.connect(draw_feedback)
 add_child(feedback)
 sprite = Sprite2D.new()
 sprite.centered = false
 var texture := AtlasTexture.new()
 texture.atlas = Art.texture(str(entry["texture"]))
 var r: Array = entry["region"]
 texture.region = Rect2(r[0],r[1],r[2],r[3])
 sprite.texture = texture
 sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
 sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 art_scale = float(entry["scale"])
 if entry.has("impact"): impact_offset = Vector2(entry["impact"][0],entry["impact"][1])
 sprite.scale = Vector2.ONE * art_scale
 var a: Array = entry["anchor"]
 rest_position = -Vector2(a[0],a[1]) * art_scale
 sprite.position = rest_position
 material_flash = ShaderMaterial.new()
 material_flash.shader = preload("res://assets/combat/target_flash.gdshader")
 sprite.material = material_flash
 add_child(sprite)
 feedback.queue_redraw()
 home=position;status_style.bg_color=Color(.025,.04,.03,.85);status_style.set_corner_radius_all(3)
 status_art=Node2D.new();status_art.z_index=3;status_art.draw.connect(draw_status);add_child(status_art)

func hit(damage: int, direction: Vector2) -> void:
 if not alive or damage<=0:return
 var applied:int=mini(damage,ceili(health));health=maxf(0,health-applied)
 hit_count += 1
 total_damage += applied
 hit_age = 0.0
 recoil = direction * Vector2(5.5,2.8)
 material_flash.set_shader_parameter("hit_flash",0.82)
 feedback.queue_redraw()

 if health<=0:
  alive=false;respawn_timer=2.5;sprite.hide();selected=false;collision_shape.set_deferred("disabled",true);defeated.emit(self)

func impact_position() -> Vector2:
 return global_position + impact_offset

func _physics_process(delta: float) -> void:
 if paused: return
 if not alive:
  respawn_timer-=delta
  if respawn_timer<=0:reset_training()
  feedback.queue_redraw();status_art.queue_redraw();return
 slow_timer=maxf(0,slow_timer-delta)
 if slow_timer<=0:slow_amount=0
 push_velocity=push_velocity.move_toward(Vector2.ZERO,delta*500);position+=push_velocity*delta
 position=home+(position-home).limit_length(76.);position=position.lerp(home,1.-exp(-2.5*delta))
 status_art.queue_redraw()
 hit_age += delta
 var pulse := exp(-hit_age * 20.0) * cos(hit_age * 42.0)
 var squash := Vector2(1.0 + exp(-hit_age*18.0)*0.055,1.0-exp(-hit_age*18.0)*0.035)
 sprite.position = rest_position * squash + recoil * pulse
 sprite.scale = Vector2.ONE * art_scale * squash
 material_flash.set_shader_parameter("hit_flash",maxf(0,1.0-hit_age/0.095)*0.82)
 feedback.queue_redraw()

func draw_feedback() -> void:
 if not alive:return
 feedback.draw_set_transform(Vector2(3,-1),0,Vector2(1,0.28))
 feedback.draw_circle(Vector2.ZERO,34,Color(0.01,0.025,0.01,0.20),true,-1,true)
 feedback.draw_set_transform(Vector2.ZERO)
 if selected:
  feedback.draw_set_transform(Vector2(0,1),0,Vector2(1,0.38))
  feedback.draw_arc(Vector2.ZERO,37,0,TAU,60,Color(1.0,0.83,0.40,0.75),2.5,true)
  feedback.draw_set_transform(Vector2.ZERO)

func receive_damage(raw:float,direction:Vector2,penetration:float=0.,push:float=0.,slow:float=0.,duration:float=0.)->int:
 if not alive:return 0
 var applied:int=mini(Stats.damage_after_armor(raw,armor,penetration),ceili(health));hit(applied,direction)
 if alive:
  push_velocity+=direction.normalized()*minf(150,push)*2.
  slow_amount=maxf(slow_amount,clampf(slow,0,.8));slow_timer=maxf(slow_timer,duration)
 return applied
func reset_training()->void:
 health=max_health;alive=true;respawn_timer=0;slow_amount=0;slow_timer=0;push_velocity=Vector2.ZERO;position=home;spawn_serial+=1
 sprite.show();collision_shape.set_deferred("disabled",false);material_flash.set_shader_parameter("hit_flash",0.);reset_physics_interpolation()
func slow_factor()->float:return 1.-slow_amount if slow_timer>0 else 1.
func draw_status()->void:
 if not alive:
  status_art.draw_arc(Vector2(0,-5),24,-PI*.5,-PI*.5+TAU*(1.-respawn_timer/2.5),32,Color(.7,.8,.65,.48),2,true);return
 if not selected and health>=max_health and armor<=0 and slow_timer<=0:return
 var at:=Vector2(-37,-133);status_art.draw_style_box(status_style,Rect2(at,Vector2(74,6)))
 status_art.draw_rect(Rect2(at+Vector2.ONE,Vector2(72*health/max_health,4)),Color("e9c67d") if armor>0 else Color("9dce87"))
 if armor>0:status_art.draw_string(status_font,Vector2(-29,-140),"ZIRHLI",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("d3dce4"))
 if slow_timer>0:status_art.draw_arc(Vector2(0,-52),30,0,TAU,32,Color(.3,.85,1.,.65),1.7,true)
