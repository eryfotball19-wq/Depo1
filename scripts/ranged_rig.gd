extends Node2D
## Legacy 0.0.8.2 rig, retained for historical references; not instantiated in 0.0.8.3.
const Spring=preload("res://scripts/motion_spring.gd")
const Facing=preload("res://scripts/facing_view.gd")
const KICK={"arrow":90.,"bolt":145.,"ice":70.,"fire":100.,"soul":70.,"lightning":110.,"dagger":100.,"star":100.}
var upper_mesh:Polygon2D
var upper_vertices:=PackedVector2Array()
var upper_anchor_cached:=Vector2.ZERO
var upper_transform_previous:=Transform2D.IDENTITY
var upper_transform_current:=Transform2D.IDENTITY
var recoil_previous:float=0.
var anticipation_previous:float=0.
var anticipation_current:float=0.
var draw_velocity:float=0.
var physics_muzzle:=Vector2.ZERO
var compose_count:int=0
var hero:CharacterBody2D
var upper:Sprite2D
var lower:Sprite2D
var previous_upper:Sprite2D
var aim_row:int=0
var aim_mirrored:bool=false
var recoil:float=0.
var recoil_velocity:float=0.
var phase:int=0
var lower_frame:int=0
var locomotion_row:int=0
var locomotion_mirrored:bool=false
var active:bool=false
var last_upper:int=-1
var last_lower:int=-1
var use_procedural_legs:bool=true
var leg_motion:Node2D
var rig_definitions:Dictionary={}
var turn_angle:float=0.
var turn_velocity:float=0.
var turn_view:int=-1
var display_heading:float=0.
var heading_velocity:float=0.
var movement_heading:float=0.
var movement_heading_velocity:float=0.
var heading_primed:bool=false
var blend_age:float=1.
var blend_duration:float=.055
var last_mirror:bool=false
var last_release_correction:float=0.
var suppress_blend:bool=false
func make_sprite()->Sprite2D:
 var sprite:=Sprite2D.new();sprite.centered=false
 sprite.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var material:=ShaderMaterial.new();material.shader=preload("res://assets/combat/ranged_layers.gdshader");sprite.material=material
 return sprite
func setup(player:CharacterBody2D)->void:
 hero=player;name="RangedCombatRig";process_physics_priority=1
 rig_definitions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/leg_rig_0081.json"))
 lower=make_sprite();add_child(lower)
 previous_upper=make_sprite();(previous_upper.material as ShaderMaterial).set_shader_parameter("upper_layer",true);(previous_upper.material as ShaderMaterial).set_shader_parameter("previous_pose",true);add_child(previous_upper);previous_upper.hide()
 upper=make_sprite();(upper.material as ShaderMaterial).set_shader_parameter("upper_layer",true);add_child(upper)
 upper_mesh=Polygon2D.new();upper_mesh.material=upper.material;upper_mesh.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;upper.add_child(upper_mesh)
 leg_motion=preload("res://scripts/procedural_legs.gd").new();add_child(leg_motion);move_child(leg_motion,0);leg_motion.setup(hero,self)
 hide()
func supported()->bool:
 return not hero.catalog.is_empty() and rig_definitions.has(str(hero.catalog[hero.current_index]["id"])) and hero.attack_frames.size()==12
func reset()->void:
 if is_instance_valid(leg_motion):leg_motion.reset()
 recoil=0.;recoil_previous=0.;anticipation_current=0.;anticipation_previous=0.;draw_velocity=0.;recoil_velocity=0.;physics_muzzle=Vector2.ZERO;turn_angle=0.;turn_velocity=0.;turn_view=-1;active=false;last_upper=-1;last_lower=-1;heading_primed=false;heading_velocity=0.;movement_heading_velocity=0.;blend_age=1.;suppress_blend=false
 previous_upper.hide();upper.self_modulate=Color.WHITE;hide()
func desired_direction()->Vector2:
 if hero.attack_active or hero.aim_hold>0.:return hero.attack_direction
 return hero.actual_velocity.normalized() if hero.actual_velocity.length_squared()>16. else hero.facing_direction
