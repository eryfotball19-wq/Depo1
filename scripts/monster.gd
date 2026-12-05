extends CharacterBody2D
signal defeated(target:Node)
signal attack_executed(at:Vector2,radius:float)
signal attack_prepared(at:Vector2,heavy:bool)
var is_boss:bool=false
var boss_phase:int=1
var boss_role:String=""
var boss_name:String=""
var attack_permission:bool=true
var attack_plan:Dictionary={}
var active_age:float=0.
var attack_index:int=0
var attack_hit:bool=false
var fired_zones:Dictionary={}
var recovery_time:float=.45
var hop_height:float=0.
const AttackPlan=preload("res://scripts/enemy_attack_plan.gd")
const IntentArt=preload("res://scripts/enemy_intent_art.gd")
const Stats=preload("res://scripts/character_stats.gd")
const Art = preload("res://scripts/project_art.gd")
static var shared_art:Dictionary={}
static var shared_material:ShaderMaterial
static var shared_shadow:Texture2D
var art_opacity:float=1.
var elite_strength:float=0.
var status_visible_cached:bool=false
var status_slow_cached:bool=false
var last_status_health:float=-1.

const PRESETS={
 "moss_slime":{"health":36.,"speed":86.,"radius":21.,"height":58.,"damage":7.,"armor":0.,"mass":1.3,"windup":.38,"reach":49.,"cooldown":1.1,"stride":80.,"xp":24,"mastery":6},
 "thorn_wolf":{"health":62.,"speed":136.,"radius":23.,"height":72.,"damage":10.,"armor":8.,"mass":2.,"windup":.30,"reach":52.,"cooldown":.95,"stride":112.,"xp":32,"mastery":8},
 "thorn_brute":{"health":168.,"speed":65.,"radius":34.,"height":120.,"damage":17.,"armor":40.,"mass":7.,"windup":.66,"reach":79.,"cooldown":1.65,"stride":125.,"xp":64,"mastery":18}}
var kind:String="moss_slime"
var stats:Dictionary={}
var expansion_original:Dictionary={}
var expansion_spec:Dictionary={}
var frames:Array[AtlasTexture]=[]
var anchors:Array[Vector2]=[]
var sprite:Sprite2D
var visual_root:Node2D
var reaction_root:Node2D
var status_batched:bool=false
var visual_transform_writes:int=0
var last_visual_offset:=Vector2(INF,INF)
var shadow:Node2D
var status:Node2D
var hit_material:ShaderMaterial
var shape:CollisionShape2D
var source_height:float=1.
var scale_factor:float=1.
var enabled:bool=false
var alive:bool=false
var paused:bool=false
var selected:bool=false
var health:float=0.
var max_health:float=0.
var armor:float=0.
var impact_radius:float=20.
var radius:float=21.
var spawn_serial:int=0
var hit_count:int=0
var total_damage:int=0
var state:String="idle"
var age:float=0.
var attack_age:float=0.
var attack_cooldown:float=0.
var slow_amount:float=0.
var slow_timer:float=0.
var stagger:float=0.
var flash_age:float=1.
var push_velocity:=Vector2.ZERO
var attack_center:=Vector2.ZERO
var attack_direction:=Vector2.DOWN
var last_hit_style:String="arrow"
var last_hit_color:=Color.WHITE
var locomotion_velocity:=Vector2.ZERO
var nav_direction:=Vector2.ZERO
var crowd_force:=Vector2.ZERO
var crowd_clock:float=0.0
var visual_clock:float=0.0
var render_previous:=Vector2.ZERO
var render_current:=Vector2.ZERO
var sprite_base_position:=Vector2.ZERO
var distant_tick:float=0.
func render_ground(fraction:float)->Vector2:
 return render_previous.lerp(render_current,fraction)
