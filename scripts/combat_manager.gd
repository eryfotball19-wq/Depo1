extends Node2D
signal impact_happened(strength:float)
signal target_defeated(target:Node)
const Director=preload("res://scripts/monster_director.gd")
const AudioScript=preload("res://scripts/combat_audio.gd")
const DamageStyles=preload("res://scripts/damage_styles.gd")
const DamageNumber=preload("res://scripts/damage_number.gd")
const AimSolver=preload("res://scripts/aim_solver.gd")
const PROJECTILE_CAPACITY=96
const EFFECT_CAPACITY=192
const SPARK_CAPACITY=384
var hero:CharacterBody2D
var interface:CanvasLayer
var targets:Array[Node2D]=[]
var director:Node2D
var projectiles:Array[Dictionary]=[]
var effects:Array[Dictionary]=[]
var sparks:Array[Dictionary]=[]
var core:Node2D
var numbers:Node2D
var glow:Node2D
var audio:Node
var aim_scan_clock:float=0.0
var locked_serial:int=-1
var current_target:Node2D
var locked_target:Node2D
var auto_enabled:bool=true
var rng:=RandomNumberGenerator.new()
var total_hits:int=0
var projectile_misses:int=0
var effect_misses:int=0
var font: Font
var elapsed:float=0.
var damage_serial:int=0
var defense_enabled:bool=false
var defense_clock:float=.8
var defense_age:float=0.
var defense_active:bool=false
var defense_center:=Vector2.ZERO
var defense_target:Node2D
var defense_radius:float=82.
var defense_duration:float=.95
var active_projectiles:Array[Dictionary]=[]
var active_effects:Array[Dictionary]=[]
var active_sparks:Array[Dictionary]=[]
var free_projectiles:Array[Dictionary]=[]
var free_effects:Array[Dictionary]=[]
var free_sparks:Array[Dictionary]=[]
var collision_candidates:Array[Node2D]=[]
var shot_ray:=PhysicsRayQueryParameters2D.new()
var sight_ray:=PhysicsRayQueryParameters2D.new()
var quality_level:int=1
var visible_world:=Rect2(-10000,-10000,20000,20000)
var collision_tests:int=0
var sight_tests:int=0
var released_projectiles:int=0
var soft_glow:Texture2D
var visual_fraction:float=1.0
var energy_art:Node2D
var impact_art:Node2D
var prepared_release:Dictionary={}
var current_impact_fraction:float=-1.
var live_damage_labels:int=0
var damage_labels:Dictionary={}
const IMPACT_LIFE={"arrow":.56,"bolt":.48,"ice":.46,"fire":.38,"soul":.40,"lightning":.24,"dagger":.28,"star":.46}
var had_visuals:bool=false
var last_selected:Node2D
var stats_special_hits={"splash":0,"chain":0,"return":0,"pierce":0}
func setup(player:CharacterBody2D,hud:CanvasLayer)->void:
 process_physics_priority=20
 shot_ray.collision_mask=1;shot_ray.hit_from_inside=true
 sight_ray.collision_mask=1;sight_ray.hit_from_inside=true
 soft_glow=preload("res://scripts/battle_visuals.gd").radial_texture()
 font = hud.ui_bold
 DamageNumber.AtlasFont.warm_up(str(player.profile["kind"]));hero=player;interface=hud;y_sort_enabled=true;rng.seed=3003
 hero.character_changed.connect(func(index:int):
  var id:String=str(hero.catalog[index]["id"])
  for kind in DamageNumber.AtlasFont.catalog["kind_to_hero"]:
   if DamageNumber.AtlasFont.catalog["kind_to_hero"][kind]==id:DamageNumber.AtlasFont.for_kind(kind))
 director=Director.new();director.name="MonsterDirector";add_child(director);director.setup(hero,interface,get_parent().world);targets=director.enemies
 director.enemy_defeated.connect(on_monster_defeated)
 director.attack_executed.connect(on_monster_attack)
 director.attack_prepared.connect(func(at:Vector2,heavy:bool):
  if visible_world.has_point(at):audio.play_kind("boss_warn" if heavy else "enemy_warn"))
 for i in PROJECTILE_CAPACITY:projectiles.append({"active":false,"pos":Vector2.ZERO,"prev":Vector2.ZERO,"direction":Vector2.RIGHT,"speed":0.,"life":0.,"age":0.,"kind":"arrow","color":Color.WHITE,"damage":0.,"base_damage":0.,"critical":false,"radius":4.,"range":500.,"distance":0.,"hits":{},"remaining":1,"phase":"out","stats":{},"homing_target":null,"hit_count":0})
 for i in EFFECT_CAPACITY:effects.append({"active":false,"kind":"impact","style":"arrow","pos":Vector2.ZERO,"direction":Vector2.RIGHT,"age":0.,"life":.3,"color":Color.WHITE,"damage":0,"critical":false,"lane":0,"seed":0.,"points":PackedVector2Array(),"alternate":false,"radius":0.,"text":""})
 for i in SPARK_CAPACITY:sparks.append({"active":false,"pos":Vector2.ZERO,"velocity":Vector2.ZERO,"age":0.,"life":.2,"size":2.,"color":Color.WHITE})
 for item in projectiles:
  item["trail"]=PackedVector2Array();free_projectiles.append(item)
 for item in effects:free_effects.append(item)
 for item in sparks:free_sparks.append(item)
 glow=Node2D.new();glow.z_index=7;glow.name="SoftEffectGlow"
 var additive:=CanvasItemMaterial.new();additive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;glow.material=additive;glow.draw.connect(draw_glow);add_child(glow)
 core=Node2D.new();core.z_index=8;core.name="ProjectileAndImpactArt";core.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;core.draw.connect(draw_core);add_child(core)
 numbers=Node2D.new();numbers.z_index=9;numbers.name="BatchedDamageValues";numbers.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;numbers.draw.connect(draw_numbers);add_child(numbers)
 energy_art=preload("res://scripts/energy_renderer.gd").new();add_child(energy_art);energy_art.setup(self)
 impact_art=preload("res://scripts/impact_renderer.gd").new();add_child(impact_art);impact_art.setup(self)
 audio=AudioScript.new();add_child(audio);hero.attack_opportunity.connect(func():
  if auto_enabled:request_attack())
 hero.attack_released.connect(on_release);hero.combat_feedback.connect(on_hero_feedback)
 hero.release_resolver=prepare_release
