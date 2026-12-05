extends "res://scripts/hero.gd"

signal attack_opportunity()
signal attack_started()
signal attack_released(shot_index: int, direction: Vector2)
signal combat_feedback(kind:String,value:float)
signal defeated()

const Profiles = preload("res://scripts/attack_profiles.gd")
const WizardRigScript = preload("res://scripts/wizard_cast_rig.gd")
const Stats = preload("res://scripts/character_stats.gd")
const WAIST_HEIGHTS = {"gezgin":-28.0,"buyucu":-21.0,"suikastci":-29.0,"avci":-29.0,"atesci":-22.0,"ruh_ustasi":-22.0,"golge":-28.0,"firtina_ustasi":-29.0}
var attack_catalog: Dictionary = {}
var attack_frames: Array[AtlasTexture] = []
var attack_anchors: Array[Vector2] = []
var attack_sockets: Array[Vector2] = []
var attack_row_scales: Array[float] = []
var attack_source_feet: Array[float] = []
var attack_scale: float = 1.0
var attack_active: bool = false
var attack_age: float = 0.0
var attack_cooldown: float = 0.0
var release_index: int = 0
var attack_direction: Vector2 = Vector2.DOWN
var attack_frame_index: int = 0
var profile: Dictionary = {}
var attacks_started: int = 0
var releases_emitted: int = 0
var upper_rig: Node2D
var attack_sprite: Sprite2D
var waist_height: float = -28.0
var last_release_origin: Vector2 = Vector2.ZERO
var last_release_frame: int = 0
var wizard_rig: Polygon2D
var aim_hold: float = 0.0
var unified_pose: bool = true
var cast_marks: Array = []
var attack_ground:Dictionary={}
var combat_stats: Dictionary = {}
var max_health: float = 100.0
var current_health: float = 100.0
var permanent_levels:Dictionary={}
var run_modifiers:Dictionary={}
var equipment_provider:Callable
var hurt_time:float=0.
var invulnerability:float=0.
var lifesteal_credit:float=3.
var pending_heal_number:float=0.
var heal_number_timer:float=0.
var healing_total:float=0.
var damage_taken_total:float=0.
var dodge_count:int=0
var previous_hurt_flash:float=-1.0
var ranged_rig:Node2D
var release_resolver:Callable
var release_tick_fraction:float=0.
var backpedal_state:bool=false
## World position of whatever last hurt the hero; INF when unknown.
var hurt_source:Vector2=Vector2.INF
var hurt_push:Vector2=Vector2.ZERO
const HURT_TIME:float=.14
var flinch_offset:=Vector2.ZERO
var flinch_angle:float=0.
var flinch_scale:=Vector2.ONE
const MUZZLE_SOCKETS={"gezgin":Vector2(24,-55),"suikastci":Vector2(20,-49),"avci":Vector2(24,-54),"atesci":Vector2(19,-53),"ruh_ustasi":Vector2(22,-54),"golge":Vector2(18,-48),"firtina_ustasi":Vector2(23,-54)}

func _ready() -> void:
 super._ready()
 upper_rig = Node2D.new()
 upper_rig.name = "AimedUpperBody"
 visual_root.add_child(upper_rig)
 attack_sprite = Sprite2D.new()
 attack_sprite.name = "ThrowAndCastPose"
 attack_sprite.centered = false
 attack_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 attack_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var material := ShaderMaterial.new()
 material.shader = preload("res://assets/art/character_cutout.gdshader")
 material.set_shader_parameter("body_part",1)
 attack_sprite.material = material
 upper_rig.add_child(attack_sprite)
 upper_rig.hide()
 wizard_rig = WizardRigScript.new()
 visual_root.add_child(wizard_rig)
 var weapon_motion:=preload("res://scripts/weapon_motion.gd").new()
 add_child(weapon_motion);weapon_motion.setup(self)
 ranged_rig=preload("res://scripts/pose_actor_0084.gd").new()
 visual_root.add_child(ranged_rig);ranged_rig.setup(self)

func configure_attacks(entries: Dictionary) -> void:
 attack_catalog = entries
 load_attack_art()

func set_character(index: int) -> void:
 backpedal_state=false;flinch_offset=Vector2.ZERO;flinch_angle=0.;flinch_scale=Vector2.ONE;hurt_push=Vector2.ZERO
 if is_instance_valid(ranged_rig):ranged_rig.reset()
 cancel_attack()
 attack_cooldown = 0.0
 aim_hold = 0.0
 super.set_character(index)
 if not catalog.is_empty():
  load_attack_art()