func sample_render(fraction:float)->void:
 if not enabled or not render_visible:return
 var offset:Vector2=render_ground(fraction)-global_position
 if offset!=last_visual_offset:
  visual_root.position=offset;last_visual_offset=offset;visual_transform_writes+=1
 var angle:float=visual_hit_rotation(fraction)
 if not is_equal_approx(reaction_root.rotation,angle):reaction_root.rotation=angle
 var recoil:Vector2=visual_hit_offset(fraction)
 if reaction_root.position!=recoil:reaction_root.position=recoil

func visual_hit_rotation(fraction:float)->float:
 var sample_age:float=maxf(0.,flash_age-(1.-fraction)*get_physics_process_delta_time())
 if sample_age>=.12:return 0.
 var direction:Vector2=get_meta("hit_direction",Vector2.ZERO)
 return direction.x*sin(sample_age/.12*PI)*.025

## A few pixels of knock-back on the art in the hit direction, easing out over
## the same window as the tilt. Collision and physics position never move.
func visual_hit_offset(fraction:float)->Vector2:
 var sample_age:float=maxf(0.,flash_age-(1.-fraction)*get_physics_process_delta_time())
 if sample_age>=HIT_RECOIL_TIME:return Vector2.ZERO
 var direction:Vector2=get_meta("hit_direction",Vector2.ZERO)
 var weight:float=HIT_RECOIL_PX/maxf(1.,sqrt(float(stats.get("mass",1.))))
 var t:float=sample_age/HIT_RECOIL_TIME
 return direction.normalized()*weight*sin(minf(1.,t*2.2)*PI*.5)*(1.-t)*2.
const HIT_RECOIL_TIME:float=.14
const HIT_RECOIL_PX:float=6.
func visual_hit_position(local_hit:Vector2,fraction:float)->Vector2:
 # local_hit is a neutral body-space offset from the ground, with hop excluded.
 # This query does not compose poses or modify drawing transforms.
 var pose_scale:Vector2=sprite.scale/maxf(.0001,scale_factor)
 return render_ground(fraction)+visual_hit_offset(fraction)+(local_hit*pose_scale-Vector2(0,hop_height)).rotated(visual_hit_rotation(fraction))

var render_visible:bool=true
var visual_hz:float=30.0
var last_flash:float=-1.0
var last_chilled:float=-1.0
var status_dirty:bool=true
var was_status_animated:bool=false
const WALK_STEPS=[1,2,3,2]
var nav_clock:float=0.0
var crowd_brake:float=1.0
var gait:float=0.
var facing:int=0
var mirrored:bool=false
var frame:int=-1
var contact_hits:int=0
var contact_cooldown:float=0.0
## Ordinary enemies that appear far away roam toward the fight ("patrol"), stop
## for a short alert hop when they first notice the hero ("notice"), then chase.
const NOTICE_RADIUS:float=620.
const NOTICE_TIME:float=.26
const PATROL_SPEED:float=.55
var stuck_clock:float=0.
var detour_time:float=0.
var detour_sign:float=1.
var orbit_sign:float=1.
## 1 = opaque. Drops while this enemy stands in front of the hero and its art
## would hide them, so the player stays readable inside a crowd.
var occlusion:float=1.
func setup(id:String,art:Dictionary)->void:
 kind=id;stats=PRESETS[id].duplicate(true);radius=stats["radius"];impact_radius=radius+3;armor=stats["armor"]
 collision_layer=4;collision_mask=3
 # All presentation is sampled explicitly. Mixing inherited body interpolation
 # with manual child offsets made shadows/status use a different time sample.
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 shape=CollisionShape2D.new();var circle:=CircleShape2D.new();circle.radius=radius;shape.shape=circle;shape.position=Vector2(0,-5);shape.disabled=true;add_child(shape)
 visual_root=Node2D.new();visual_root.name="InterpolatedMonsterArt";visual_root.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF;add_child(visual_root)
 shadow=Node2D.new();shadow.z_index=-1;shadow.draw.connect(draw_shadow);visual_root.add_child(shadow)
 reaction_root=Node2D.new();reaction_root.name="FootPinnedHitReaction";visual_root.add_child(reaction_root)
 sprite=Sprite2D.new();sprite.centered=false;sprite.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF;sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 if shared_material==null:
  shared_material=ShaderMaterial.new();shared_material.shader=preload("res://assets/monsters/monster_flash.gdshader")
 hit_material=shared_material;sprite.material=shared_material;reaction_root.add_child(sprite)
 status=Node2D.new();status.z_index=5;status.draw.connect(draw_status);visual_root.add_child(status)
 source_height=float(art["source_height"]);scale_factor=float(stats["height"])/source_height
 if not shared_art.has(id):
  var sheet:Texture2D=Art.texture(art["texture"])
  var cached_frames:Array[AtlasTexture]=[];var cached_anchors:Array[Vector2]=[]
  for entry in art["frames"]:
   var f:=AtlasTexture.new();f.atlas=sheet;var r:Array=entry["region"];f.region=Rect2(r[0],r[1],r[2],r[3]);cached_frames.append(f);cached_anchors.append(Vector2(entry["anchor"][0],entry["anchor"][1]))
  shared_art[id]={"frames":cached_frames,"anchors":cached_anchors}
 frames=shared_art[id]["frames"];anchors=shared_art[id]["anchors"]
 if shared_shadow==null:
  var image:=Image.create(64,32,false,Image.FORMAT_RGBA8)
  for y in 32:
   for x in 64:
    var d:float=Vector2((x-31.5)/31.5,(y-15.5)/15.5).length()
    image.set_pixel(x,y,Color(1,1,1,pow(maxf(0,1.-d),1.4)))
  shared_shadow=ImageTexture.create_from_image(image)
 set_physics_process(false);hide()