func valid(target)->bool:return is_instance_valid(target) and target.is_inside_tree() and target.can_target()
func blocked()->bool:return interface.is_blocking() if interface.has_method("is_blocking") else interface.is_open
func visible_target(target:Node2D,from:Vector2)->bool:
 sight_ray.from=from;sight_ray.to=target.impact_position();sight_tests+=1
 return get_world_2d().direct_space_state.intersect_ray(sight_ray).is_empty()
func target_in_range(target,maximum:float)->bool:return valid(target) and hero.global_position.distance_squared_to(target.global_position)<=maximum*maximum and visible_target(target,hero.global_position+Vector2(0,-55))
func nearest_from(point:Vector2,maximum:float)->Node2D:
 var best:Node2D=null;var distance:float=maximum*maximum
 for target in targets:
  if not valid(target):continue
  var d:float=point.distance_squared_to(target.global_position)
  if d<distance and visible_target(target,point+Vector2(0,-55)):distance=d;best=target
 return best
func nearest_target(maximum:float)->Node2D:return nearest_from(hero.global_position,maximum)
func choose_target(maximum:float)->Node2D:
 return nearest_target(maximum)
func request_attack()->bool:
 if blocked() or not hero.can_auto_attack():return false
 var maximum:float=float(hero.profile["range"])
 # Validate identity every tick, expensive wall checks at 10 Hz and at release.
 var locked_ok:bool=valid(locked_target) and locked_target.spawn_serial==locked_serial
 if hero.attack_active:
  if not locked_ok or hero.global_position.distance_squared_to(locked_target.global_position)>pow(maximum+40.0,2):
   locked_target=choose_target(maximum)
   locked_serial=locked_target.spawn_serial if locked_target!=null else -1
   current_target=locked_target
  if valid(locked_target):
   if aim_scan_clock<=0.0:
    aim_scan_clock=.10
    # Commit to one valid target through the authored draw/release sequence.
    # Reacquire immediately if it dies or becomes obstructed; the next attack
    # chooses the nearest candidate again instead of swinging arms mid-draw.
    if not visible_target(locked_target,hero.muzzle_position()):
     locked_target=choose_target(maximum)
     locked_serial=locked_target.spawn_serial if locked_target!=null else -1
    current_target=locked_target
   if valid(locked_target):
    hold_body_aim(locked_target)
    hero.update_aim(aim_direction(locked_target,hero.muzzle_position()))
  return false
 if not valid(current_target):aim_scan_clock=0.0
 if aim_scan_clock<=0.0:
  current_target=choose_target(maximum);aim_scan_clock=.10
 if not valid(current_target):hero.release_automatic_aim();return false
 if hero.global_position.distance_squared_to(current_target.global_position)>maximum*maximum:return false
 var direction:Vector2=aim_direction(current_target,hero.muzzle_position())
 hold_body_aim(current_target)
 hero.update_aim(direction)
 var started:bool=hero.try_attack(direction)
 if started:locked_target=current_target;locked_serial=current_target.spawn_serial
 return started

func hold_body_aim(target:Node2D)->void:
 if is_instance_valid(hero.ranged_rig):
  hero.ranged_rig.hold_visual_aim(target.impact_position()-(hero.global_position+Vector2(0,-50)))

func aim_direction(target:Node2D,origin:Vector2)->Vector2:
 var offset:Vector2=target.impact_position()-origin
 if offset.length_squared()<16.:return hero.attack_direction
 var speed:float=maxf(1.0,float(hero.profile["speed"]))
 # Homing soul plasma points at the target; ballistic weapons solve interception.
 if bool(hero.combat_stats.get("homing",false)):return offset.normalized()
 return AimSolver.intercept(offset,target.velocity,speed,float(hero.profile["range"])/speed)

func prepare_release(index:int,fallback:Vector2)->Vector2:
 prepared_release.clear()
 var profile:Dictionary=hero.profile
 var origin:Vector2=hero.ranged_rig.predict_release_origin() if is_instance_valid(hero.ranged_rig) and hero.ranged_rig.has_method("predict_release_origin") else hero.muzzle_position(index)
 if not valid(locked_target) or locked_target.spawn_serial!=locked_serial or not target_in_range(locked_target,float(profile["range"])) or not visible_target(locked_target,origin):
  locked_target=choose_target(float(profile["range"]))
  locked_serial=locked_target.spawn_serial if locked_target!=null else -1
 if valid(locked_target) and is_instance_valid(hero.ranged_rig) and hero.ranged_rig.has_method("prepare_release_view"):
  hero.ranged_rig.prepare_release_view(locked_target.impact_position()-(hero.global_position+Vector2(0,-50)),locked_target.get_instance_id(),locked_serial)
  origin=hero.ranged_rig.predict_release_origin()
 prepared_release={"index":index,"frame":Engine.get_physics_frames(),"attack":hero.attacks_started,"valid":false}
 if not valid(locked_target) or not visible_target(locked_target,origin):return fallback
 var direction:Vector2=aim_direction(locked_target,origin)
 var count:int=int(hero.combat_stats["projectile_count"])
 direction=direction.rotated(deg_to_rad((index-(count-1)*.5)*2.2))
 prepared_release.merge({"valid":true,"origin":origin,"direction":direction,"target":locked_target,"serial":locked_serial},true)
 return direction

