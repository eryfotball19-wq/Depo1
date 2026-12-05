extends Node2D
## Authored whole-body poses, registered once and interpolated with bidirectional motion fields.
## No separate torso/hip images; no runtime optical-flow computation or CPU mesh deformation.
const Art=preload("res://scripts/project_art.gd")
const Facing=preload("res://scripts/facing_view.gd")
const Spring=preload("res://scripts/motion_spring.gd")
const AttackClock=preload("res://scripts/attack_pose_clock.gd")
const Stride=preload("res://scripts/locomotion_stride.gd")
const KICK={"arrow":.7,"bolt":1.1,"ice":.45,"fire":.8,"soul":.4,"lightning":.7,"dagger":.6,"star":.6}
static var index:Dictionary={}
var hero:CharacterBody2D
var surface:Sprite2D
var pose_root:Node2D
var material_pose:ShaderMaterial
var active:bool=false
var aim_row:int=0
var aim_mirrored:bool=false
var display_heading:float=PI*.5
var heading_primed:bool=false
var view_changes:int=0
var pending_view:int=-1
var pending_age:float=0.
var turn_age:float=1.
var turn_previous:float=1.
var next_row:int=0
var next_mirror:bool=false
var turn_committed:bool=true
var previous_attack:bool=false
var attack_source:String="w0"
var settle_source:String="w0"
var settle_age:float=1.
var settle_previous:float=1.
var was_moving:bool=false
var gait_previous:float=0.
var gait_current:float=0.
var energy_previous:float=0.
var energy_current:float=0.
var recoil:float=0.
var recoil_previous:float=0.
var recoil_velocity:float=0.
var anticipation_current:float=0.
var anticipation_previous:float=0.
var draw_velocity:float=0.
var compose_count:int=0
var bound_character:String=""
var current_row:Dictionary={}
var frame_cache:Dictionary={}
var flow_cache:Dictionary={}
var flow_order:Array[String]=[]
var neutral_flow:Texture2D
var physical_muzzle:=Vector2.ZERO
var shot_direction:=Vector2.RIGHT
var visual_socket:=Vector2.ZERO
var rendered_pair:Dictionary={}
var last_frame_key:String=""
var attack_clock=AttackClock.new()
var release_view_committed:bool=false
var release_target_id:int=-1
var release_target_serial:int=-1
var exit_walk_weight:float=1.
var exit_walk_previous:float=1.
var runtime_texture_loads:int=0
var pose_mipmap_builds:int=0
var pose_mipmap_bytes:int=0
var pose_mipmap_failures:int=0
var preparation_ms:float=0.
var stride_previous:float=0.
var stride_current:float=0.
var stride_direction_previous:=Vector2.RIGHT
var stride_direction_current:=Vector2.RIGHT
var whole_surface:Sprite2D
var whole_material:ShaderMaterial
var whole_sheet:Dictionary={}
var whole_frames:Array[Texture2D]=[]
var whole_frame_index:int=-1
var gait_presented:Dictionary={}
var whole_set=preload("res://scripts/whole_paint_set_0094.gd").new()
var whole_action:String="held"
var visual_aim:=Vector2.ZERO
var visual_aim_frame:int=-1

func hold_visual_aim(direction:Vector2)->void:
 # Body orientation always uses the same chest-to-target bearing. Ballistic
 # interception from the hand must not select a different body view at windup.
 if direction.length_squared()>.001:
  visual_aim=direction.normalized();visual_aim_frame=Engine.get_physics_frames()

func setup(player:CharacterBody2D)->void:
 hero=player;name="RegisteredPoseActor";process_physics_priority=1
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 if index.is_empty() and FileAccess.file_exists("res://assets/motion_0087/index.json"):
  index=JSON.parse_string(FileAccess.get_file_as_string("res://assets/motion_0087/index.json"))
 material_pose=ShaderMaterial.new();material_pose.shader=preload("res://assets/combat/pose_blend_0090.gdshader")
 pose_root=Node2D.new();add_child(pose_root)
 surface=Sprite2D.new();surface.centered=false;surface.material=material_pose
 surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 surface.position=Vector2(-85,-145);surface.scale=Vector2.ONE*(170./256.)
 pose_root.add_child(surface)
 var bytes:=PackedByteArray([128,128]);var image:=Image.create_from_data(1,1,false,Image.FORMAT_RG8,bytes)
 neutral_flow=ImageTexture.create_from_image(image)
 hide()