func load_attack_art() -> void:
 attack_frames.clear()
 attack_anchors.clear()
 attack_sockets.clear()
 attack_row_scales.clear()
 attack_source_feet.clear()
 if catalog.is_empty(): return
 var id: String = str(catalog[current_index]["id"])
 rebuild_stats(true)
 attack_ground=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/attack_ground_0054.json"))[id]
 waist_height = float(WAIST_HEIGHTS[id])
 attack_sprite.material.set_shader_parameter("clean_cast_matte",id=="atesci")
 if not attack_catalog.has(id): return
 var entry: Dictionary = attack_catalog[id]
 var sheet := Art.texture(str(entry["texture"]))
 var frame_number: int = 0
 for region in entry["regions"]:
  var texture := AtlasTexture.new()
  texture.atlas = sheet
  var height: float = float(region[3])
  attack_source_feet.append(height-3.0)
  if id in ["buyucu","ruh_ustasi"]:
   height = maxf(height,float(entry["anchors"][frame_number][1])+5.0)
   height = minf(height,sheet.get_height()-float(region[1]))
  texture.region = Rect2(region[0],region[1],region[2],height)
  attack_frames.append(texture)
  frame_number += 1
 for anchor in entry["anchors"]:
  attack_anchors.append(Vector2(anchor[0],anchor[1]))
 for socket in entry["socket_release"]:
  attack_sockets.append(Vector2(socket[0],socket[1]))
 for scale_value in entry["row_scales"]:
  attack_row_scales.append(float(scale_value))
 attack_scale = float(entry["scale"])
 if id == "buyucu":
  cast_marks=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/wizard_cast_rig.json"))["frames"]
 else: cast_marks=[]

func try_attack(direction: Vector2) -> bool:
 if not can_auto_attack() or attack_active or attack_cooldown > 0.001 or attack_frames.size() != 12:
  return false
 attack_direction = direction.normalized() if direction.length_squared() > 0.001 else facing_direction
 attack_active = true
 if actual_velocity.length_squared() < 25.0 and movement_input() == Vector2.ZERO:
  super._update_facing(attack_direction * movement_speed)
 attack_age = 0.0
 attack_cooldown = float(profile["cooldown"])
 release_index = 0
 attacks_started += 1
 attack_started.emit()
 show_attack_pose()
 return true

func update_aim(direction: Vector2) -> void:
 if direction.length_squared() > 0.001:
  attack_direction = direction.normalized()
  aim_hold = 0.32
  if movement_input() == Vector2.ZERO and actual_velocity.length_squared() < 25.0:super._update_facing(attack_direction * movement_speed)

func is_wizard() -> bool:
 return str(profile.get("kind","")) == "ice"

func release_automatic_aim() -> void:
 aim_hold = 0.0

func cancel_attack(completed:bool=false) -> void:
 var was_active:bool=attack_active
 attack_active = false
 attack_age = 0.0
 release_index = 0
 if is_instance_valid(upper_rig):
  upper_rig.hide();upper_rig.rotation=0;upper_rig.position=Vector2(0,waist_height)
 if is_instance_valid(wizard_rig): wizard_rig.hide()
 if is_instance_valid(body_sprite):
  body_sprite.show()
  body_sprite.material.set_shader_parameter("body_part",0)
 if was_active and is_instance_valid(ranged_rig) and ranged_rig.has_method("finish_attack"):ranged_rig.finish_attack(completed)

func can_auto_attack() -> bool:
 return not frozen and current_health > 0.0

func interrupt_attack() -> void:
 if attack_active and release_index == 0:
  attack_cooldown = minf(attack_cooldown, 0.10)
 cancel_attack()
 release_automatic_aim()

func _update_facing(motion: Vector2) -> void:
 if movement_input() != Vector2.ZERO or actual_velocity.length_squared() > 25.0 or velocity.length_squared() > 25.0:
  super._update_facing(motion)
 else:
  super._update_facing(attack_direction * movement_speed if attack_active or aim_hold > 0.0 else motion)

func is_backpedaling() -> bool:
 return backpedal_state

func update_backpedal()->void:
 if actual_velocity.length_squared()<=16. or (aim_hold<=0 and not attack_active):
  backpedal_state=false;return
 var alignment:float=actual_velocity.normalized().dot(attack_direction)
 if backpedal_state:
  if alignment>-.35:backpedal_state=false
 elif alignment<-.65:backpedal_state=true