func on_release(index:int,direction:Vector2)->void:
 if blocked() or not hero.can_auto_attack():return
 # The hero resolves this once before committing the authored A2 hand/weapon pose.
 # Direct callers (legacy tests) retain a complete fallback, not a second aim solve.
 if prepared_release.get("index",-1)!=index or prepared_release.get("frame",-1)!=Engine.get_physics_frames() or prepared_release.get("attack",-1)!=hero.attacks_started:
  direction=prepare_release(index,direction)
 var solution:Dictionary=prepared_release;prepared_release={}
 if not solution.get("valid",false):return
 var profile:Dictionary=hero.profile;var kind:String=profile["kind"]
 var origin:Vector2=solution["origin"];direction=solution["direction"]
 var slot:=allocate_projectile()
 if slot.is_empty():return
 released_projectiles+=1;audio.play_kind(kind)
 slot["trail"]=PackedVector2Array([origin])
 slot["pos"]=origin;slot["prev"]=origin;slot["direction"]=direction;slot["speed"]=float(profile["speed"]);slot["range"]=float(profile["range"]);slot["distance"]=0.;slot["kind"]=kind;slot["color"]=profile["color"]
 slot["critical"]=rng.randf()<float(hero.combat_stats["crit"]);slot["base_damage"]=float(profile["damage"]);slot["damage"]=float(profile["damage"])*(float(hero.combat_stats["crit_power"]) if slot["critical"] else 1.)
 slot["age"]=0.;slot["life"]=4.2 if hero.combat_stats["returning"] else float(profile["range"])/float(profile["speed"])+.25
 slot["radius"]=11. if kind in ["fire","soul"] else (8. if kind in ["ice","lightning","star"] else 4.)
 slot["hits"].clear();slot["remaining"]=int(hero.combat_stats["pierce"])+1;slot["phase"]="out";slot["hit_count"]=0;slot["stats"]=hero.combat_stats;slot["homing_target"]=solution["target"];slot["homing_serial"]=solution["serial"]
 slot["birth_frame"]=Engine.get_physics_frames();slot["birth_fraction"]=hero.release_tick_fraction;slot["birth_update_pending"]=true
 var flash:=allocate_effect("muzzle",origin,kind,profile["color"],.06)
 if not flash.is_empty():
  flash["direction"]=direction;flash["local_hit"]=origin-hero.motion_root_current
  flash["birth_frame"]=Engine.get_physics_frames();flash["birth_fraction"]=hero.release_tick_fraction;flash["birth_age_pending"]=true
func allocate_projectile()->Dictionary:
 if free_projectiles.is_empty():projectile_misses+=1;return {}
 var item:Dictionary=free_projectiles.pop_back()
 item["active"]=true;item["birth_frame"]=-1;item["birth_fraction"]=0.;item["birth_update_pending"]=false;active_projectiles.append(item);return item
func allocate_effect(kind:String,position:Vector2,style:String,color:Color,lifetime:float)->Dictionary:
 if kind=="number" and live_damage_labels>=[16,24,32][quality_level]:return {}
 var budget:int=[72,128,EFFECT_CAPACITY][quality_level]
 if active_effects.size()>=budget or free_effects.is_empty():effect_misses+=1;return {}
 var item:Dictionary=free_effects.pop_back()
 item["active"]=true;item["kind"]=kind;item["style"]=style;item["pos"]=position;item["direction"]=Vector2.RIGHT;item["age"]=0.;item["life"]=lifetime;item["color"]=color;item["damage"]=0;item["critical"]=false;item["lane"]=0;item["seed"]=rng.randf()*TAU;item["alternate"]=false;item["points"]=PackedVector2Array();item["radius"]=0.;item["text"]="";item["target"]=null;item["target_serial"]=-1;item["local_hit"]=Vector2.ZERO;item["birth_frame"]=-1;item["birth_fraction"]=0.;item["birth_age_pending"]=false
 if current_impact_fraction>=0.:
  item["birth_frame"]=Engine.get_physics_frames();item["birth_fraction"]=current_impact_fraction;item["birth_age_pending"]=true
 item["label_key"]=""
 item["from_target"]=null;item["to_target"]=null;item["from_serial"]=-1;item["to_serial"]=-1
 if kind=="number":live_damage_labels+=1
 active_effects.append(item);return item
func emit_sparks(at:Vector2,direction:Vector2,color:Color,style:String)->void:
 # The painted impact already includes its chips/embers. Only fire sheds one
 # short ember; adding generic radial streaks to every hit obscures the body.
 var count:int=1 if style=="fire" and quality_level>0 else 0
 for i in count:
  if free_sparks.is_empty() or active_sparks.size()>=[64,144,SPARK_CAPACITY][quality_level]:break
  var spark:Dictionary=free_sparks.pop_back()
  spark["active"]=true;spark["pos"]=at;spark["age"]=0.;spark["life"]=rng.randf_range(.12,.23);spark["size"]=rng.randf_range(1.5,3.4);spark["velocity"]=Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(35,95)-direction*28;spark["color"]=color
  spark["birth_frame"]=Engine.get_physics_frames() if current_impact_fraction>=0. else -1;spark["birth_fraction"]=maxf(0.,current_impact_fraction);spark["birth_age_pending"]=current_impact_fraction>=0.
  active_sparks.append(spark)
