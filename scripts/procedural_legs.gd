extends Node2D
## Legacy split-leg presentation; not instantiated by the 0.0.8.3 runtime.
const Solver=preload("res://scripts/leg_motion_solver.gd")
const Spring=preload("res://scripts/motion_spring.gd")
const ROWS:int=7
const COLS:int=3
const STANCE:float=.38
var hero:CharacterBody2D
var rig:Node2D
var definition:Dictionary={}
var view:Dictionary={}
var meshes:Array[Polygon2D]=[]
var rest_vertices:Array[PackedVector2Array]=[]
var contacts:Array[Dictionary]=[]
var skin:ShaderMaterial
var bound_key:String=""
var cycle_progress:float=0.
var stride:float=76.
var direction:=Vector2.RIGHT
var root_previous:=Vector2.ZERO
var root_current:=Vector2.ZERO
var pose_previous:=Transform2D.IDENTITY
var pose_current:=Transform2D.IDENTITY
var energy_previous:float=0.
var energy_current:float=0.
var foot_rendered:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var knees_rendered:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var enabled:bool=true
var primed:bool=false
var last_clamped:Array[bool]=[false,false]
var committed_mirrored:bool=false
var committed_row:int=0
var phase_offset:float=0.
var pivot_offset:float=0.
var bend_previous:float=0.
var bend_current:float=0.
var transition_age:float=1.
const TURN_BLEND:float=.12
var transition_from:Array[PackedVector2Array]=[PackedVector2Array(),PackedVector2Array()]
var front_leg:int=1
func setup(player:CharacterBody2D,owner_rig:Node2D)->void:
 hero=player;rig=owner_rig;name="ContinuousLegMotion";process_physics_priority=2
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 skin=ShaderMaterial.new();skin.shader=preload("res://assets/combat/leg_skin.gdshader")
 for i in 2:
  var polygon:=Polygon2D.new();polygon.material=skin;polygon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  add_child(polygon);meshes.append(polygon);rest_vertices.append(PackedVector2Array())
 hide()
func reset()->void:
 primed=false;bound_key="";contacts.clear();cycle_progress=0;phase_offset=0;pivot_offset=0;transition_age=1.;front_leg=1;hide()
func bind_view()->void:
 var id:String=hero.catalog[hero.current_index]["id"]
 var key:String=id+str(rig.locomotion_row)
 var flipped:bool=primed and committed_mirrored!=rig.locomotion_mirrored
 if key==bound_key and not flipped:return
 if primed:
  for leg in 2:
   var source:int=1-leg if flipped else leg
   var old:PackedVector2Array=meshes[source].polygon
   var snapshot:=PackedVector2Array()
   for row in ROWS:
    for col in COLS:snapshot.append(old[row*COLS+(COLS-1-col if flipped else col)])
   transition_from[leg]=snapshot
  transition_age=0.
  if flipped:
   var first:Dictionary=contacts[0];contacts[0]=contacts[1];contacts[1]=first
   phase_offset=fposmod(phase_offset+.5,1.);front_leg=1-front_leg
 committed_mirrored=rig.locomotion_mirrored;committed_row=rig.locomotion_row
 definition=rig.rig_definitions[id];view=definition["views"][committed_row];bound_key=key
 var frame:int=rig.locomotion_row*4
 var region:Rect2=hero.frames[frame].region
 var anchor:Vector2=hero.anchors[frame]
 skin.set_shader_parameter("atlas_size",hero.current_sheet.get_size());skin.set_shader_parameter("region_origin",region.position)
 skin.set_shader_parameter("ground_anchor",anchor);skin.set_shader_parameter("source_scale",hero.visual_scale);skin.set_shader_parameter("seam",definition["seam"])
 var old_cut:=Vector4(1000,1000,1001,1001)
 if id=="gezgin":old_cut=[Vector4(17,-35,65,-3),Vector4(-65,-35,-17,-5),Vector4(18,-35,65,-10)][rig.locomotion_row]
 elif rig.locomotion_row==0:old_cut=Vector4(18,-35,65,-17)
 skin.set_shader_parameter("old_weapon_cut",old_cut)
 skin.set_shader_parameter("inner_split",Vector2(view["divide"][0],view["divide"][1]))
 for leg in 2:
  var hip:=Vector2(view["hips"][leg][0],view["hips"][leg][1]);var foot:=Vector2(view["feet"][leg][0],view["feet"][leg][1])
  var vertices:=PackedVector2Array();var uv:=PackedVector2Array();var quads:Array=[]
  for row in ROWS:
   var t:float=float(row)/(ROWS-1)
   var center:Vector2=hip.lerp(foot,t)
   var width:float=float(view["widths"][leg])*lerpf(.85,1.,t)
   for col in COLS:
    var point:=center+Vector2((col-1)*width,lerpf(-3.,3.,t))
    var divide:float=lerpf(view["divide"][0],view["divide"][1],t)
    var left:float=center.x-width if leg==0 else divide+.25
    var right:float=divide-.25 if leg==0 else center.x+width
    point.x=lerpf(left,right,float(col)/(COLS-1))
    vertices.append(point);uv.append(region.position+anchor+point/hero.visual_scale)
  for row in range(ROWS-1):
   for col in range(COLS-1):
    var n:int=row*COLS+col;quads.append(PackedInt32Array([n,n+1,n+COLS+1,n+COLS]))
  meshes[leg].texture=hero.current_sheet;meshes[leg].uv=uv;meshes[leg].polygon=vertices;meshes[leg].polygons=quads
  rest_vertices[leg]=vertices