func spawn(at:Vector2,difficulty:float=1.)->void:
 visual_root.position=Vector2.ZERO;reaction_root.rotation=0.;reaction_root.position=Vector2.ZERO;last_visual_offset=Vector2(INF,INF);set_meta("hit_direction",Vector2.ZERO)
 is_boss=false;boss_phase=1;boss_role="";boss_name="";attack_plan.clear();fired_zones.clear();active_age=0.;attack_index=0;attack_hit=false;attack_permission=true;hop_height=0.;stats=PRESETS[kind].duplicate(true);radius=stats["radius"];impact_radius=radius+3;armor=stats["armor"];scale_factor=float(stats["height"])/source_height
 contact_cooldown=0.0;contact_hits=0;stuck_clock=0.;occlusion=1.;detour_time=0.;detour_sign=1. if get_instance_id()%2==0 else -1.;orbit_sign=-detour_sign;crowd_clock=float(get_index()%6)*.008;visual_clock=0;status_dirty=true;crowd_force=Vector2.ZERO;crowd_brake=1.0;locomotion_velocity=Vector2.ZERO;nav_direction=Vector2.ZERO;nav_clock=float(get_index()%6)*.018
 position=at;max_health=float(stats["health"])*difficulty;health=max_health;alive=true;enabled=true;state="emerge";age=0;attack_age=0;attack_cooldown=.4;slow_timer=0;slow_amount=0;flash_age=1.;stagger=0;push_velocity=Vector2.ZERO;velocity=Vector2.ZERO;gait=0;facing=0;frame=-1;spawn_serial+=1;selected=false
 (shape.shape as CircleShape2D).radius=radius
 elite_strength=0.;art_opacity=0.;last_status_health=-1.;status_visible_cached=false;status_slow_cached=false;status.hide()
 shadow.queue_redraw()
 shape.set_deferred("disabled",false);set_art_opacity(0.);show();shadow.queue_redraw();reset_physics_interpolation();update_art(0.);render_previous=global_position;render_current=global_position;sprite_base_position=sprite.position;distant_tick=0.
func deactivate()->void:
 alive=false;enabled=false;state="idle";attack_plan.clear();fired_zones.clear();hop_height=0.;hide();shape.set_deferred("disabled",true);velocity=Vector2.ZERO