func register_hit(target:Node2D,damage:float,direction:Vector2,style:String,color:Color,critical:bool=false,source_stats:Dictionary={},direct:bool=true,hit_position:Vector2=Vector2.INF)->int:
 if not valid(target):return 0
 var stats:Dictionary=hero.combat_stats if source_stats.is_empty() else source_stats;var at:Vector2=target.impact_position()
 if hit_position.is_finite():at=hit_position
 var local_hit:Vector2=at-target.global_position+Vector2(0,target.hop_height)
 target.last_hit_style=style;target.last_hit_color=color
 var actual:int=target.receive_damage(damage,direction,float(stats.get("armor_pen",0)),float(stats.get("knockback",0))*(1. if direct else .65),float(stats.get("slow",0)),float(stats.get("slow_time",0)))
 if actual<=0:return 0
 target.set_meta("hit_direction",direction)
 total_hits+=1
 var healed:float=hero.leech(actual,critical,direct,stats)
 if healed>0.05:
  var drain:=allocate_effect("drain",at,"soul",Color("8affd7"),.55)
  if not drain.is_empty():drain["direction"]=hero.global_position+Vector2(0,-55)
 var fx:=allocate_attached_impact(target,at,style,color)
 if not fx.is_empty():
  fx["direction"]=direction;fx["critical"]=critical;fx["target"]=target;fx["target_serial"]=target.spawn_serial;fx["local_hit"]=local_hit
 # Damage text belongs over the enemy, not the near edge of a swept contact.
 # The old wide lane could move a hit value back over the player's face.
 var label_key:String=str(target.get_instance_id())+":"+str(target.spawn_serial)+":"+style+":"+str(critical)
 var number:Dictionary=damage_labels.get(label_key,{})
 if not number.is_empty() and number["active"] and float(number["age"])<.08:
  number["damage"]+=actual
 else:
  number=allocate_effect("number",target.global_position+Vector2(0,-float(target.stats["height"])-20.-target.hop_height),style,Color.WHITE,.76 if critical else .64)
  if not number.is_empty():
   number["alternate"]=not direct;number["damage"]=actual;number["critical"]=critical;number["lane"]=damage_serial%3-1;damage_serial+=1
   number["label_key"]=label_key;damage_labels[label_key]=number
 emit_sparks(at,direction,color,style)
 audio.play_kind(style,true)
 if critical:impact_happened.emit(.65)
 return actual

func allocate_attached_impact(target:Node2D,at:Vector2,style:String,color:Color)->Dictionary:
 var existing:Array[Dictionary]=[]
 for effect in active_effects:
  if effect["active"] and effect["kind"]=="impact" and effect["style"]==style and effect["target"]==target and effect["target_serial"]==target.spawn_serial:existing.append(effect)
 var limit:int=2 if style in ["arrow","bolt","star"] else 1
 if existing.size()>=limit:
  var oldest:Dictionary=existing[0]
  for effect in existing:
   if float(effect["age"])>float(oldest["age"]):oldest=effect
  oldest["age"]=0.;oldest["pos"]=at;oldest["life"]=float(IMPACT_LIFE.get(style,.3))
  oldest["birth_frame"]=Engine.get_physics_frames() if current_impact_fraction>=0. else -1;oldest["birth_fraction"]=maxf(0.,current_impact_fraction);oldest["birth_age_pending"]=current_impact_fraction>=0.
  return oldest
 return allocate_effect("impact",at,style,color,float(IMPACT_LIFE.get(style,.3)))
func resolve_primary(item:Dictionary,target:Node2D)->void:
 var at:Vector2=target.impact_position();var stats:Dictionary=item["stats"]
 if register_hit(target,item["damage"],item["direction"],item["kind"],item["color"],item["critical"],stats,true,item.get("hit_position",Vector2.INF))<=0:return
 if item["phase"]=="return":stats_special_hits["return"]+=1
 elif item["hit_count"]>0:stats_special_hits["pierce"]+=1
 item["hit_count"]+=1
 var radius:float=float(stats.get("area_radius",0))
 if radius>0:
  var blast:=allocate_effect("blast",at,item["kind"],item["color"],.36)
  if not blast.is_empty():blast["radius"]=radius
  for other in targets:
   if other==target or not valid(other):continue
   if at.distance_squared_to(other.impact_position())<=radius*radius:
    register_hit(other,float(item["base_damage"])*float(stats.get("splash_ratio",.55)),(other.impact_position()-at).normalized(),item["kind"],item["color"],false,stats,false);stats_special_hits["splash"]+=1
 var visited:Array=[target];var last:Vector2=at
 for hop in int(stats.get("chain",0)):
  var nearest:Node2D=null;var distance:float=pow(float(stats["chain_range"]),2)
  for other in targets:
   if other in visited or not valid(other):continue
   var d:float=last.distance_squared_to(other.impact_position())
   if d<distance:distance=d;nearest=other
  if nearest==null:break
  visited.append(nearest);var next:Vector2=nearest.impact_position();var arc:=allocate_effect("arc",last,"lightning",item["color"],.14)
  if not arc.is_empty():
   var points:=PackedVector2Array();var side:Vector2=(next-last).normalized().orthogonal()
   for i in range(9):points.append(last.lerp(next,i/8.)+side*sin(i*2.7+float(arc["seed"]))*sin(PI*i/8.)*8)
   arc["points"]=points
   arc["from_target"]=visited[visited.size()-2];arc["to_target"]=nearest
   arc["from_serial"]=arc["from_target"].spawn_serial;arc["to_serial"]=nearest.spawn_serial
  register_hit(nearest,float(item["base_damage"])*pow(float(stats["chain_falloff"]),hop+1),(next-last).normalized(),"lightning",item["color"],false,stats,false);stats_special_hits["chain"]+=1;last=next