func foot_rest(leg:int)->Vector2:
 var point:=Vector2(view["feet"][leg][0],view["feet"][leg][1])
 if committed_mirrored:point.x=-point.x
 return point
func initialize_contacts()->void:
 contacts.clear()
 root_previous=hero.global_position;root_current=hero.global_position
 pose_previous=hero.visual_root.transform;pose_current=pose_previous
 energy_previous=0;energy_current=0
 if hero.actual_velocity.length_squared()>16.:direction=hero.actual_velocity.normalized()
 bend_previous=direction.angle();bend_current=bend_previous
 for leg in 2:
  var foot:Vector2=hero.global_position+foot_rest(leg)
  contacts.append({"phase":fposmod(leg*.5-.01,1.),"planted":false,"anchor":foot,"swing_start":foot,"swing_goal":foot,"goal_velocity":Vector2.ZERO,"has_swung":false,"previous":foot,"current":foot,"lift_previous":0.,"lift":0.})
 primed=true
func _physics_process(delta:float)->void:
 if not enabled or not rig.use_procedural_legs or not rig.supported() or not rig.active:
  if not hero.motion_style.is_empty():hero.stride_length=float(hero.motion_style["stride"])
  hide();return
 bind_view()
 if not primed:initialize_contacts()
 visible=true;rig.lower.hide()
 if hero.frozen:return
 transition_age+=delta
 root_previous=root_current;root_current=hero.global_position
 pose_previous=pose_current;pose_current=hero.visual_root.transform
 energy_previous=energy_current;energy_current=hero.gait_energy
 var moving:bool=hero.last_step_distance>.025
 if moving:
  var previous_direction:Vector2=direction
  direction=hero.actual_velocity.normalized()
  if previous_direction.dot(direction)<-.45:
   # A reversal finishes the advanced swing as a short pivot step. Carrying
   # its old late-swing curve through a 180-degree reversal creates a foot snap.
   var landing_leg:int=0;var latest:float=-1.
   for leg in 2:
    var foot_phase:float=fposmod(hero.gait_phase+phase_offset+pivot_offset+leg*.5,1.)
    if foot_phase>latest:latest=foot_phase;landing_leg=leg
   pivot_offset=fposmod(-hero.gait_phase-phase_offset-landing_leg*.5,1.)
   contacts[landing_leg]["planted"]=false
   contacts[1-landing_leg]["planted"]=true
 bend_previous=bend_current
 var bending:Vector2=-direction if hero.is_backpedaling() else direction
 bend_current=lerp_angle(bend_current,bending.angle(),1.-exp(-16.*delta))
 var speed_ratio:float=clampf(hero.actual_velocity.length()/hero.movement_speed,0,1)
 stride=float(definition.get("stride",92.))*lerpf(.82,1.,speed_ratio)
 hero.stride_length=stride
 cycle_progress=hero.gait_phase
 for leg in 2:
  var state:Dictionary=contacts[leg]
  state["previous"]=state["current"];state["lift_previous"]=state["lift"]
  var rest:Vector2=hero.global_position+foot_rest(leg)
  if not moving:
   state["current"]=(state["current"] as Vector2).lerp(rest,1.-exp(-22.*delta));state["lift"]=move_toward(state["lift"],0,delta*50.);state["planted"]=false;state["has_swung"]=false;continue
  var phase:float=fposmod(cycle_progress+phase_offset+pivot_offset+leg*.5,1.)
  var half_step:float=stride*STANCE*.5
  if phase<STANCE:
   if not state["planted"]:
    state["anchor"]=state["current"] if state["has_swung"] else rest+direction*half_step
   state["current"]=state["anchor"];state["lift"]=0.;state["planted"]=true
  else:
   var predicted:Vector2=rest+direction*(half_step+stride*(1.-phase))
   if state["planted"] or not state["has_swung"]:
    state["swing_start"]=state["current"];state["swing_goal"]=predicted;state["goal_velocity"]=Vector2.ZERO;state["has_swung"]=true
   var next:Array[Vector2]=Spring.vector(state["swing_goal"],state["goal_velocity"],predicted,32.,delta)
   state["swing_goal"]=next[0];state["goal_velocity"]=next[1]
   var t:float=(phase-STANCE)/(1.-STANCE)
   state["current"]=(state["swing_start"] as Vector2).lerp(state["swing_goal"],Solver.smooth_progress(t))
   state["lift"]=pow(sin(PI*t),2.)*float(definition["lift"]);state["planted"]=false
  state["phase"]=phase