func can_target()->bool:return alive and enabled and state!="emerge"
func impact_position()->Vector2:return global_position+Vector2(0,-float(stats["height"])*.45-hop_height)
func slow_factor()->float:return 1.-slow_amount if slow_timer>0 else 1.
func receive_damage(raw:float,direction:Vector2,penetration:float=0.,push:float=0.,slow:float=0.,duration:float=0.)->int:
 if not can_target():return 0
 var vulnerability:float=1.15 if state=="recover" and (is_boss or kind=="thorn_brute") else 1.
 var actual:int=mini(Stats.damage_after_armor(raw*vulnerability,armor,penetration),ceili(health));health=maxf(0,health-actual)
 if is_boss:
  var next_phase:int=3 if health/max_health<=.3 else (2 if health/max_health<=.7 else 1)
  if next_phase!=boss_phase:
   boss_phase=next_phase;stats["speed"]=(128. if boss_role=="alpha" else 66.)+next_phase*9.
 if actual<=0:return 0
 status_dirty=true
 if state=="patrol":begin_notice()
 hit_count+=1;total_damage+=actual;flash_age=0;stagger=.075 if kind!="thorn_brute" else .035
 slow_amount=maxf(slow_amount,clampf(slow,0,.8));slow_timer=maxf(slow_timer,duration)
 push_velocity+=direction.normalized()*minf(150,push)*2.3/maxf(1.,float(stats["mass"])*.45)
 if health<=0:
  alive=false;state="dying";attack_plan.clear();fired_zones.clear();hop_height=0.;age=0;shape.set_deferred("disabled",true);selected=false;defeated.emit(self)
 return actual
func attack_hit_radius()->float:
 if not attack_plan.is_empty() and not attack_plan["zones"].is_empty():return float(attack_plan["zones"][0]["radius"])
 return 112. if is_boss else (62. if kind=="thorn_brute" else 34.)
func attack_range()->float:
 if is_boss:return 440. if boss_role=="guardian" else 340.
 return 155. if kind=="moss_slime" else (245. if kind=="thorn_wolf" else 95.)
func line_clear(from:Vector2,to:Vector2)->bool:
 return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from,to,1)).is_empty()
func begin_attack(hero:CharacterBody2D)->void:
 attack_plan=AttackPlan.build(self,hero.global_position);attack_index+=1
 state="windup";age=0.;attack_age=0.;active_age=0.;attack_hit=false;fired_zones.clear();hop_height=0.
 attack_center=hero.global_position;attack_direction=attack_plan["direction"]
 velocity=Vector2.ZERO;locomotion_velocity=Vector2.ZERO;face(attack_direction);status_dirty=true
 attack_prepared.emit(global_position,is_boss)
func strike_hero(hero:CharacterBody2D)->void:
 if attack_hit or hero.current_health<=0:return
 if not line_clear(attack_plan["from"],hero.global_position):return
 attack_hit=true
 if "hurt_source" in hero:hero.hurt_source=global_position
 var result:Dictionary=hero.take_damage(float(stats["damage"])*float(attack_plan["damage_scale"]))
 if float(result.get("damage",0))>0:contact_hits+=1
func recover()->void:
 state="recover";age=0.;hop_height=0.;velocity=Vector2.ZERO;locomotion_velocity=Vector2.ZERO
 recovery_time=float(attack_plan.get("recovery",.45));attack_cooldown=recovery_time+float(attack_plan.get("cooldown",1.))
 status_dirty=true