func initialize_heading()->void:
 display_heading=desired_direction().angle()
 movement_heading=hero.actual_velocity.angle() if hero.actual_velocity.length_squared()>16. else display_heading
 heading_primed=true
func release_remaining()->float:
 if not hero.attack_active:return 1.
 for time in hero.profile["release_times"]:
  if float(time)>hero.attack_age+.00001:return float(time)-hero.attack_age
 return 1.
func advance_motion(delta:float)->void:
 if not supported() or hero.frozen:return
 if not heading_primed:initialize_heading()
 recoil_previous=recoil
 upper_transform_previous=upper_transform_current
 anticipation_previous=anticipation_current
 blend_age+=delta
 var draw_goal:float=0.
 if hero.attack_active:
  var last_release:float=0.
  for release in hero.profile["release_times"]:
   if hero.attack_age<float(release):
    var draw_start:float=maxf(last_release+.025,float(release)-float(hero.profile["windup"])) if last_release>0. else 0.
    draw_goal=smoothstep(draw_start,maxf(draw_start+.01,float(release)),hero.attack_age);break
   last_release=float(release)
 var draw_next:Vector2=Spring.scalar(anticipation_current,draw_velocity,draw_goal,38.,delta)
 anticipation_current=clampf(draw_next.x,0.,1.);draw_velocity=draw_next.y
 var remaining:float=release_remaining()
 var omega:float=maxf(27.,6./maxf(.020,remaining+.01)) if hero.attack_active else 27.
 var next:Vector2=Spring.heading(display_heading,heading_velocity,desired_direction().angle(),omega,60. if hero.attack_active else 28.,delta)
 display_heading=next.x;heading_velocity=next.y
 var movement_target:float=hero.actual_velocity.angle() if hero.actual_velocity.length_squared()>16. and not hero.is_backpedaling() else display_heading
 next=Spring.heading(movement_heading,movement_heading_velocity,movement_target,27.,28.,delta)
 movement_heading=next.x;movement_heading_velocity=next.y
 var turn_target:float=clampf(-heading_velocity*.0028,-.05,.05)
 turn_angle=lerpf(turn_angle,turn_target,1.-exp(-22.*delta))
 next=Spring.scalar(recoil,recoil_velocity,0.,22.,delta);recoil=clampf(next.x,0.,3.5);recoil_velocity=next.y
func commit_release_view(direction:Vector2)->void:
 last_release_correction=absf(wrapf(direction.angle()-display_heading,-PI,PI))
 display_heading=direction.angle();heading_velocity=0.;blend_age=1.;previous_upper.hide();suppress_blend=true
func kick()->void:recoil_velocity+=float(KICK.get(hero.profile["kind"],90.))
func _physics_process(_delta:float)->void:
 if not supported():
  if active:reset()
  return
 compose()
func select_view()->void:
 if not heading_primed:initialize_heading()
 var view:Dictionary=Facing.choose(Vector2.RIGHT.rotated(display_heading),aim_row,aim_mirrored)
 aim_row=int(view["row"]);aim_mirrored=bool(view["mirrored"])