func supported()->bool:
 return not hero.catalog.is_empty() and index.get("characters",{}).has(str(hero.catalog[hero.current_index].id))

func reset()->void:
 visual_aim=Vector2.ZERO;visual_aim_frame=-1
 active=false;heading_primed=false;previous_attack=false;pending_view=-1;pending_age=0.
 turn_age=1.;turn_previous=1.;turn_committed=true;settle_age=1.;settle_previous=1.
 recoil=0.;recoil_previous=0.;recoil_velocity=0.;anticipation_current=0.;anticipation_previous=0.;draw_velocity=0.
 was_moving=false;gait_previous=0.;gait_current=0.;energy_previous=0.;energy_current=0.
 attack_clock.reset();release_view_committed=false;exit_walk_weight=1.;exit_walk_previous=1.
 stride_previous=0.;stride_current=0.;stride_direction_previous=Vector2.RIGHT;stride_direction_current=Vector2.RIGHT
 last_frame_key="";hide()

func desired_direction()->Vector2:
 if hero.attack_active or hero.aim_hold>0.:
  return visual_aim if visual_aim.length_squared()>.001 and Engine.get_physics_frames()-visual_aim_frame<=1 else hero.attack_direction
 return hero.actual_velocity.normalized() if hero.actual_velocity.length_squared()>16. else hero.facing_direction

func load_row()->void:
 var id:String=str(hero.catalog[hero.current_index].id)
 if id!=bound_character:
  frame_cache.clear();flow_cache.clear();flow_order.clear();bound_character=id;last_frame_key=""
  attack_clock=preload("res://scripts/archer_pose_clock_0093.gd").new() if id=="gezgin" else AttackClock.new()
 current_row=index.characters[id].rows[aim_row]
 if id=="gezgin" and not whole_set.views.is_empty():
  whole_sheet=whole_set.get_view(aim_row);whole_frames=whole_set.get_frames(aim_row)

func advance_motion(delta:float)->void:
 if not supported() or hero.frozen:return
 var desired:Vector2=desired_direction()
 if not heading_primed:
  var view:Dictionary=Facing.choose(desired,hero.facing_row,hero.body_sprite.flip_h)
  aim_row=int(view.row);aim_mirrored=bool(view.mirrored);heading_primed=true;load_row()
 if not attack_clock.engaged or attack_clock.leaving:display_heading=desired.angle()
 turn_previous=turn_age;turn_age+=delta
 var candidate:Dictionary=Facing.choose(desired,aim_row,aim_mirrored)
 var key:int=int(candidate.row)*2+int(candidate.mirrored)
 # Commit only the latest stable direction. The previous delayed turn could
 # commit a stale direction after input had already reversed again.
 if attack_clock.engaged and not attack_clock.leaving:
  pending_view=-1;pending_age=0.
 elif key!=aim_row*2+int(aim_mirrored):
  if key!=pending_view:pending_view=key;pending_age=0.
  pending_age+=delta
  if pending_age>=.033:
   aim_row=int(candidate.row);aim_mirrored=bool(candidate.mirrored)
   turn_age=0.;turn_previous=0.;view_changes+=1;pending_view=-1;pending_age=0.;load_row()
 else:pending_view=-1;pending_age=0.
 recoil_previous=recoil;anticipation_previous=anticipation_current
 gait_previous=gait_current
 if bound_character=="gezgin":
  if delta<=0.:pass
  elif hero.last_step_distance>.025:
   var travel_sign:float=-1. if hero.is_backpedaling() else 1.
   gait_current=fposmod(gait_current+hero.last_step_distance/hero.stride_length*travel_sign,1.)
  else:
   var contact_phase:float=roundf(gait_current*2.)*.5
   gait_current=lerpf(gait_current,contact_phase,1.-exp(-22.*delta))
   if absf(gait_current-contact_phase)<.001:gait_current=contact_phase
 else:gait_current=hero.gait_phase
 # This is a start/stop envelope, not joystick strength. A light stick input
 # must retain the authored stride rather than glide with almost frozen feet.
 energy_previous=energy_current
 var walking:bool=hero.last_step_distance>.025 and hero.actual_velocity.length_squared()>16.
 energy_current=lerpf(energy_current,1. if walking else 0.,1.-exp(-18.*delta))
 settle_previous=settle_age;settle_age+=delta
 var moving:bool=hero.last_step_distance>.025
 was_moving=moving
 if hero.attack_active and attack_clock.attack_id!=hero.attacks_started:
  begin_attack()
 attack_clock.advance(delta)
 if attack_clock.engaged and not hero.attack_active and hero.aim_hold<=0. and not attack_clock.leaving:
  attack_clock.stop(dominant_displayed())
 exit_walk_previous=exit_walk_weight
 if attack_clock.leaving and attack_clock.exit_age>=AttackClock.EXIT_IDLE:
  attack_clock.reset();exit_walk_weight=0.;exit_walk_previous=0.
 exit_walk_weight=move_toward(exit_walk_weight,1.,delta/.12)
 # Never restart the legs at a volley boundary. Smooth only presentation;
 # joystick response and the actual displacement stay unchanged.
 stride_previous=stride_current;stride_direction_previous=stride_direction_current
 var stride_active:bool=attack_clock.engaged and (not attack_clock.leaving or attack_clock.exit_age<AttackClock.EXIT_READY)
 stride_current=move_toward(stride_current,1. if stride_active else 0.,delta/.10)
 if hero.actual_velocity.length_squared()>16.:
  stride_direction_current=stride_direction_current.lerp(hero.actual_velocity.normalized(),1.-exp(-22.*delta))
 previous_attack=hero.attack_active
 var goal:float=0.
 if hero.attack_active:
  var release:float=float(hero.profile.release_times[0])
  goal=smoothstep(0.,maxf(.01,release),hero.attack_age) if hero.attack_age<release else 0.
 var next:Vector2=Spring.scalar(anticipation_current,draw_velocity,goal,30.,delta)
 anticipation_current=clampf(next.x,0.,1.);draw_velocity=next.y
 next=Spring.scalar(recoil,recoil_velocity,0.,25.,delta);recoil=maxf(0.,next.x);recoil_velocity=next.y

