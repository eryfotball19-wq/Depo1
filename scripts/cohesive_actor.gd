extends Node2D
## One complete painted silhouette. Never joins an attack torso to another atlas's legs.
## Input/ballistics remain fixed-step; only the presentation waits for a stable view.
const Facing = preload("res://scripts/facing_view.gd")
const Spring = preload("res://scripts/motion_spring.gd")
const RECOIL = {"arrow":0.65,"bolt":1.25,"ice":0.55,"fire":0.9,"soul":0.45,"lightning":0.8,"dagger":0.65,"star":0.65}
var hero:CharacterBody2D
var surface:Polygon2D
var skin:ShaderMaterial
var active:bool=false
var aim_row:int=0
var aim_mirrored:bool=false
var display_heading:float=PI*.5
var heading_primed:bool=false
var pending_view:int=-1
var pending_time:float=0.
var view_changes:int=0
var view_age:float=1.
var phase:int=0
var bound_frame:String=""
var physics_muzzle:=Vector2.ZERO
var recoil:float=0.
var recoil_previous:float=0.
var recoil_velocity:float=0.
var anticipation_current:float=0.
var anticipation_previous:float=0.
var draw_velocity:float=0.
var gait_previous:float=0.
var gait_current:float=0.
var energy_previous:float=0.
var energy_current:float=0.
var attack_surface:bool=false
var anchor:=Vector2.ZERO
var art_scale:float=1.
var frame_size:=Vector2.ZERO
var socket_local:=Vector2.ZERO
var compose_count:int=0
var release_pose:bool=false

func setup(player:CharacterBody2D)->void:
 hero=player;name="CohesivePaintedActor";process_physics_priority=1
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 skin=ShaderMaterial.new();skin.shader=preload("res://assets/combat/cohesive_actor.gdshader")
 surface=Polygon2D.new();surface.material=skin
 surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 add_child(surface);hide()

func supported()->bool:
 return not hero.catalog.is_empty() and hero.attack_frames.size()==12

func reset()->void:
 active=false;heading_primed=false;pending_view=-1;pending_time=0.;view_changes=0
 view_age=1.;bound_frame="";recoil=0.;recoil_previous=0.;recoil_velocity=0.
 anticipation_current=0.;anticipation_previous=0.;draw_velocity=0.;release_pose=false
 gait_current=0.;gait_previous=0.;energy_current=0.;energy_previous=0.;hide()

func desired_direction()->Vector2:
 if hero.attack_active or hero.aim_hold>0.:return hero.attack_direction
 return hero.actual_velocity.normalized() if hero.actual_velocity.length_squared()>16. else hero.facing_direction

func advance_motion(delta:float)->void:
 if not supported() or hero.frozen:return
 var desired:Vector2=desired_direction()
 if not heading_primed:
  var first:Dictionary=Facing.choose(desired,hero.facing_row,hero.body_sprite.flip_h)
  aim_row=int(first.row);aim_mirrored=bool(first.mirrored);display_heading=desired.angle();heading_primed=true
 # Classify the requested vector, not a spring travelling through unrelated north/south views.
 var candidate:Dictionary=Facing.choose(desired,aim_row,aim_mirrored)
 var key:int=int(candidate.row)*2+int(candidate.mirrored)
 if key!=aim_row*2+int(aim_mirrored):
  if pending_view!=key:pending_view=key;pending_time=0.
  pending_time+=delta
  if pending_time>=.05:
   aim_row=int(candidate.row);aim_mirrored=bool(candidate.mirrored)
   pending_view=-1;pending_time=0.;view_changes+=1;view_age=0.
 else:pending_view=-1;pending_time=0.
 view_age+=delta
 display_heading=desired.angle()
 recoil_previous=recoil;anticipation_previous=anticipation_current
 gait_previous=gait_current;gait_current=hero.gait_phase
 energy_previous=energy_current;energy_current=hero.gait_energy
 var goal:float=0.
 if hero.attack_active:
  var previous:float=0.
  for time in hero.profile.release_times:
   if hero.attack_age<float(time):
    goal=smoothstep(previous,maxf(previous+.01,float(time)),hero.attack_age);break
   previous=float(time)
 var spring:Vector2=Spring.scalar(anticipation_current,draw_velocity,goal,32.,delta)
 anticipation_current=clampf(spring.x,0.,1.);draw_velocity=spring.y
 spring=Spring.scalar(recoil,recoil_velocity,0.,25.,delta)
 recoil=maxf(0.,spring.x);recoil_velocity=spring.y

func commit_release_view(_direction:Vector2)->void:
 # Keep the committed view: a release must not insert a one-frame cardinal turn.
 release_pose=true

func kick()->void:
 recoil_velocity+=float(RECOIL.get(hero.profile.kind,.65))*60.

func attack_phase()->int:
 if release_pose:return 2
 var age:float=hero.attack_age
 var last:float=-1.
 for time in hero.profile.release_times:
  if age>=float(time):last=float(time)
 if last>=0.:
  # A second arbalet/knife release gets its own recover/load/strike sequence.
  for time in hero.profile.release_times:
   if float(time)>age and float(time)-age<.07:return 1
  return 2 if age-last<.065 else 3
 return 0 if age<float(hero.profile.windup)*.30 else 1