func compose()->void:
 if not supported() or hero.frozen and active:return
 active=hero.current_health>0;visible=active
 if not active:hero.body_sprite.show();return
 compose_count+=1
 select_view();hero.body_sprite.hide();hero.upper_rig.hide();hero.wizard_rig.hide()
 var moving:bool=hero.actual_velocity.length_squared()>16. or hero.rest_time<.14 and hero.gait_energy>.12
 # A single painted pelvis view follows the chest. World-space foot contacts
 # still follow movement, allowing backsteps/strafe without twisting the waist
 # into an unrelated cardinal sprite.
 locomotion_row=aim_row;locomotion_mirrored=aim_mirrored
 var stride:int=hero.WALK_FRAMES[mini(3,int(hero.visible_gait_phase()*4.))] if moving else 0
 lower_frame=locomotion_row*4+stride
 phase=1 if hero.aim_hold>0 else 0
 var since_release:float=-1.
 if hero.attack_active:
  phase=0 if hero.attack_age<float(hero.profile["windup"])*.45 else 1
  for release_time in hero.profile["release_times"]:
   if hero.attack_age>=float(release_time):since_release=hero.attack_age-float(release_time);phase=2 if since_release<.085 else 3
 var upper_frame:int=aim_row*4+phase
 if (upper_frame!=last_upper or aim_mirrored!=last_mirror) and last_upper>=0:
  blend_age=1.;previous_upper.hide()
 suppress_blend=false;last_mirror=aim_mirrored
 hero.attack_frame_index=upper_frame
 if upper_frame!=last_upper:upper.texture=hero.attack_frames[upper_frame];last_upper=upper_frame
 if lower_frame!=last_lower:lower.texture=hero.frames[lower_frame];last_lower=lower_frame
 upper.flip_h=aim_mirrored;lower.flip_h=locomotion_mirrored
 var ground:Array=hero.attack_ground["anchors"][upper_frame]
 var upper_anchor:=Vector2(ground[0],ground[1]);var lower_anchor:Vector2=hero.anchors[lower_frame]
 if aim_mirrored:upper_anchor.x=hero.attack_frames[upper_frame].get_size().x-upper_anchor.x
 if locomotion_mirrored:lower_anchor.x=hero.frames[lower_frame].get_size().x-lower_anchor.x
 upper.scale=Vector2.ONE*hero.attack_row_scales[aim_row]*hero.pose_scale;lower.scale=Vector2.ONE*hero.visual_scale*hero.pose_scale
 var belt:Vector2=Vector2(0,float(rig_definitions[str(hero.catalog[hero.current_index]["id"])]["seam"]))*hero.pose_scale
 var grip_roll:float=(anticipation_current*.009-recoil*.008)*(1. if not aim_mirrored else -1.)
 upper.rotation=turn_angle+grip_roll
 upper.position=belt+(-upper_anchor*upper.scale-belt).rotated(upper.rotation)
 upper_transform_current=upper.transform
 upper_anchor_cached=upper_anchor
 lower.position=-lower_anchor*lower.scale;lower.visible=not use_procedural_legs
 var keep:=Vector4(1000,1000,1001,1001);var old_cut:=Vector4(1000,1000,1001,1001)
 if hero.profile["kind"]=="arrow":
  keep=Vector4(-60,-35,-28,-18) if aim_row==1 else Vector4(29 if aim_row==0 else 35,-35,65,-7)
  old_cut=[Vector4(17,-35,65,-3),Vector4(-65,-35,-17,-5),Vector4(18,-35,65,-10)][locomotion_row]
 elif locomotion_row==0:old_cut=Vector4(18,-35,65,-17)
 if aim_mirrored:keep=Vector4(-keep.z,keep.y,-keep.x,keep.w)
 if locomotion_mirrored:old_cut=Vector4(-old_cut.z,old_cut.y,-old_cut.x,old_cut.w)
 var spec:Dictionary=rig_definitions[str(hero.catalog[hero.current_index]["id"])]
 for sprite in [upper,lower]:
  var material:ShaderMaterial=sprite.material
  material.set_shader_parameter("ground_anchor",upper_anchor if sprite==upper else lower_anchor);material.set_shader_parameter("art_scale",sprite.scale)
  material.set_shader_parameter("seam",float(spec["seam"]));material.set_shader_parameter("hem_width",float(spec.get("hem_width",1000)));material.set_shader_parameter("hem_bottom",float(spec.get("hem_bottom",-1000)))
  material.set_shader_parameter("clean_cast_matte",str(hero.catalog[hero.current_index]["id"])=="atesci" and sprite==upper);material.set_shader_parameter("leg_width",27. if locomotion_row!=2 else 29.)
  material.set_shader_parameter("weapon_keep",keep);material.set_shader_parameter("old_weapon_cut",old_cut);material.set_shader_parameter("hurt_flash",clampf(hero.hurt_time/.14,0,1)*.5)
 (upper.material as ShaderMaterial).set_shader_parameter("pose_blend",1.)
 upper.self_modulate.a=0.;previous_upper.hide()
 build_upper_mesh()
 deform_upper(recoil,anticipation_current)
 physics_muzzle=upper.to_global(deform_point(socket_point(),recoil,anticipation_current))