func walk_dominant(gait:float)->String:
 var state:Dictionary=walk_pair(gait,energy_current)
 return state.a if float(state.t)<.5 else state.b

func walk_pair(gait:float,energy:float=1.)->Dictionary:
 # Walk and idle share the same continuous neutral pose. The former stop
 # timer spent .12 s blending a walk pose to itself, then cut to idle at .14 s.
 # At low energy w0 -> w2 settles first; above that, the stride opens from w2.
 # Both regions meet at exactly w2, so no third sprite or sliced body is needed.
 var amount:float=clampf(energy,0.,1.)
 if amount<.15:return pair("w0","w2",smoothstep(0.,.15,amount))
 var step:float=cos(gait*TAU)
 return pair("w2","w1" if step>=0. else "w3",absf(step)*smoothstep(.15,1.,amount))

func pair(a:String,b:String,t:float)->Dictionary:return {"a":a,"b":b,"t":clampf(t,0.,1.)}

func dominant_displayed()->String:
 if not rendered_pair.is_empty():
  var shown:String=rendered_pair.a if float(rendered_pair.t)<.5 else rendered_pair.b
  if shown.begins_with("paint"):return "a2" if whole_action=="released" else "a1"
  return shown
 return "w0"

func commit_view(direction:Vector2)->void:
 var view:Dictionary=Facing.choose(direction,aim_row,aim_mirrored)
 if int(view.row)!=aim_row or bool(view.mirrored)!=aim_mirrored:view_changes+=1
 aim_row=int(view.row);aim_mirrored=bool(view.mirrored);heading_primed=true
 pending_view=-1;pending_age=0.;load_row();display_heading=direction.angle()

func begin_attack()->void:
 attack_clock.begin(hero.attacks_started,hero.profile,dominant_displayed())
 release_view_committed=false;release_target_id=-1;release_target_serial=-1
 commit_view(desired_direction())

func prepare_release_view(direction:Vector2,target_id:int=-1,serial:int=-1)->void:
 if release_view_committed and target_id==release_target_id and serial==release_target_serial:return
 hold_visual_aim(direction);commit_view(direction);release_view_committed=true;release_target_id=target_id;release_target_serial=serial

func sample_pose(f:float)->Dictionary:
 var action:Dictionary=attack_clock.sample(f)
 if not action.is_empty():return action
 var gait:float=gait_previous+wrapf(gait_current-gait_previous,-.5,.5)*f
 var weight:float=lerpf(energy_previous,energy_current,f)*lerpf(exit_walk_previous,exit_walk_weight,f)
 return walk_pair(gait,weight) if weight>.001 else pair("w0","w0",0.)