func begin_return(item:Dictionary)->void:item["phase"]="return";item["hits"].clear();item["remaining"]=int(item["stats"]["pierce"])+1
func update_projectile(item:Dictionary,delta:float)->void:
 if item.get("birth_update_pending",false):
  item["birth_update_pending"]=false
  if item.get("birth_frame",-1)==Engine.get_physics_frames():delta*=1.-float(item.get("birth_fraction",0.))
 if delta<=.000001:return
 var stats:Dictionary=item["stats"];var previous:Vector2=item["pos"];var speed:float=float(item["speed"])
 if item["phase"]=="return":
  var to_hand:Vector2=hero.global_position+Vector2(0,-48)-previous;speed*=1.22
  if to_hand.length()<=maxf(20,speed*delta):item["active"]=false;return
  item["direction"]=to_hand.normalized()
 elif bool(stats.get("homing",false)):
  var target=item["homing_target"]
  if not valid(target) or target.spawn_serial!=int(item.get("homing_serial",-1)):
   var best:float=220.*220.;target=null
   for candidate in targets:
    if not valid(candidate):continue
    var toward:Vector2=candidate.impact_position()-previous
    if toward.length_squared()<best and (item["direction"] as Vector2).dot(toward.normalized())>.80:
     best=toward.length_squared();target=candidate
   item["homing_target"]=target
   item["homing_serial"]=target.spawn_serial if valid(target) else -1
  if valid(target):
   var toward:Vector2=(target.impact_position()-previous).normalized()
   if (item["direction"] as Vector2).dot(toward)>.65:item["direction"]=(item["direction"] as Vector2).lerp(toward,1.-exp(-4.*delta)).normalized()
   else:item["homing_target"]=null
 var advance:float=speed*delta
 if item["phase"]=="out":advance=minf(advance,maxf(0,float(item["range"])-float(item["distance"])))
 var next:Vector2=previous+(item["direction"] as Vector2)*advance
 var wall:bool=false
 if previous.distance_squared_to(next)>.01:
  shot_ray.from=previous;shot_ray.to=next
  var collision:Dictionary=get_world_2d().direct_space_state.intersect_ray(shot_ray)
  if not collision.is_empty():next=collision["position"];wall=true
 item["prev"]=previous;item["pos"]=next;item["distance"]+=advance;item["age"]+=delta;item["life"]-=delta
 var trail:PackedVector2Array=item["trail"]
 trail.append(next)
 if trail.size()>9:trail.remove_at(0)
 item["trail"]=trail
 var bounds:=Rect2(previous,Vector2.ZERO).expand(next).grow(float(item["radius"])+50.0)
 director.query_rect(bounds,collision_candidates)
 for attempt in mini(collision_candidates.size(),int(item["remaining"])):
  if int(item["remaining"])<=0:break
  var first:Node2D=null;var along:float=INF
  for target in collision_candidates:
   if not valid(target) or item["hits"].get(target.get_instance_id(),-1)==target.spawn_serial:continue
   collision_tests+=1
   var impact:Vector2=target.impact_position()
   var radius:float=float(item["radius"])+target.impact_radius
   if impact.x < minf(previous.x,next.x)-radius or impact.x > maxf(previous.x,next.x)+radius or impact.y < minf(previous.y,next.y)-radius or impact.y > maxf(previous.y,next.y)+radius:continue
   var entry:float=swept_circle_entry(previous,next,impact,radius)
   if entry>=0.0 and entry<along:first=target;along=entry
  if first==null:break
  item["hit_position"]=previous.lerp(next,along)
  item["hits"][first.get_instance_id()]=first.spawn_serial
  var start_fraction:float=float(item.get("birth_fraction",0.)) if item.get("birth_frame",-1)==Engine.get_physics_frames() else 0.
  current_impact_fraction=lerpf(start_fraction,1.,along)
  resolve_primary(item,first);current_impact_fraction=-1.;item["remaining"]-=1
  if item["remaining"]<=0:
   if bool(stats.get("returning",false)):
    if item["phase"]=="out":begin_return(item)
   else:item["active"]=false
   break
 if wall and item["active"]:
  allocate_effect("impact",next,item["kind"],item["color"],.20)
  if bool(stats.get("returning",false)) and item["phase"]=="out":begin_return(item)
  else:item["active"]=false
 if not item["active"]:return
 if float(item["life"])<=0:item["active"]=false
 elif item["phase"]=="out" and float(item["distance"])>=float(item["range"]):
  if bool(stats.get("returning",false)):begin_return(item)
  else:item["active"]=false
func set_defense_enabled(value:bool)->void:defense_enabled=value;defense_active=false;defense_clock=.8
func update_defense(delta:float)->void:
 if not defense_enabled:return
 if defense_active:
  if not valid(defense_target):defense_active=false;defense_clock=1;return
  defense_age+=delta*defense_target.slow_factor()
  if defense_age>=defense_duration:
   defense_active=false;defense_clock=2.4;var burst:=allocate_effect("blast",defense_center,"fire",Color("ee916c"),.3)
   if not burst.is_empty():burst["radius"]=defense_radius
   if hero.global_position.distance_squared_to(defense_center)<=defense_radius*defense_radius:hero.take_damage(14,rng.randf())
 else:
  defense_clock-=delta
  if defense_clock<=0:
   var target:=nearest_target(720)
   if target!=null:defense_target=target;defense_center=hero.global_position;defense_age=0;defense_active=true
   else:defense_clock=.5
func _physics_process(delta:float)->void:
 if hero==null or blocked():return
 elapsed+=delta;aim_scan_clock=maxf(0.0,aim_scan_clock-delta)
 if current_target!=last_selected:
  if is_instance_valid(last_selected):last_selected.selected=false
  last_selected=current_target
  if is_instance_valid(last_selected):last_selected.selected=true
 update_defense(delta)
 for i in range(active_projectiles.size()-1,-1,-1):
  var item:Dictionary=active_projectiles[i]
  if item["active"]:update_projectile(item,delta)
  if not item["active"]:
   active_projectiles[i]=active_projectiles.back();active_projectiles.pop_back();free_projectiles.append(item)
 age_pool(active_effects,free_effects,delta)
 age_pool(active_sparks,free_sparks,delta)