func update_active(delta:float,hero:CharacterBody2D)->void:
 var before_time:float=active_age
 var scaled:float=delta*slow_factor()
 active_age+=scaled
 var mode:String=attack_plan["mode"]
 if mode in ["rush","hop"]:
  var endpoint:Vector2=attack_plan["to"]
  var from:Vector2=global_position
  var path:Vector2=endpoint-(attack_plan["from"] as Vector2)
  var travel:Vector2=(endpoint-from).limit_length(path.length()/float(attack_plan["duration"])*scaled)
  locomotion_velocity=travel/maxf(delta,.001);velocity=locomotion_velocity
  var collision:KinematicCollision2D=move_and_collide(travel)
  if mode=="rush":
   if AttackPlan.in_swept_lane(hero.global_position,from,global_position,float(attack_plan["width"])):strike_hero(hero)
   gait=fposmod(gait+from.distance_to(global_position)/float(stats["stride"]),1.)
  else:hop_height=sin(clampf(active_age/float(attack_plan["duration"]),0,1)*PI)*(35. if not is_boss else 55.)
  if collision!=null:
   if collision.get_collider()==hero:
    if mode=="rush" and AttackPlan.in_swept_lane(hero.global_position,attack_plan["from"],endpoint,float(attack_plan["width"])):strike_hero(hero)
    elif mode=="hop" and AttackPlan.in_circle(hero.global_position,attack_plan["zones"][0]):
     strike_hero(hero);attack_executed.emit(attack_plan["zones"][0]["at"],float(attack_plan["zones"][0]["radius"]))
   attack_executed.emit(global_position,24.);recover();return
  if active_age>=float(attack_plan["duration"]) or global_position.distance_squared_to(endpoint)<1.:
   if mode=="hop":
    var zone:Dictionary=attack_plan["zones"][0]
    attack_executed.emit(zone["at"],float(zone["radius"]))
    if AttackPlan.in_circle(hero.global_position,zone):strike_hero(hero)
   else:attack_executed.emit(global_position,28.)
   recover()
 elif mode=="wave":
  var distance:float=hero.global_position.distance_to(attack_plan["from"])
  var low:float=maxf(float(attack_plan["inner"]),AttackPlan.wave_radius(attack_plan,before_time)-22.)
  var high:float=minf(float(attack_plan["outer"]),AttackPlan.wave_radius(attack_plan,active_age)+22.)
  if distance>=low and distance<=high:strike_hero(hero)
  if not fired_zones.has(-1):fired_zones[-1]=true;attack_executed.emit(global_position,64.)
  if active_age>=float(attack_plan["duration"]):recover()
 else:
  for i in attack_plan["zones"].size():
   var zone:Dictionary=attack_plan["zones"][i]
   if fired_zones.has(i) or active_age<float(zone["delay"]):continue
   fired_zones[i]=true;attack_executed.emit(zone["at"],float(zone["radius"]))
   if AttackPlan.in_circle(hero.global_position,zone):strike_hero(hero)
  if active_age>=float(attack_plan["duration"]):recover()