func _physics_process(_delta:float)->void:
 if supported():compose()
 elif active:reset()

func compose()->void:
 if not supported() or hero.frozen and active:return
 active=hero.current_health>0.;visible=active
 if not active:hero.body_sprite.show();return
 if not heading_primed:advance_motion(0.)
 compose_count+=1
 hero.body_sprite.hide();hero.upper_rig.hide();hero.wizard_rig.hide()
 attack_surface=hero.attack_active
 phase=attack_phase() if attack_surface else 0
 var moving:bool=hero.gait_energy>.12 and hero.rest_time<.14
 var frame:int=aim_row*4+phase if attack_surface else aim_row*4+(hero.WALK_FRAMES[mini(3,int(hero.visible_gait_phase()*4.))] if moving else 0)
 hero.attack_frame_index=aim_row*4+phase
 var atlas:AtlasTexture=hero.attack_frames[frame] if attack_surface else hero.frames[frame]
 var a:Vector2
 if attack_surface:
  var ground:Array=hero.attack_ground.anchors[frame];a=Vector2(ground[0],ground[1]);art_scale=hero.attack_row_scales[aim_row]
 else:a=hero.anchors[frame];art_scale=hero.visual_scale
 anchor=a;frame_size=atlas.region.size
 var key:String=str(hero.current_index)+":"+str(attack_surface)+":"+str(frame)+":"+str(aim_mirrored)
 if key!=bound_frame:
  bound_frame=key;build_surface(atlas)
 var point:Vector2=hero.attack_sockets[aim_row]
 # Release socket is authored in frame 2, and must use that frame's own ground anchor.
 var ground:Array=hero.attack_ground.anchors[aim_row*4+2]
 socket_local=(point-Vector2(ground[0],ground[1]))*hero.attack_row_scales[aim_row]
 if aim_mirrored:socket_local.x=-socket_local.x
 # Outside a release use a stable socket for the charge cue; physics queries are pure.
 var pose:Transform2D=hero.motion_pose_current
 pose.origin+=hero.global_position
 physics_muzzle=pose*body_transform(recoil,anticipation_current)*socket_local
 skin.set_shader_parameter("clean_cast_matte",attack_surface and str(hero.catalog[hero.current_index].id)=="atesci")
 skin.set_shader_parameter("hurt_flash",clampf(hero.hurt_time/.14,0.,1.)*.5)
 skin.set_shader_parameter("attack_walk",attack_surface)
 skin.set_shader_parameter("movement_direction",hero.actual_velocity.normalized())
 release_pose=false

func build_surface(atlas:AtlasTexture)->void:
 # A connected grid over the ENTIRE painted body: no duplicated belt, cut legs or missing pelvis.
 var vertices:=PackedVector2Array();var uv:=PackedVector2Array();var cells:Array[PackedInt32Array]=[]
 var left:float=-anchor.x*art_scale;var right:float=(atlas.region.size.x-anchor.x)*art_scale
 var top:float=-anchor.y*art_scale;var bottom:float=(atlas.region.size.y-anchor.y)*art_scale
 var columns:Array[float]=[left,clampf(-20.,left,right),clampf(-8.,left,right),clampf(0.,left,right),clampf(8.,left,right),clampf(20.,left,right),right]
 var rows:Array[float]=[top,top*.5,-28.,-20.,-12.,-4.,0.,bottom]
 rows.sort()
 var C:int=columns.size();var R:int=rows.size()
 for y in R:
  for x in C:
   var p:=Vector2(columns[x],rows[y])
   var pixel:Vector2=p/art_scale+anchor
   if aim_mirrored:p.x=-p.x
   vertices.append(p);uv.append(atlas.region.position+pixel)
 for y in R-1:
  for x in C-1:
   var i:int=y*C+x;cells.append(PackedInt32Array([i,i+1,i+C+1,i+C]))
 surface.texture=atlas.atlas;surface.uv=uv;surface.polygon=vertices;surface.polygons=cells

func body_transform(kick_amount:float,draw_amount:float)->Transform2D:
 # Rigid whole-body weight transfer keeps the hand, arm, shoulder and weapon together.
 var direction:Vector2=Vector2.RIGHT.rotated(display_heading)
 var lean:float=(kick_amount*.012-draw_amount*.005)*(-1. if aim_mirrored else 1.)
 var belt:=Vector2(0.,hero.waist_height)
 var shift:Vector2=-direction*minf(1.4,kick_amount*.55+draw_amount*.35)
 return Transform2D(lean,belt-belt.rotated(lean)+shift)

func _process(_delta:float)->void:
 if not active or hero.frozen:return
 render_at(hero.presentation_fraction)

func render_at(f:float)->void:
 surface.transform=body_transform(lerpf(recoil_previous,recoil,f),lerpf(anticipation_previous,anticipation_current,f))
 var step:float=gait_previous+wrapf(gait_current-gait_previous,-.5,.5)*f
 skin.set_shader_parameter("gait",step)
 skin.set_shader_parameter("energy",lerpf(energy_previous,energy_current,f))

func muzzle()->Vector2:
 return physics_muzzle if active else hero.global_position+Vector2(0,-50)

func render_muzzle()->Vector2:
 return surface.to_global(socket_local) if active else hero.visual_root.global_position+Vector2(0,-50)