func age_pool(active:Array[Dictionary],free:Array[Dictionary],delta:float)->void:
 for i in range(active.size()-1,-1,-1):
  var item:Dictionary=active[i]
  var age_delta:float=delta
  if item.get("birth_age_pending",false):
   item["birth_age_pending"]=false
   if item.get("birth_frame",-1)==Engine.get_physics_frames():age_delta*=1.-float(item.get("birth_fraction",0.))
  item["age"]+=age_delta
  if not item["active"] or item["age"]>=item["life"]:
   if item.get("kind","")=="number":
    live_damage_labels=maxi(0,live_damage_labels-1)
    var key:String=item.get("label_key","")
    if damage_labels.get(key,{})==item:damage_labels.erase(key)
   item["active"]=false;active[i]=active.back();active.pop_back();free.append(item)

func on_hero_feedback(kind:String,value:float)->void:
 var color:=Color("9ff1c3") if kind=="heal" else (Color("c1e8ff") if kind=="dodge" else Color("ffb49a"))
 var fx:=allocate_effect("feedback",hero.global_position+Vector2(0,-115),"soul",color,.75)
 if not fx.is_empty():fx["text"]="+"+("%.1f"%value).trim_suffix(".0").replace(".",",") if kind=="heal" else ("KAÇINDI" if kind=="dodge" else "−%d"%roundi(value))
func clear_transients()->void:
 for item in projectiles:item["active"]=false;item["hits"].clear()
 for item in effects:item["active"]=false
 for item in sparks:item["active"]=false
 active_projectiles.clear();active_effects.clear();active_sparks.clear()
 free_projectiles.assign(projectiles);free_effects.assign(effects);free_sparks.assign(sparks)
 defense_active=false;defense_clock=.8;aim_scan_clock=0.0;locked_serial=-1;current_target=null;locked_target=null;prepared_release.clear();current_impact_fraction=-1.;damage_labels.clear();live_damage_labels=0
 if is_instance_valid(core):core.queue_redraw();glow.queue_redraw();numbers.queue_redraw()
func reset_targets()->void:
 if is_instance_valid(director):director.reset()
func on_monster_attack(at:Vector2,radius:float)->void:
 var heavy_hit := radius >= 100.0
 if visible_world.has_point(at):audio.play_kind("boss_strike" if heavy_hit else "enemy_strike")
 var effect := allocate_effect("blast" if heavy_hit else "enemy_strike", at, "fire", Color("ff9d63"), 0.29 if heavy_hit else 0.20)
 if not effect.is_empty():effect["radius"]=radius
func on_monster_defeated(enemy:Node)->void:
 var effect:=allocate_effect("death",enemy.impact_position(),enemy.last_hit_style,enemy.last_hit_color,.48)
 if not effect.is_empty():effect["radius"]=54. if enemy.kind=="thorn_brute" else 38.
 impact_happened.emit(2.8 if enemy.kind=="thorn_brute" else 1.3)
 target_defeated.emit(enemy)
func live_projectiles()->int:
 var count:int=0
 for item in projectiles:
  if item["active"]:count+=1
 return count
func _process(_delta:float)->void:
 visual_fraction=1.0 if blocked() or hero.frozen or not ProjectSettings.get_setting("physics/common/physics_interpolation",false) else Engine.get_physics_interpolation_fraction()
 for effect in active_effects:
  if effect["kind"]=="arc":
   var from=effect.get("from_target");var to=effect.get("to_target")
   if is_instance_valid(from) and is_instance_valid(to) and from.enabled and to.enabled and from.spawn_serial==effect.get("from_serial",-1) and to.spawn_serial==effect.get("to_serial",-1):
    var start:Vector2=from.visual_hit_position(Vector2(0,-float(from.stats["height"])*.45),visual_fraction)
    var end:Vector2=to.visual_hit_position(Vector2(0,-float(to.stats["height"])*.45),visual_fraction)
    var points:=PackedVector2Array();var side:Vector2=(end-start).normalized().orthogonal()
    for i in 7:points.append(start.lerp(end,i/6.)+side*sin(i*2.7+float(effect["seed"]))*sin(PI*i/6.)*4.)
    effect["points"]=points;effect["pos"]=start
   elif effect.get("from_serial",-1)>=0:effect["active"]=false
   continue
  if effect["kind"]=="muzzle":
   effect["pos"]=(hero.motion_root_previous as Vector2).lerp(hero.motion_root_current,visual_fraction)+effect["local_hit"];continue
  if effect["kind"]!="impact":continue
  var target=effect.get("target")
  if is_instance_valid(target) and target.enabled and target.spawn_serial==effect.get("target_serial",-1):
   effect["pos"]=target.visual_hit_position(effect["local_hit"],visual_fraction) if target.has_method("visual_hit_position") else (target.render_ground(visual_fraction) if target.has_method("render_ground") else target.global_position)+effect["local_hit"]-Vector2(0,target.hop_height)
  elif effect.get("target_serial",-1)>=0:effect["active"]=false
 if not active_projectiles.is_empty() or not active_effects.is_empty() or not active_sparks.is_empty() or hero.attack_active or defense_active:
  core.queue_redraw();glow.queue_redraw();numbers.queue_redraw();had_visuals=true
 elif had_visuals:
  core.queue_redraw();glow.queue_redraw();numbers.queue_redraw();had_visuals=false
func projectile_render_position(item:Dictionary)->Vector2:
 var fraction:float=visual_fraction
 if item.get("birth_frame",-1)==Engine.get_physics_frames():fraction=clampf((fraction-float(item["birth_fraction"]))/maxf(.00001,1.-float(item["birth_fraction"])),0.,1.)
 return (item["prev"] as Vector2).lerp(item["pos"],fraction)