func manual_update(delta:float,hero:CharacterBody2D,direction:Vector2,separation:Vector2)->void:
 if not enabled:return
 contact_cooldown=maxf(0.0,contact_cooldown-delta)
 age+=delta;flash_age+=delta;slow_timer=maxf(0,slow_timer-delta);stagger=maxf(0,stagger-delta);attack_cooldown=maxf(0,attack_cooldown-delta)
 if slow_timer<=0:slow_amount=0
 if state=="dying":
  set_art_opacity(maxf(0,1.-age/.24));sprite.scale=Vector2.ONE*scale_factor*(1.+age*.55);sprite.position=-anchors[maxi(0,frame)]*sprite.scale
  if age>=.24:deactivate()
  status.hide();return
 if state=="emerge":
  set_art_opacity(smoothstep(0,.45,age));update_art(delta)
  if age>=.48:
   state="patrol" if not is_boss and global_position.distance_squared_to(hero.global_position)>NOTICE_RADIUS*NOTICE_RADIUS else "chase"
   age=0;set_art_opacity(1.);status_dirty=true
  return
 var to_hero:Vector2=hero.global_position-global_position
 var covers_hero:bool=-to_hero.y>-6. and -to_hero.y<float(stats["height"])*.95 and absf(to_hero.x)<radius+24.
 var next_occlusion:float=move_toward(occlusion,.38 if covers_hero else 1.,delta*5.)
 if next_occlusion!=occlusion:occlusion=next_occlusion;visual_clock=0.
 if state=="patrol" and to_hero.length_squared()<=NOTICE_RADIUS*NOTICE_RADIUS:begin_notice()
 if state=="windup":
  # Committed warning duration/geometry survive hit stun and phase changes.
  attack_age+=delta*slow_factor();locomotion_velocity=Vector2.ZERO;velocity=Vector2.ZERO
  if attack_age>=float(attack_plan["windup"]):
   state="active";active_age=0.;update_active(minf(delta,attack_age-float(attack_plan["windup"])),hero)
 elif state=="active":update_active(delta,hero)
 elif state=="recover":
  locomotion_velocity=Vector2.ZERO;velocity=push_velocity;move_and_slide()
  if age>=recovery_time:state="chase";attack_plan.clear();status_dirty=true
 elif state=="notice":
  # Brief alert: stop, hop and face the hero before committing to the chase.
  locomotion_velocity=locomotion_velocity.move_toward(Vector2.ZERO,delta*900.)
  velocity=locomotion_velocity+push_velocity;move_and_slide();face(to_hero)
  hop_height=sin(clampf(age/NOTICE_TIME,0,1)*PI)*(9. if kind!="thorn_brute" else 5.)
  if age>=NOTICE_TIME:state="chase";age=0;hop_height=0.;status_dirty=true
 elif state!="patrol" and attack_permission and to_hero.length_squared()<pow(attack_range(),2) and attack_cooldown<=0 and line_clear(global_position,hero.global_position):
  begin_attack(hero)
 else:
  var patrol:bool=state=="patrol"
  var approach:Vector2=direction if to_hero.length_squared()>pow(float(stats["reach"])*.68,2) else Vector2.ZERO
  if patrol and approach!=Vector2.ZERO:
   # Wander loosely along the path to the hero instead of beelining.
   approach=approach.rotated(sin(age*1.3+float(get_instance_id()%17))*.55)*PATROL_SPEED
  elif not patrol and not is_boss and (not attack_permission or attack_cooldown>0.):
   # Cannot strike right now (slot taken or still on cooldown): hold a ring
   # around the hero and drift sideways instead of walking into them. The
   # horde surrounds the player like a survivor game but never buries them.
   var ring:float=hold_ring();var d:float=to_hero.length()
   if d<ring*1.2 and d>.01:
    var inward:Vector2=to_hero/d
    var hold:Vector2=inward.orthogonal()*orbit_sign*.35-inward*clampf((ring-d)/(ring*.35),0.,1.)*.8
    approach=approach.lerp(hold.limit_length(.75),smoothstep(ring*1.2,ring*.95,d))
  if detour_time>0. and approach!=Vector2.ZERO:
   approach=(approach+approach.orthogonal()*detour_sign*1.1).normalized()*approach.length()
  var walk:Vector2=(approach*crowd_brake+separation*1.15).limit_length(1.)*float(stats["speed"])*slow_factor()
  if stagger>0:walk*=.12
  locomotion_velocity=locomotion_velocity.move_toward(walk,delta*(900. if stagger>0 else 620.))
  velocity=locomotion_velocity+push_velocity;var before:Vector2=global_position;move_and_slide();var moved:Vector2=global_position-before
  update_stuck(delta,walk,moved)
  if moved.length()>.05:gait=fposmod(gait+moved.length()/float(stats["stride"]),1.)
  # Face the intended walk, not the raw displacement: crowd shoves and
  # knock-back no longer flip the sprite back and forth.
  if locomotion_velocity.length_squared()>400.:face(locomotion_velocity)
 # Damage only comes from the advertised attack, never passive overlap.
 push_velocity=push_velocity.move_toward(Vector2.ZERO,delta*620.)
 visual_clock-=delta
 if render_visible and (visual_clock<=0.0 or flash_age<.10 or hop_height>0. and state in ["active","notice"]):
  visual_clock=1.0/visual_hz;update_art(delta)