func stride_sample(f:float)->Dictionary:
 var phase:float=gait_previous+wrapf(gait_current-gait_previous,-.5,.5)*f
 var weight:float=lerpf(energy_previous,energy_current,f)*lerpf(stride_previous,stride_current,f)
 var direction:Vector2=stride_direction_previous.lerp(stride_direction_current,f)
 # Deform in authored coordinates, then mirror the complete silhouette once.
 if aim_mirrored:direction.x=-direction.x
 return {"phase":phase,"weight":weight,"direction":direction,"left":Stride.foot_offset(phase,direction,weight),"right":Stride.foot_offset(phase+.5,direction,weight)}

func commit_release_view(direction:Vector2)->void:
 shot_direction=direction

func kick()->void:recoil_velocity+=float(KICK.get(hero.profile.kind,.65))*55.

func finish_attack(completed:bool=false)->void:
 # A completed gameplay attack is still in the same visual firing cycle.
 if not completed:attack_clock.stop(dominant_displayed())
 previous_attack=false

func body_transform(kick_amount:float,draw_amount:float,turn:float=1.)->Transform2D:
 # Recoil was previously capped near a quarter pixel for a typical shot, which
 # read as no recoil at all. A short push back and roll now sells each release.
 var roll:float=(kick_amount*.018-draw_amount*.004)*(-1. if aim_mirrored else 1.)
 var belt:=Vector2(0.,hero.waist_height)
 var shift:Vector2=-Vector2.RIGHT.rotated(display_heading)*minf(2.4,kick_amount*1.5+draw_amount*.25)
 var squeeze:float=1. # Do not flatten the painted body to fake a 3D turn.
 return Transform2D(roll,Vector2(squeeze,1.),0.,belt-belt.rotated(roll)+shift)

func socket(state:String)->Vector2:
 var value:Array=current_row.frames[state].socket
 var point:=Vector2(value[0],value[1]);if aim_mirrored:point.x=-point.x
 return point

func predict_release_origin()->Vector2:
 if not supported():return hero.global_position+Vector2(0,-50)
 if current_row.is_empty():load_row()
 var pose:Transform2D=hero.motion_pose_current;pose.origin+=hero.global_position
 if bound_character=="gezgin" and painted_walk_active() and not whole_sheet.is_empty():
  var key:int=int(fposmod(gait_current,1.)*whole_sheet.gait.size())%whole_sheet.gait.size()
  var current:int=whole_set.gait_frame(aim_row,key,true)
  return pose*body_transform(recoil,anticipation_current,turn_age)*whole_socket(current)
 return pose*body_transform(recoil,anticipation_current,turn_age)*socket("a2")

func compose()->void:
 if not supported() or hero.frozen and active:return
 if not heading_primed:advance_motion(0.)
 active=hero.current_health>0.;visible=active
 if not active:hero.body_sprite.show();return
 compose_count+=1;hero.body_sprite.hide();hero.upper_rig.hide();hero.wizard_rig.hide()
 physical_muzzle=predict_release_origin()
 hero.attack_frame_index=aim_row*4+(2 if hero.attack_active and hero.attack_age>=float(hero.profile.windup) else 1)
 material_pose.set_shader_parameter("hurt_flash",clampf(hero.hurt_time/.14,0.,1.)*.5)

func _physics_process(_delta:float)->void:
 if supported():compose()
 elif active:reset()

func prepare_character()->void:
 if not supported():return
 var before:int=Time.get_ticks_usec()
 load_row()
 var saved:Dictionary=current_row
 var id:String=str(hero.catalog[hero.current_index].id)
 for row:Dictionary in index.characters[id].rows:
  current_row=row
  for state:String in current_row.frames:frame_texture(state)
  for entry:Dictionary in current_row.flows.values():
   flow_texture(entry.forward);flow_texture(entry.backward)
 current_row=saved
 if id=="gezgin":prepare_whole_sheet()
 render_at(1.)
 preparation_ms=float(Time.get_ticks_usec()-before)/1000.

func frame_texture(state:String)->Texture2D:
 var path:String=current_row.frames[state].texture
 if not frame_cache.has(path):
  runtime_texture_loads+=1
  var source:Texture2D=Art.texture(path)
  # Build RGB mip levels once per prepared frame, never in a render/physics
  # update. Work on a detached image so the shared source resource stays intact.
  var source_image:Image=source.get_image() if source!=null else null
  if source_image==null or source_image.is_empty():
   pose_mipmap_failures+=1;frame_cache[path]=source
  else:
   var image:Image=source_image.duplicate() as Image
   var error:Error=image.decompress() if image.is_compressed() else OK
   if error!=OK:
    pose_mipmap_failures+=1;frame_cache[path]=source
   else:
    image.clear_mipmaps()
    if image.get_format()!=Image.FORMAT_RGBA8:image.convert(Image.FORMAT_RGBA8)
    image.fix_alpha_edges()
    error=image.generate_mipmaps()
    if error==OK:
     frame_cache[path]=ImageTexture.create_from_image(image)
     pose_mipmap_builds+=1;pose_mipmap_bytes+=image.get_data().size()
    else:
     pose_mipmap_failures+=1;frame_cache[path]=source
 return frame_cache[path]