func visual_item_visible(item:Dictionary)->bool:
 return item["active"] and (item.get("birth_frame",-1)!=Engine.get_physics_frames() or visual_fraction>=float(item.get("birth_fraction",0.)))
func render_age(item:Dictionary)->float:
 return maxf(0.,float(item["age"])-(1.-visual_fraction)*get_physics_process_delta_time())
func tint(color:Color,alpha:float)->Color:return Color(color.r,color.g,color.b,clampf(alpha,0,1))
func kite(canvas:Node2D,center:Vector2,direction:Vector2,length:float,width:float,color:Color)->void:
 # Subpixel tail facets cannot be triangulated reliably at large world coords.
 if absf(length)<.75 or absf(width)<.18 or direction.length_squared()<.0001 or color.a<.003:return
 var side:=direction.orthogonal();canvas.draw_colored_polygon(PackedVector2Array([center+direction*length*.6,center+side*width,center-direction*length*.4,center-side*width]),color)

func draw_glow() -> void:
 if quality_level==0:return
 if hero.attack_active and hero.attack_age < float(hero.profile["windup"]) and hero.profile["kind"] in ["fire","soul","ice","lightning"]:
  var progress:float=hero.attack_age/maxf(.001,float(hero.profile["windup"]))
  var charge_at:Vector2=hero.ranged_rig.render_muzzle()
  var charge_size:float=lerpf(9.,14.,progress)
  glow.draw_texture_rect(soft_glow,Rect2(charge_at-Vector2.ONE*charge_size,Vector2.ONE*charge_size*2.),false,tint(hero.profile["color"],lerpf(.10,.25,progress)))
 for effect in active_effects:
  if not visual_item_visible(effect) or not visible_world.grow(90).has_point(effect["pos"]): continue
  var t: float = render_age(effect)/float(effect["life"])
  var fade: float = pow(1.0-t,1.5)
  var color: Color = effect["color"]
  match str(effect["kind"]):
   "death":
    var radius:float=lerpf(14.,38.,t)
    glow.draw_texture_rect(soft_glow,Rect2((effect["pos"] as Vector2)-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint(color,.20*fade))
   "drain":glow.draw_circle(drain_point(effect,t),10,tint(color,.25*fade),true,-1,true)
   "arc":
    if effect["points"].size()>1:glow.draw_polyline(effect["points"],tint(color,.2*fade),10,true)
   "blast":
    if effect["style"] != "ice":
     var r:float=lerpf(15.,minf(38.,float(effect["radius"])),t)
     glow.draw_texture_rect(soft_glow,Rect2((effect["pos"] as Vector2)-Vector2.ONE*r,Vector2.ONE*r*2.),false,tint(color,.22*fade))

func draw_core() -> void:
 for item in active_projectiles:
  if not visual_item_visible(item) or not visible_world.has_point(item["pos"]): continue
  var p: Vector2 = projectile_render_position(item)
  var direction: Vector2 = item["direction"]
  var side := direction.orthogonal()
  var color: Color = item["color"]
  var kind: String = item["kind"]
  var age: float = item["age"]
  if kind in ["fire","ice","soul","lightning"]:continue
  var trail:PackedVector2Array=item["trail"]
  var line:=PackedVector2Array();var inks:=PackedColorArray()
  var max_length:float=36. if kind=="bolt" else 28.
  for i in trail.size():
   if trail[i].distance_squared_to(p)>max_length*max_length:continue
   line.append(trail[i]);inks.append(tint(color,.14*float(i+1)/maxi(1,trail.size())))
  if line.size()>1:
   line[line.size()-1]=p
   core.draw_polyline_colors(line,inks,.8,true)
  match kind:
   "arrow","bolt":
    var full_length:float=34. if kind=="arrow" else 27.
    var visible_travel:float=float(item["distance"])
    if not trail.is_empty():visible_travel=minf(visible_travel,p.distance_to(trail[0]))
    var length:float=minf(full_length,visible_travel+2.)
    core.draw_line(p-direction*length,p,Color(0.20,0.13,0.07),3.6,true)
    core.draw_line(p-direction*length,p,Color(0.96,0.86,0.55),1.6,true)
    kite(core,p,direction,15,4.5,Color(0.91,0.98,0.91))
    if visible_travel>full_length*.6:
     var tail := p-direction*(length-3)
     core.draw_line(tail,tail-direction*7+side*5,color,3,true)
     core.draw_line(tail,tail-direction*7-side*5,color,3,true)
   "dagger":
    var blade_dir := direction.rotated(sin(age*19.0)*0.14)
    kite(core,p,blade_dir,30,5.2,Color(0.29,0.31,0.45))
    kite(core,p+blade_dir*2,blade_dir,27,3.3,Color(0.94,0.91,1.0))
    core.draw_line(p-blade_dir*13,p-blade_dir*22,Color(0.31,0.15,0.42),4,true)
    core.draw_line(p-blade_dir*12-side*6,p-blade_dir*12+side*6,Color(0.84,0.72,0.97),2.5,true)
   "star":
    var points := PackedVector2Array()
    for i in range(8):
     var a := age*24+float(i)*PI/4
     var r: float = 13 if i%2==0 else 4
     points.append(p+Vector2(cos(a),sin(a))*r)
    core.draw_colored_polygon(points,Color(0.91,0.94,0.98))
    core.draw_polyline(points,tint(color,0.65),1.3,true)
    core.draw_circle(p,2.4,Color(0.12,0.16,0.23),true,-1,true)
 for effect in active_effects:
  if not visual_item_visible(effect) or not visible_world.grow(90).has_point(effect["pos"]): continue
  var t: float = render_age(effect)/float(effect["life"])
  var fade: float = pow(1.0-t,1.35)
  var color: Color = effect["color"]
  var position: Vector2 = effect["pos"]
  var kind: String = effect["kind"]
  var style: String = effect["style"]
  if kind == "death":
   var burst_radius:float=lerpf(7.,32.,t)
   for i in (4 if quality_level==0 else 6):
    var ray_dir:=Vector2.RIGHT.rotated(i*TAU/6.+float(effect["seed"]))
    kite(core,position+ray_dir*burst_radius,ray_dir,lerpf(11.,2.,t),2.,tint(color,.75*fade))
  elif kind == "drain":
   var end:Vector2=hero.global_position+Vector2(0,-55)
   var at:Vector2=drain_point(effect,t)
   core.draw_circle(at,4.*fade+1,tint(color,fade),true,-1,true)
   core.draw_arc(at,9,0,TAU*t,16,tint(Color.WHITE,.6*fade),1.4,true)
  elif kind == "feedback":
   var at:Vector2=position+Vector2(0,-t*36)
   core.draw_string_outline(font,at,str(effect["text"]),HORIZONTAL_ALIGNMENT_LEFT,-1,23,4,tint(Color("12241e"),fade))
   core.draw_string(font,at,str(effect["text"]),HORIZONTAL_ALIGNMENT_LEFT,-1,23,tint(color,fade))
  elif kind == "arc":
   if effect["points"].size()>1:
    core.draw_polyline(effect["points"],tint(color,fade),3.3,true)
    core.draw_polyline(effect["points"],tint(Color.WHITE,fade),1.1,true)
  elif kind == "enemy_strike":
   for i in range(-1, 2):
    var at := position + Vector2(i * 8.0, 0) * (1.0 + t)
    core.draw_line(at - Vector2(5, -7) * fade, at + Vector2(5, -7) * fade, tint(color, fade), 2.0, true)
  elif kind == "blast":
   if style == "ice":
    var shard_reach := minf(float(effect["radius"]), 40.0)
    var count:int=4 if quality_level==0 else 6
    for i in count:
     var ray := Vector2.RIGHT.rotated(i * TAU / float(count) + float(effect["seed"]))
     kite(core, position + ray * lerpf(12.0, shard_reach, t), ray, lerpf(14.0, 3.0, t), 2.8, tint(Color("b8f6ff"), fade))
   else:
    # A compact burst marks the actual splash; no repeated circles across the floor.
    var radius:float=lerpf(5.,minf(34.,float(effect["radius"])),t)
    for i in (3 if quality_level==0 else 4):
     var ray:=Vector2.RIGHT.rotated(float(i)*TAU/4.+float(effect["seed"]))
     var center:Vector2=position+ray*radius+Vector2(0,-t*8.)
     kite(core,center,Vector2.UP+ray*.45,lerpf(17.,3.,t),lerpf(5.,1.,t),tint(color,.8*fade))
  elif kind == "impact":continue # Shared painted atlas renderer owns attached impacts.
  elif kind == "muzzle":draw_weapon_muzzle(core,effect,t)
 var spark_lines:=PackedVector2Array();var spark_inks:=PackedColorArray()
 for spark in active_sparks:
  if not visual_item_visible(spark): continue
  var age: float = render_age(spark)
  var t: float = age/float(spark["life"])
  var velocity: Vector2 = spark["velocity"]
  var p: Vector2 = spark["pos"]+velocity*age/(1.0+age*4.0)+Vector2(0,25*age*age)
  var length: float = float(spark["size"])*(2.8-1.6*t)
  spark_lines.append(p-velocity.normalized()*length);spark_lines.append(p)
  spark_inks.append(tint(spark["color"],1.0-t))
 if not spark_lines.is_empty():core.draw_multiline_colors(spark_lines,spark_inks,1.5,true)

func draw_numbers()->void:
 # Keep same-style textured digits consecutive, away from untextured impact geometry.
 for effect in active_effects:
  if not visual_item_visible(effect) or effect["kind"]!="number" or not visible_world.grow(180).has_point(effect["pos"]):continue
  var t:float=render_age(effect)/float(effect["life"])
  var p:Vector2=effect["pos"]+Vector2(float(effect["lane"])*16.,-t*28.-(10. if effect["critical"] else 0.))
  DamageNumber.draw(numbers,p,int(effect["damage"]),str(effect["style"]),bool(effect["critical"]),t,1.-smoothstep(.62,1.,t),.70 if effect["alternate"] else 1.,font)

func draw_weapon_muzzle(canvas:Node2D,effect:Dictionary,t:float)->void:
 var at:Vector2=effect["pos"];var direction:Vector2=effect["direction"];var color:Color=effect["color"];var style:String=effect["style"]
 var fade:float=pow(maxf(0.,1.-t),2.)
 if style=="arrow":return # A bow has no powder flash; the painted hand/string release carries it.
 elif style=="bolt":
  kite(canvas,at+direction*2.,direction,6.*fade,1.5*fade,tint(Color("fff4d2"),fade*.7))
 elif style in ["ice","fire","soul","lightning"]:
  kite(canvas,at,direction,lerpf(8.,3.,t),2.*fade,tint(Color.WHITE,fade*.75))
 else:return

func drain_point(effect:Dictionary,progress:float)->Vector2:
 var end:Vector2=hero.global_position+Vector2(0,-55)
 return (effect["pos"] as Vector2).lerp(end,smoothstep(0,1,progress))+Vector2(0,-sin(PI*progress)*42.)

func swept_circle_entry(from:Vector2,to:Vector2,center:Vector2,radius:float)->float:
 var offset:Vector2=from-center
 var c:float=offset.length_squared()-radius*radius
 if c<=0.0:return 0.0
 var travel:Vector2=to-from
 var a:float=travel.length_squared()
 if a<.000001:return -1.0
 var b:float=offset.dot(travel)
 var discriminant:float=b*b-a*c
 if discriminant<0.0:return -1.0
 var t:float=(-b-sqrt(discriminant))/a
 return t if t>=0.0 and t<=1.0 else -1.0