## Distance at which an enemy that cannot attack yet waits around the hero.
func hold_ring()->float:return clampf(maxf(attack_range()*.8,float(stats["height"])*.6+radius),radius+60.,190.)
func begin_notice()->void:
 state="notice";age=0.;locomotion_velocity*=.3;status_dirty=true
## Detects pushing into a wall or a clump with almost no progress and briefly
## sidesteps along the obstacle, alternating sides on each new attempt.
func update_stuck(delta:float,walk:Vector2,moved:Vector2)->void:
 detour_time=maxf(0.,detour_time-delta)
 var wanted:float=walk.length()*delta
 if wanted>.5 and moved.length()<wanted*.25 and stagger<=0.:stuck_clock+=delta
 else:stuck_clock=maxf(0.,stuck_clock-delta*2.)
 if stuck_clock>.35 and detour_time<=0.:
  detour_time=.45;detour_sign=-detour_sign;stuck_clock=0.
func face(direction:Vector2)->void:
 if absf(direction.x)>absf(direction.y)*1.15:facing=2;mirrored=direction.x<0
 elif absf(direction.y)>absf(direction.x)*1.1:facing=1 if direction.y<0 else 0;mirrored=false
func update_art(_delta:float)->void:
 var step:int=WALK_STEPS[mini(3,int(gait*4.))] if state in ["chase","patrol","active"] and locomotion_velocity.length_squared()>9. else 0
 var next_frame:int=facing*4+step
 if next_frame!=frame:sprite.texture=frames[next_frame];frame=next_frame
 if sprite.flip_h!=mirrored:sprite.flip_h=mirrored
 var squeeze:float=maxf(0,1.-flash_age/.13)*.065
 if state=="windup" and not attack_plan.is_empty():squeeze+=.075*smoothstep(0.,1.,attack_age/float(attack_plan["windup"]))
 if state=="recover":squeeze-=.035*maxf(0.,1.-age/recovery_time)
 var next_scale:Vector2=Vector2.ONE*scale_factor if not expansion_spec.is_empty() else Vector2(1.+squeeze,1.-squeeze)*scale_factor
 if sprite.scale!=next_scale:sprite.scale=next_scale
 var anchor:Vector2=anchors[frame]
 if mirrored:anchor.x=frames[frame].get_size().x-anchor.x
 var next_position:Vector2=-anchor*sprite.scale+Vector2(0,-hop_height)
 if sprite.position!=next_position:sprite.position=next_position
 sprite_base_position=next_position
 var flash:float=maxf(0,1.-flash_age/.12)*.75
 var ink:=Color.WHITE.lerp(Color(1.28,.82,.49),elite_strength)
 if slow_timer>0:ink=ink.lerp(Color(.65,1.06,1.32),slow_amount*.75)
 if state=="windup" and not attack_plan.is_empty():
  var progress:float=clampf(attack_age/float(attack_plan["windup"]),0,1)
  ink=ink.lerp(Color(1.28,.68,.44),progress*.35)
 ink=ink.lerp(last_hit_color.lerp(Color(1.5,1.5,1.5),.72),flash)
 ink.a=art_opacity*occlusion
 if sprite.self_modulate!=ink:sprite.self_modulate=ink
 var health_visible:bool=alive and not is_boss and health<max_health and flash_age<1.25
 var slow_visible:bool=slow_timer>0 and alive
 var cascade_visible:bool=state=="active" and not attack_plan.is_empty() and attack_plan["mode"] in ["cascade","wave"]
 var needs_status:bool=render_visible and (cascade_visible or not status_batched and (health_visible or slow_visible))
 status.visible=needs_status
 var slow_fading:bool=slow_visible and slow_timer<.2
 if needs_status and (status_dirty or health!=last_status_health or health_visible!=status_visible_cached or slow_visible!=status_slow_cached or slow_fading or cascade_visible):status.queue_redraw()
 last_status_health=health;status_visible_cached=health_visible;status_slow_cached=slow_visible;status_dirty=false