func _physics_process(delta: float) -> void:
 if frozen:
  super._physics_process(delta)
  return
 invulnerability=maxf(0,invulnerability-delta);hurt_time=maxf(0,hurt_time-delta)
 lifesteal_credit=minf(max_health*.025,lifesteal_credit+max_health*.025*delta)
 if current_health>0 and current_health<max_health:heal(float(combat_stats.get("regen",0))*delta)
 heal_number_timer+=delta
 if pending_heal_number>=1. and heal_number_timer>=.18 or pending_heal_number>.05 and heal_number_timer>=1.5:
  combat_feedback.emit("heal",pending_heal_number);pending_heal_number=0.;heal_number_timer=0.
 update_hurt_flash()
 attack_cooldown = maxf(0.0,attack_cooldown-delta)
 aim_hold = maxf(0.0,aim_hold-delta)
 super._physics_process(delta)
 attack_opportunity.emit()
 update_backpedal()
 if is_instance_valid(ranged_rig) and ranged_rig.supported():ranged_rig.advance_motion(delta)
 if not can_auto_attack() and attack_active: interrupt_attack()
 if not attack_active: return
 var previous_age:float=attack_age
 var next_age:float=attack_age+delta
 var times:Array=profile["release_times"]
 # Every release crossed by a slow frame still occurs, at its authored hand pose.
 while release_index<times.size() and next_age+0.00001>=float(times[release_index]):
  attack_age=float(times[release_index])
  release_tick_fraction=clampf((attack_age-previous_age)/maxf(.00001,delta),0.,1.)
  if release_resolver.is_valid():attack_direction=release_resolver.call(release_index,attack_direction)
  if is_instance_valid(ranged_rig) and ranged_rig.supported():ranged_rig.commit_release_view(attack_direction)
  show_attack_pose()
  last_release_frame=attack_frame_index
  last_release_origin=muzzle_position(release_index)
  attack_released.emit(release_index,attack_direction)
  if is_instance_valid(ranged_rig) and ranged_rig.supported():ranged_rig.kick()
  release_index+=1
  releases_emitted+=1
 attack_age=next_age
 if attack_age>=float(profile["duration"]):
  cancel_attack(true)
 else:show_attack_pose()

func show_attack_pose() -> void:
 if attack_frames.is_empty():return
 if is_instance_valid(ranged_rig) and ranged_rig.supported():
  unified_pose=false;ranged_rig.compose();return
 var moving:bool=actual_velocity.length()>5.0 or velocity.length()>5.0 
 var id:String=str(catalog[current_index]["id"])
 unified_pose=moving or id in ["buyucu","ruh_ustasi"]
 wizard_rig.hide()
 body_sprite.material.set_shader_parameter("body_part",0)
 var since_release:float=-1.0
 for release_time in profile["release_times"]:
  if attack_age>=float(release_time):since_release=attack_age-float(release_time)
 var phase:int=0 if attack_age<float(profile["windup"])*.45 else 1
 if since_release>=0:phase=2 if since_release<.085 else 3
 attack_frame_index=facing_row*4+phase
 if unified_pose:
  # A single complete approved walk silhouette; no sliced torso, feet or deformed face.
  upper_rig.hide();body_sprite.show();show_frame(animated_frame if animated_frame>=0 else facing_row*4)
  var windup:float=maxf(.01,float(profile["windup"]))
  var gather:float=sin(minf(1.,attack_age/windup)*PI*.5) if attack_age<windup else 0.
  var recoil:float=exp(-maxf(0,since_release)*18.) if since_release>=0 else 0.
  var press:float=(gather*.006+recoil*.010)*(0.35 if moving else 1.)
  body_sprite.scale*=Vector2(1.+press*.35,1.-press)
  var anchor:Vector2=anchors[animated_frame]
  if body_sprite.flip_h:anchor.x=frames[animated_frame].get_size().x-anchor.x
  body_sprite.position=-anchor*body_sprite.scale
  return
 # At rest a complete authored attack frame replaces the entire body, anchored at the boots.
 body_sprite.hide();upper_rig.position=Vector2.ZERO;upper_rig.rotation=0
 attack_sprite.texture=attack_frames[attack_frame_index]
 attack_sprite.flip_h=body_sprite.flip_h
 attack_sprite.scale=Vector2.ONE*attack_row_scales[facing_row]*pose_scale
 var ground:Array=attack_ground["anchors"][attack_frame_index]
 var anchor:=Vector2(ground[0],ground[1])
 if attack_sprite.flip_h:anchor.x=attack_frames[attack_frame_index].get_size().x-anchor.x
 attack_sprite.position=-anchor*attack_sprite.scale
 attack_sprite.material.set_shader_parameter("body_part",3)
 attack_sprite.material.set_shader_parameter("blend_amount",1.)
 attack_sprite.material.set_shader_parameter("animate_feet",false)
 upper_rig.show()