func flow_texture(path:String)->Texture2D:
 if path.is_empty():return neutral_flow
 if flow_cache.has(path):return flow_cache[path]
 runtime_texture_loads+=1
 var bytes:PackedByteArray=FileAccess.get_file_as_bytes(path).decompress(256*256*2,FileAccess.COMPRESSION_GZIP)
 if bytes.size()!=256*256*2:return neutral_flow
 var image:=Image.create_from_data(256,256,false,Image.FORMAT_RG8,bytes)
 var texture:=ImageTexture.create_from_image(image)
 flow_cache[path]=texture;flow_order.append(path)
 while flow_order.size()>48:flow_cache.erase(flow_order.pop_front())
 return texture

func flow_pair(a:String,b:String)->Array:
 if a==b:return [neutral_flow,neutral_flow]
 var entry:Dictionary=current_row.flows.get(a+"_"+b,{})
 if not entry.is_empty():return [flow_texture(entry.forward),flow_texture(entry.backward)]
 entry=current_row.flows.get(b+"_"+a,{})
 if not entry.is_empty():return [flow_texture(entry.backward),flow_texture(entry.forward)]
 return [neutral_flow,neutral_flow]

func render_at(f:float)->void:
 if current_row.is_empty():return
 if bound_character=="gezgin" and attack_clock.engaged:
  render_whole_archer(f);return
 if is_instance_valid(whole_surface):whole_surface.hide()
 surface.show()
 var state:Dictionary=sample_pose(f)
 # Missing or rejected correspondence must never become a double-exposed weapon.
 if state.a!=state.b:
  var entry:Dictionary=current_row.flows.get(state.a+"_"+state.b,current_row.flows.get(state.b+"_"+state.a,{}))
  if entry.is_empty() or str(entry.get("mode","flow"))=="cut":
   var chosen:String=state.a if float(state.t)<.5 else state.b
   state=pair(chosen,chosen,0.)
 rendered_pair=state
 var key:String=bound_character+str(aim_row)+state.a+"_"+state.b
 if key!=last_frame_key:
  surface.texture=frame_texture(state.a);material_pose.set_shader_parameter("pose_b",frame_texture(state.b))
  var flows:Array=flow_pair(state.a,state.b)
  material_pose.set_shader_parameter("flow_ab",flows[0]);material_pose.set_shader_parameter("flow_ba",flows[1]);last_frame_key=key
 var correspondence:Dictionary=current_row.flows.get(state.a+"_"+state.b,current_row.flows.get(state.b+"_"+state.a,{}))
 material_pose.set_shader_parameter("strict_parts",state.a.begins_with("a") or state.b.begins_with("a"))
 material_pose.set_shader_parameter("core_only",bool(correspondence.get("core_only",false)))
 var head:Array=current_row.frames[state.a].head
 material_pose.set_shader_parameter("head_center",Vector2(head[0],head[1]))
 material_pose.set_shader_parameter("use_flow",state.a!=state.b)
 material_pose.set_shader_parameter("blend",state.t)
 material_pose.set_shader_parameter("mirrored",aim_mirrored)
 var stride:Dictionary=stride_sample(f)
 material_pose.set_shader_parameter("attack_stride",float(stride.weight)>.0001)
 material_pose.set_shader_parameter("stride_left",stride.left)
 material_pose.set_shader_parameter("stride_right",stride.right)
 # The front throwing-star pose has a low central hand above the boots.
 material_pose.set_shader_parameter("stride_center_guard",bound_character=="golge" and aim_row==0)
 pose_root.transform=body_transform(lerpf(recoil_previous,recoil,f),lerpf(anticipation_previous,anticipation_current,f),lerpf(turn_previous,turn_age,f))
 visual_socket=socket(state.a).lerp(socket(state.b),float(state.t))

func _process(_delta:float)->void:
 if active and not hero.frozen:render_at(hero.presentation_fraction)