func build_upper_mesh()->void:
 var atlas:AtlasTexture=upper.texture
 (upper.material as ShaderMaterial).set_shader_parameter("mesh_mirrored",aim_mirrored)
 if upper_mesh.texture==atlas.atlas and upper_mesh.get_meta("frame",-1)==last_upper and upper_mesh.get_meta("mirror",false)==aim_mirrored:return
 upper_mesh.set_meta("mirror",aim_mirrored)
 upper_transform_previous=upper_transform_current
 (upper.material as ShaderMaterial).set_shader_parameter("mesh_mirrored",aim_mirrored)
 (upper.material as ShaderMaterial).set_shader_parameter("frame_width",atlas.region.size.x)
 (upper.material as ShaderMaterial).set_shader_parameter("mesh_surface",true)
 (upper.material as ShaderMaterial).set_shader_parameter("atlas_size",atlas.atlas.get_size())
 (upper.material as ShaderMaterial).set_shader_parameter("region_origin",atlas.region.position)
 upper_mesh.texture=atlas.atlas;upper_mesh.set_meta("frame",last_upper)
 upper_vertices=PackedVector2Array();var uv:=PackedVector2Array();var quads:Array=[]
 for y in 17:
  for x in 3:
   var point:=Vector2(float(x)*.5*atlas.region.size.x,float(y)/16.*atlas.region.size.y)
   upper_vertices.append(point);uv.append(atlas.region.position+point)
 for y in 16:
  for x in 2:
   var n:int=y*3+x;quads.append(PackedInt32Array([n,n+1,n+4,n+3]))
 upper_mesh.uv=uv;upper_mesh.polygon=upper_vertices;upper_mesh.polygons=quads
func socket_point()->Vector2:
 var point:Vector2=hero.attack_sockets[aim_row]
 if aim_mirrored:point.x=hero.attack_frames[aim_row*4+2].get_size().x-point.x
 return point
func deform_point(point:Vector2,kick_amount:float,draw_amount:float)->Vector2:
 # Pin all vertices at the belt. The chest/hand motion grows above it, instead
 # of translating the entire cutout away from the hips on every release.
 var original:Vector2=point
 var world_point:Vector2=(original-upper_anchor_cached)*upper.scale
 var seam:float=float(rig_definitions[str(hero.catalog[hero.current_index]["id"])]["seam"])
 var weight:float=1.-smoothstep(seam-28.,seam,world_point.y)
 var pull:float=draw_amount*(3.0 if hero.profile["kind"] in ["arrow","bolt"] else 3.8)
 var direction:Vector2=Vector2.RIGHT.rotated(display_heading-hero.motion_pose_current.get_rotation()-upper.rotation)
 var delta:Vector2=-direction*(kick_amount+pull)*weight
 return original+delta/upper.scale
func deform_upper(kick_amount:float,draw_amount:float)->void:
 var points:=PackedVector2Array()
 for source in upper_vertices:
  # Sprite flip is not inherited by Polygon2D. Mirror around the same atlas
  # anchor while preserving original UVs and source-space shader masking.
  var input:Vector2=source
  if aim_mirrored:input.x=upper.texture.get_size().x-input.x
  var point:Vector2=deform_point(input,kick_amount,draw_amount)
  points.append(point)
 upper_mesh.polygon=points
func _process(_delta:float)->void:
 if not active or hero.frozen:return
 var f:float=Engine.get_physics_interpolation_fraction() if ProjectSettings.get_setting("physics/common/physics_interpolation",false) else 1.
 render_at(f)
func render_at(f:float)->void:
 upper.transform=upper_transform_previous.interpolate_with(upper_transform_current,f)
 deform_upper(lerpf(recoil_previous,recoil,f),lerpf(anticipation_previous,anticipation_current,f))
func muzzle()->Vector2:
 # Pure physics query: aiming and drawing must never compose or reset poses.
 return physics_muzzle if active else hero.global_position+Vector2(0,-50)
func render_muzzle()->Vector2:
 if not active:return hero.visual_root.global_position+Vector2(0,-50)
 var f:float=1. if hero.frozen else Engine.get_physics_interpolation_fraction()
 return upper.to_global(deform_point(socket_point(),lerpf(recoil_previous,recoil,f),lerpf(anticipation_previous,anticipation_current,f)))