func muzzle_position(_shot_index:int=0)->Vector2:
 if is_instance_valid(ranged_rig) and ranged_rig.supported():return ranged_rig.muzzle()
 if unified_pose or not attack_active:
  if current_index==1 and not cast_marks.is_empty() and animated_frame>=0:
   var tip:Array=cast_marks[animated_frame]["tip"];var point:=Vector2(tip[0],tip[1])
   if body_sprite.flip_h:point.x=frames[animated_frame].get_size().x-point.x
   return body_sprite.to_global(point)
  var socket:Vector2=MUZZLE_SOCKETS.get(str(catalog[current_index]["id"]),Vector2(20,-54))
  if facing_row==2:socket.x*=(-1. if body_sprite.flip_h else 1.)
  elif facing_row==1:socket=Vector2(-socket.x*.7,socket.y-13)
  else:socket=Vector2(socket.x*.7,socket.y+3)
  return visual_root.to_global(socket)
 var point:Vector2=attack_sockets[facing_row]
 if attack_sprite.flip_h:point.x=attack_frames[facing_row*4+2].get_size().x-point.x
 return attack_sprite.to_global(point)

func rebuild_stats(reset_health:bool=false)->void:
 if catalog.is_empty():return
 var old_max:float=max_health;var old_health:float=current_health
 var combined:Dictionary=run_modifiers.duplicate(true)
 if equipment_provider.is_valid():
  var gear:Dictionary=equipment_provider.call(str(catalog[current_index]["id"]))
  for key in gear:combined[key]=float(combined.get(key,0))+float(gear[key])
 combat_stats=Stats.for_id(str(catalog[current_index]["id"]),permanent_levels,combined)
 profile=combat_stats["profile"];movement_speed=float(combat_stats["move"]);max_health=float(combat_stats["health"])
 current_health=max_health if reset_health else clampf(old_health+maxf(0,max_health-old_max),0,max_health)
 if reset_health:hurt_time=0;invulnerability=0;pending_heal_number=0;lifesteal_credit=max_health*.025
func apply_build(levels:Dictionary,modifiers:Dictionary)->void:
 cancel_attack();permanent_levels=levels.duplicate(true);run_modifiers=modifiers.duplicate(true);rebuild_stats(false)
func take_damage(amount:float,roll:float=-1.)->Dictionary:
 var result={"damage":0.,"dodged":false,"blocked":false}
 if amount<=0 or current_health<=0 or invulnerability>0 or frozen:result["blocked"]=true;return result
 if (randf() if roll<0 else roll)<float(combat_stats.get("dodge",0)):
  result["dodged"]=true;dodge_count+=1;invulnerability=.22;combat_feedback.emit("dodge",0);return result
 var actual:float=minf(amount,current_health);current_health-=actual;damage_taken_total+=actual;hurt_time=HURT_TIME;invulnerability=.3;result["damage"]=actual
 # Flinch away from the blow (or straight down when the source is unknown).
 var away:Vector2=global_position-hurt_source if hurt_source.is_finite() else Vector2.ZERO
 hurt_push=away.normalized() if away.length_squared()>1. else Vector2.DOWN*.5
 hurt_source=Vector2.INF
 combat_feedback.emit("hurt",actual)
 if current_health<=0:cancel_attack();defeated.emit()
 return result
func heal(amount:float)->float:
 if amount<=0 or current_health<=0:return 0.
 var actual:float=minf(amount,max_health-current_health);current_health+=actual;healing_total+=actual;pending_heal_number+=actual;return actual
func leech(actual_damage:float,critical:bool,direct:bool=true,source_stats:Dictionary={})->float:
 if not direct or actual_damage<=0 or current_health<=0:return 0.
 var stats:Dictionary=combat_stats if source_stats.is_empty() else source_stats
 var rate:float=float(stats.get("lifesteal",0))+(float(stats.get("crit_lifesteal",0)) if critical else 0.)
 var actual:float=heal(minf(actual_damage*rate,lifesteal_credit));lifesteal_credit=maxf(0,lifesteal_credit-actual);return actual
func _update_weight(delta:float)->void:
 # The flinch is an overlay: remove last tick's copy before the locomotion pose
 # eases toward its target, so repeated hits never accumulate an offset.
 visual_root.position-=flinch_offset;visual_root.rotation-=flinch_angle;pose_scale/=flinch_scale
 super._update_weight(delta)
 var kick:float=sin(clampf(hurt_time/HURT_TIME,0,1)*PI) if hurt_time>0. else 0.
 flinch_offset=hurt_push*4.*kick+Vector2(0,1.5*kick);flinch_angle=hurt_push.x*.06*kick;flinch_scale=Vector2(1.+.035*kick,1.-.045*kick)
 visual_root.position+=flinch_offset;visual_root.rotation+=flinch_angle;pose_scale*=flinch_scale
func update_hurt_flash()->void:
 var flash:float=clampf(hurt_time/HURT_TIME,0,1)*.5
 if is_equal_approx(previous_hurt_flash,flash):return
 previous_hurt_flash=flash
 for art in [body_sprite,attack_sprite,wizard_rig]:
  if is_instance_valid(art) and art.material is ShaderMaterial:art.material.set_shader_parameter("hurt_flash",flash)

func can_shoot_stationary() -> bool:
 return can_auto_attack()