func _process(_delta:float)->void:
 if not enabled or not primed or not visible or not rig.supported():return
 rig.lower.hide()
 var f:float=hero.presentation_fraction
 render_pose(f)
func render_pose(f:float)->void:
 var root:Vector2=root_previous.lerp(root_current,f)
 var pose:Transform2D=hero.motion_pose_previous.interpolate_with(hero.motion_pose_current,f)
 var inverse:Transform2D=pose.affine_inverse()
 var energy:float=lerpf(energy_previous,energy_current,f)
 skin.set_shader_parameter("hurt_flash",clampf(hero.hurt_time/.14,0,1)*.5)
 for leg in 2:
  var hip:=Vector2(view["hips"][leg][0],view["hips"][leg][1])
  var ankle:=Vector2(view["feet"][leg][0],view["feet"][leg][1])
  var mirrored:float=-1. if committed_mirrored else 1.
  var state:Dictionary=contacts[leg]
  var ground:Vector2=(state["previous"] as Vector2).lerp(state["current"],f)-root
  var lift:float=lerpf(state["lift_previous"],state["lift"],f)
  var hip_local:Vector2=Vector2(hip.x*mirrored,hip.y)*hero.pose_scale
  var hip_projected:Vector2=pose*hip_local
  var hip3:=Vector3(hip_projected.x,0,-hip_projected.y)
  var foot3:=Vector3(ground.x,ground.y,lift)
  var bend_direction:Vector2=Vector2.RIGHT.rotated(lerp_angle(bend_previous,bend_current,f))
  var pole:=Vector3(bend_direction.x,bend_direction.y,.15)
  var bone:float=float(definition["bone_length"])
  var offset:Vector3=foot3-hip3
  last_clamped[leg]=offset.length()>bone*2.-.05
  if last_clamped[leg]:foot3=hip3+offset.limit_length(bone*2.-.05)
  var knee3:Vector3=Solver.knee(hip3,foot3,bone,pole)
  var solved_knee:Vector2=inverse*Solver.project(knee3)
  var solved_foot:Vector2=inverse*Solver.project(foot3)
  var rest_ankle:Vector2=Vector2(ankle.x*mirrored,ankle.y)*hero.pose_scale
  var rest_knee:Vector2=hip_local.lerp(rest_ankle,.5)
  solved_knee=rest_knee.lerp(solved_knee,energy)
  solved_foot=rest_ankle.lerp(solved_foot,energy)
  if not state["planted"]:
   # Flight recovery stays below the painted hip silhouette. This soft bound
   # acts only in the air; it never moves a reachable planted ground contact.
   var clearance:float=solved_foot.y-(hip_local.y+8.)
   solved_foot.y=hip_local.y+8.+.5*(clearance+sqrt(clearance*clearance+1.))
  # A top-down projection can put the knee above its screen-space hip. Keep
  # the painted leg mesh ordered while preserving the planted foot endpoint.
  if solved_foot.y-hip_local.y>4.:
   solved_knee.y=clampf(solved_knee.y,hip_local.y+2.,solved_foot.y-2.)
  else:solved_knee.y=(hip_local.y+solved_foot.y)*.5
  foot_rendered[leg]=root+pose*solved_foot;knees_rendered[leg]=root+pose*solved_knee
  # A projected ankle can pass behind the hem during a forward pivot. That
  # boot is occluded by the torso, rather than turning its skin mesh inside out.
  meshes[leg].visible=solved_foot.y>hip_local.y+2.
  if not meshes[leg].visible:continue
  var points:=PackedVector2Array()
  for vertex_index in rest_vertices[leg].size():
   var rest:Vector2=rest_vertices[leg][vertex_index]
   var t:float=float(vertex_index/COLS)/(ROWS-1)
   var rest_center:Vector2=hip.lerp(ankle,t)
   var center:Vector2=hip_local.lerp(solved_knee,t*2.) if t<.5 else solved_knee.lerp(solved_foot,(t-.5)*2.)
   var point:Vector2=center+Vector2((rest.x-rest_center.x)*mirrored,rest.y-rest_center.y)*hero.pose_scale
   points.append(point)
  if transition_age<TURN_BLEND and transition_from[leg].size()==points.size():
   var progress:float=clampf((transition_age-(1.-f)*get_physics_process_delta_time())/TURN_BLEND,0,1)
   var weight:float=Solver.smooth_progress(progress)
   for i in points.size():
    var hip_weight:float=smoothstep(0.,.4,float(i/COLS)/float(ROWS-1))
    points[i]=points[i].lerp(transition_from[leg][i].lerp(points[i],weight),hip_weight)
  meshes[leg].polygon=points
 # Ground depth decides overlap; raising a foot cannot flicker the draw order.
 var ground_difference:float=lerpf((contacts[0]["previous"] as Vector2).y,(contacts[0]["current"] as Vector2).y,f)-lerpf((contacts[1]["previous"] as Vector2).y,(contacts[1]["current"] as Vector2).y,f)
 if ground_difference>2.:front_leg=0
 elif ground_difference< -2.:front_leg=1
 if get_child(1)!=meshes[front_leg]:move_child(meshes[front_leg],1)