func set_art_opacity(value:float)->void:
 art_opacity=value
 if is_instance_valid(sprite):sprite.self_modulate.a=value
func draw_shadow()->void:
 if not enabled or shared_shadow==null:return
 var extent:=Vector2((radius+10.)*2.,(radius+10.)*.64)
 shadow.draw_texture_rect(shared_shadow,Rect2(Vector2(1,1)-extent*.5,extent),false,Color(.01,.025,.015,.38))
func draw_status()->void:
 if not enabled:return
 IntentArt.draw(status,self)
 if not status_batched and alive and health<max_health and not is_boss and flash_age<1.25:
  var y:float=-float(stats["height"])-12;status.draw_line(Vector2(-24,y),Vector2(24,y),Color(.04,.07,.04,.9),4,true);status.draw_line(Vector2(-24,y),Vector2(-24+48*health/max_health,y),Color("a7da80") if kind!="thorn_brute" else Color("edbd79"),3,true)
 if not status_batched and slow_timer > 0.0 and alive:
  var alpha := minf(1.0, slow_timer * 5.0)
  for i in range(-1, 2):
   var at := Vector2(i * radius * 0.55, 0 if i != 0 else 6)
   var height := 10.0 + absf(i) * 4.0
   var tip := at + Vector2(i * 3.0, -height)
   status.draw_colored_polygon(PackedVector2Array([at - Vector2(4, 0), tip, at + Vector2(4, 0), at + Vector2(0, 3)]), Color(0.28, 0.78, 0.96, alpha * 0.85))
   status.draw_line(at, tip, Color(0.84, 0.98, 1.0, alpha), 1.3, true)

func promote_boss()->void:
 is_boss=true;boss_role="guardian";boss_name="DİKEN MUHAFIZI";boss_phase=1;max_health=1060.;health=max_health;stats["height"]=180.;stats["damage"]=23.;stats["reach"]=112.;stats["windup"]=1.05;stats["cooldown"]=1.7;stats["mass"]=25.;stats["xp"]=360;stats["mastery"]=60;armor=35.;radius=43.;impact_radius=46.;scale_factor=180./source_height
 (shape.shape as CircleShape2D).radius=radius
 elite_strength=.20
 shadow.queue_redraw()

func promote_alpha()->void:
 is_boss=true;boss_role="alpha";boss_name="DİKEN SÜRÜSÜ LİDERİ";boss_phase=1;max_health=460.;health=max_health;stats["height"]=112.;stats["damage"]=17.;stats["speed"]=142.;stats["mass"]=12.;stats["xp"]=160;stats["mastery"]=30;armor=18.;radius=29.;impact_radius=32.;scale_factor=112./source_height
 (shape.shape as CircleShape2D).radius=radius
 elite_strength=.65
 shadow.queue_redraw()

func set_expansion_art(spec:Dictionary)->void:
 if expansion_original.is_empty():expansion_original={"frames":frames.duplicate(),"anchors":anchors.duplicate(),"height":source_height}
 expansion_spec=spec
 if spec.is_empty():
  frames.assign(expansion_original.frames);anchors.assign(expansion_original.anchors);source_height=float(expansion_original.height);sprite.material=shared_material
 else:
  var art=preload("res://scripts/expansion/expansion_art.gd")
  var texture:AtlasTexture=art.texture(spec);frames.clear();anchors.clear()
  source_height=float(spec.get("visible_height",texture.get_height()*.91))
  var feet:Array=spec.get("anchor",[texture.get_width()*.5,texture.get_height()*.91])
  for i in 12:frames.append(texture);anchors.append(Vector2(float(feet[0]),float(feet[1])))
  sprite.material=art.material(spec)
 scale_factor=float(stats.height)/source_height;frame=-1;update_art(0.)