func muzzle()->Vector2:return physical_muzzle if active else hero.global_position+Vector2(0,-50)
func render_muzzle()->Vector2:return pose_root.to_global(visual_socket) if active else hero.visual_root.global_position+Vector2(0,-50)
func render_weapon_direction()->Vector2:return shot_direction

func prepare_whole_sheet()->void:
 # 0.0.9.5 registered views; projects that only carry the 0.0.9.4 art fall back
 # to the earlier sheet instead of failing to load the archer.
 var views:String="res://assets/character_0095/registered_archer_views.json"
 if not FileAccess.file_exists(views):views="res://assets/character_0094/whole_archer_views.json"
 whole_set.prepare(views)
 whole_sheet=whole_set.get_view(aim_row);whole_frames=whole_set.get_frames(aim_row)

func whole_socket(frame:int)->Vector2:
 var entry:Dictionary=whole_sheet.frames[frame]
 var scale:float=float(entry.get("scale",whole_sheet.scale))
 var result:=Vector2(float(entry.socket[0])-float(entry.head_x),float(entry.socket[1])-float(entry.baseline))*scale
 if aim_mirrored:result.x=-result.x
 return result

func painted_walk_active()->bool:
 return not whole_sheet.is_empty() and attack_clock.engaged and (hero.actual_velocity.length_squared()>16. or hero.rest_time<.30)

func render_whole_archer(f:float)->void:
 prepare_whole_sheet()
 if not is_instance_valid(whole_surface):
  whole_surface=Sprite2D.new();whole_surface.centered=false;whole_surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  whole_material=ShaderMaterial.new();whole_material.shader=preload("res://assets/combat/whole_paint_0093.gdshader");whole_surface.material=whole_material;pose_root.add_child(whole_surface)
 surface.hide();whole_surface.show()
 pose_root.transform=body_transform(lerpf(recoil_previous,recoil,f),lerpf(anticipation_previous,anticipation_current,f),lerpf(turn_previous,turn_age,f))
 whole_material.set_shader_parameter("hurt_flash",clampf(hero.hurt_time/.14,0.,1.)*.5)
 var energy:float=lerpf(energy_previous,energy_current,f)
 var phase:float=fposmod(gait_previous+wrapf(gait_current-gait_previous,-.5,.5)*f,1.)
 if painted_walk_active():
  var gait_key:int=int(phase*whole_sheet.gait.size())%whole_sheet.gait.size()
  var age:float=lerpf(attack_clock.previous_age,attack_clock.age,f)
  var released:bool=age>=attack_clock.first_release and age<attack_clock.last_release+.16
  whole_action="released" if released and whole_set.has_release(aim_row) else "held"
  whole_frame_index=whole_set.gait_frame(aim_row,gait_key,released)
  var entry:Dictionary=whole_sheet.frames[whole_frame_index]
  whole_surface.texture=whole_frames[whole_frame_index]
  var scaling:float=float(entry.get("scale",whole_sheet.scale))
  var dimensions:Array=entry.region
  var texture_scale:=Vector2(float(dimensions[2])/whole_surface.texture.get_width(),float(dimensions[3])/whole_surface.texture.get_height())*scaling
  whole_surface.scale=Vector2(-texture_scale.x if aim_mirrored else texture_scale.x,texture_scale.y)
  whole_surface.position=Vector2((1. if aim_mirrored else -1.)*float(entry.head_x)*scaling,-float(entry.baseline)*scaling)
  visual_socket=whole_socket(whole_frame_index)
  rendered_pair=pair("paint"+str(aim_row)+":"+str(whole_frame_index),"paint"+str(aim_row)+":"+str(whole_frame_index),0.)
  gait_presented={"a":"paint"+str(gait_key),"b":"paint"+str(gait_key),"t":phase,"weight":energy,"view":aim_row,"source_frame":whole_frame_index,"action":whole_action}
 else:
  whole_frame_index=-1
  var state:Dictionary=attack_clock.sample(f)
  if state.is_empty():
   var slot:int=int(phase*4.)%4
   state=pair("w"+str(slot) if energy>.1 else "w0","w0",0.)
  var selected:String=state.a if float(state.t)<.5 else state.b
  whole_surface.texture=frame_texture(selected);whole_surface.scale=Vector2(-170./256. if aim_mirrored else 170./256.,170./256.)
  whole_surface.position=Vector2(85. if aim_mirrored else -85.,-145.)
  visual_socket=socket(selected);rendered_pair=pair(selected,selected,0.)
