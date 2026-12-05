extends Node2D
signal enemy_defeated(enemy:Node)
signal attack_executed(at:Vector2,radius:float)
signal attack_prepared(at:Vector2,heavy:bool)
signal chapter_completed()
var stage_spec:Dictionary={}
var tower_spec:Dictionary={}
var wave:int=1
var boss:Node2D
var boss_spawned:bool=false
var mini_boss:Node2D
var mini_boss_spawned:bool=false
var completed:bool=false
const Monster=preload("res://scripts/monster.gd")
const Flow=preload("res://scripts/flow_field.gd")
const CELL:float=112.
const CAPACITY:int=96
var enemies:Array[Node2D]=[]
var hero:CharacterBody2D
var interface:CanvasLayer
var world:Node2D
var flow:RefCounted
var heavy_flow:RefCounted
var boss_flow:RefCounted
var elapsed:float=0.
var spawn_clock:float=0.
var grid_clock:float=0.
var crowd_stuck_clock:float=0.
var crowd_assist_left:float=0.
var crowd_releases:int=0
var kills:int=0
var alive_count:int=0
var spawning:bool=true
var buckets:Dictionary={}
var neighbor_buckets:Dictionary={}
var nearby:Array[Node2D]=[]
var rng:=RandomNumberGenerator.new()
var impact_buckets:Dictionary={}
var separation_checks:int=0
var query_checks:int=0
var visible_world:=Rect2()
var status_art:Node2D
func setup(player:CharacterBody2D,hud:CanvasLayer,map:Node2D)->void:
 process_physics_priority=10
 hero=player;interface=hud;world=map;rng.seed=540054;flow=Flow.new();flow.build(world);heavy_flow=Flow.new();heavy_flow.build(world,38.0);boss_flow=Flow.new();boss_flow.build(world,48.0);y_sort_enabled=true
 var art:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/monsters/catalog.json"))
 status_art=preload("res://scripts/enemy_status_batch.gd").new();add_child(status_art);status_art.setup(self)
 for i in CAPACITY:
  var kind:String="moss_slime" if i<44 else ("thorn_wolf" if i<80 else "thorn_brute")
  var actor:=Monster.new();actor.name=kind+"_"+str(i);add_child(actor);actor.setup(kind,art[kind]);actor.process_physics_priority=0;actor.defeated.connect(on_defeated);actor.attack_executed.connect(func(at:Vector2,radius:float):attack_executed.emit(at,radius));enemies.append(actor)
  actor.attack_prepared.connect(func(at:Vector2,heavy:bool):attack_prepared.emit(at,heavy));actor.status_batched=true
 reset()
func reset()->void:
 elapsed=0;grid_clock=0.;crowd_stuck_clock=0.;crowd_assist_left=0.;crowd_releases=0;spawn_clock=1.2;kills=0;alive_count=0;spawning=true;wave=1;boss=null;boss_spawned=false;mini_boss=null;mini_boss_spawned=false;completed=false
 for enemy:Monster in enemies:enemy.deactivate()
 flow.update(1.,hero.global_position);heavy_flow.update(1.,hero.global_position);boss_flow.update(1.,hero.global_position)
 for i in range(12):
  spawn_one("thorn_wolf" if i % 3 == 0 else "moss_slime", true)
func spawn_one(kind:String,initial:bool=false,for_boss:bool=false)->bool:
 var actor:Node2D=null
 for enemy:Monster in enemies:
  if not for_boss and (enemy==enemies.back() or enemy==enemies[79]):continue
  if enemy.kind==kind and not enemy.enabled:actor=enemy;break
 if actor==null:return false
 var navigation:RefCounted=boss_flow if for_boss and kind=="thorn_brute" else (heavy_flow if kind=="thorn_brute" or for_boss else flow)
 # An unused clearance field need not follow every player cell. Refresh it
 # before its first spawn query instead of rebuilding three BFS grids always.
 navigation.update(.2,hero.global_position)
 var at:=Vector2.ZERO;var found:bool=false
 # Preferred ring first. Tower arenas are much smaller than the open forest, so
 # fall back to closer rings rather than silently skipping the spawn (a skipped
 # guardian would leave the chapter impossible to finish).
 var rings:Array=[Vector2(370,600)] if initial else [Vector2(560,880),Vector2(380,620),Vector2(260,440)]
 for ring:Vector2 in rings:
  for attempt in range(40):
   var angle:float=rng.randf()*TAU;var radius:float=rng.randf_range(ring.x,ring.y)
   at=hero.global_position+Vector2.RIGHT.rotated(angle)*radius
   if not world.walk_rect.grow(-40).has_point(at) or not navigation.position_free(at):continue
   var c:Vector2i=navigation.cell(at)
   if navigation.distance[c.y*navigation.WIDTH+c.x]<0:continue
   found=true;break
  if found:break
 if not found:return false
 actor.spawn(at,minf(2.4,1.+elapsed/360.));apply_stage_actor(actor,"normal_1" if kind=="moss_slime" else ("normal_2" if kind=="thorn_wolf" else "elite"));alive_count+=1;return true
func on_defeated(enemy:Node)->void:
 alive_count=maxi(0,alive_count-1);kills+=1;enemy_defeated.emit(enemy)
 if enemy.is_boss and enemy.boss_role=="guardian":
  completed=true;spawning=false
  for other in enemies:
   if other!=enemy:other.deactivate()
  alive_count=0;chapter_completed.emit()
func rebuild_grid()->void:
 for list in buckets.values():list.clear()
 for enemy:Monster in enemies:
  if not enemy.can_target():continue
  var c:=Vector2i(floori(enemy.position.x/CELL),floori(enemy.position.y/CELL))
  if not buckets.has(c):buckets[c]=[]
  buckets[c].append(enemy)
 # Build each occupied cell's candidate list once, not nine dictionary lookups
 # and nested iterators for every monster. 112 > even two boss radii + margin (106).
 for list in neighbor_buckets.values():list.clear()
 for cell in buckets:
  if buckets[cell].is_empty():continue
  if not neighbor_buckets.has(cell):neighbor_buckets[cell]=[]
  var candidates:Array=neighbor_buckets[cell]
  for y in range(-1,2):
   for x in range(-1,2):
    var key:Vector2i=cell+Vector2i(x,y)
    if buckets.has(key):candidates.append_array(buckets[key])
func separation(enemy:Monster)->Vector2:
 var c:=Vector2i(floori(enemy.position.x/CELL),floori(enemy.position.y/CELL))
 var force:=Vector2.ZERO
 enemy.crowd_brake=1.0
 # A just-crossed cell may not have an occupied center at the cached grid tick.
 # Build that rare candidate list from the same 3x3 neighborhood, preserving coverage.
 var candidates:Array=neighbor_buckets.get(c,[])
 if candidates.is_empty():
  for y in range(-1,2):
   for x in range(-1,2):
    var key:Vector2i=c+Vector2i(x,y)
    if buckets.has(key):candidates.append_array(buckets[key])
 for other:Monster in candidates:
  if other==enemy or not other.alive or not other.enabled or other.state=="emerge":continue
  separation_checks+=1
  var offset:Vector2=enemy.position-other.position
  var contact:float=enemy.radius+other.radius
  var limit:float=contact+20.0;var d2:float=offset.length_squared()
  if d2>=limit*limit:continue
  var d:float=sqrt(d2)
  var push:Vector2=offset/maxf(.001,d) if d>.001 else Vector2.RIGHT.rotated(float(enemy.get_instance_id()%100)*.0628)
  var mass_ratio:float=float(other.stats["mass"])/float(enemy.stats["mass"])
  force+=push*(1.-d/limit)*minf(3.0,mass_ratio)*1.7
  if mass_ratio>=.35 and (-push).dot(enemy.nav_direction)>.25:
   enemy.crowd_brake=minf(enemy.crowd_brake,clampf((d-contact*.8)/(contact*.65),.04,1.0))
 return force.limit_length(1.65)
func _physics_process(delta:float)->void:
 if not is_instance_valid(hero) or interface.is_blocking() or hero.current_health<=0 or completed:return
 elapsed+=delta;wave=mini(3,1+int(elapsed/35.));flow.update(delta,hero.global_position)
 grid_clock-=delta
 if grid_clock<=0.:grid_clock=.05;rebuild_grid()
 if elapsed>=65. and not mini_boss_spawned:spawn_alpha()
 if elapsed>=105. and not boss_spawned:spawn_boss()
 var attacking:int=0
 var boss_alive:bool=(is_instance_valid(boss) and boss.alive) or (is_instance_valid(mini_boss) and mini_boss.alive)
 var boss_attacking:bool=false
 var heavy_navigation_needed:bool=false
 var guardian_navigation_needed:bool=false
 for enemy:Monster in enemies:
  if not enemy.enabled or not enemy.alive:continue
  if enemy.boss_role=="guardian":guardian_navigation_needed=true
  elif enemy.kind=="thorn_brute" or enemy.is_boss:heavy_navigation_needed=true
  if enemy.state in ["windup","active"]:
   if enemy.is_boss:boss_attacking=true
   else:attacking+=1
 if heavy_navigation_needed:heavy_flow.update(delta,hero.global_position)
 if guardian_navigation_needed:boss_flow.update(delta,hero.global_position)
 var attack_limit:int=2 if boss_alive else 5
 var camera:Camera2D=get_viewport().get_camera_2d()
 var screen:Vector2=get_viewport_rect().size/(camera.zoom if camera!=null else Vector2.ONE)
 var view_center:Vector2=camera.get_screen_center_position() if camera!=null else hero.global_position
 var attack_view:Rect2=Rect2(view_center-screen*.5,screen).grow(-45.)
 for enemy:Monster in enemies:
  if not enemy.enabled:continue
  if enemy.alive and not enemy.is_boss and enemy.position.distance_squared_to(hero.position)>1750.*1750.:enemy.deactivate();alive_count=maxi(0,alive_count-1);continue
  enemy.nav_clock-=delta
  enemy.crowd_clock-=delta
  if enemy.alive and enemy.crowd_clock<=0:
   enemy.crowd_clock=.08 if enemy.position.distance_squared_to(hero.position)<500.0*500.0 else .16
   enemy.crowd_force=separation(enemy) if enemy.can_target() else Vector2.ZERO
  if enemy.alive and enemy.nav_clock<=0:
   enemy.nav_clock=.10
   var navigation:RefCounted=boss_flow if enemy.boss_role=="guardian" else (heavy_flow if enemy.kind=="thorn_brute" or enemy.is_boss else flow)
   enemy.nav_direction=navigation.direction(enemy.position,hero.global_position)
  enemy.attack_permission=attack_view.has_point(enemy.global_position) and (not boss_attacking if enemy.is_boss else attacking<attack_limit)
  var was_chasing:bool=enemy.state=="chase"
  enemy.render_previous=enemy.render_current
  enemy.manual_update(delta,hero,enemy.nav_direction,enemy.crowd_force)
  enemy.render_current=enemy.global_position
  if was_chasing and enemy.state=="windup":
   if enemy.is_boss:boss_attacking=true
   else:attacking+=1
 relieve_crowd(delta)
 rebuild_impact_grid()
 if not spawning:return
 spawn_clock-=delta
 if spawn_clock<=0:
  spawn_clock=maxf(.60,1.05-elapsed*.0025)
  var cap:int=18 if boss_alive else (28+12*(wave-1))
  var batch_size:int=2
  for i in batch_size:
   if alive_count>=cap:break
   var roll:float=rng.randf();spawn_one("thorn_brute" if elapsed>22 and roll>.82 else ("thorn_wolf" if roll>.46 else "moss_slime"))

func spawn_boss()->bool:
 var before:Array=[]
 for enemy:Monster in enemies:
  if enemy.kind=="thorn_brute" and not enemy.enabled:before.append(enemy)
 if before.is_empty():return false
 if not spawn_one("thorn_brute",false,true):return false
 for enemy in before:
  if enemy.enabled:
   boss=enemy;boss.promote_boss();apply_stage_actor(boss,"boss" if bool(stage_spec.get("final_boss",true)) else "elite",true);boss_spawned=true;return true
 return false

func relieve_crowd(delta:float)->void:
 # A lone enemy still blocks. Three small bodies cannot pin moving input
 # indefinitely; bosses/heavies and committed attacks are never displaced.
 crowd_assist_left=maxf(0.,crowd_assist_left-delta)
 if hero.input_direction.length_squared()<.1:
  crowd_stuck_clock=0.;crowd_assist_left=0.;return
 if crowd_assist_left<=0.:
  if hero.actual_velocity.length_squared()>pow(hero.movement_speed*.30,2):crowd_stuck_clock=0.;return
  crowd_stuck_clock+=delta
  if crowd_stuck_clock<.16:return
 var contacts:int=0
 for enemy:Monster in enemies:
  if enemy.alive and not enemy.is_boss and enemy.kind!="thorn_brute" and enemy.global_position.distance_squared_to(hero.global_position)<pow(enemy.radius+36.,2):contacts+=1
 if contacts>=3:crowd_assist_left=.8
 if crowd_assist_left<=0.:return
 var released:bool=false
 for enemy:Monster in enemies:
  if not enemy.alive or enemy.is_boss or enemy.kind=="thorn_brute" or enemy.state not in ["chase","patrol","notice","recover"]:continue
  var offset:Vector2=enemy.global_position-hero.global_position
  if offset.length_squared()>=pow(enemy.radius+36.,2):continue
  var away:Vector2=offset.normalized() if offset.length_squared()>.01 else hero.input_direction.orthogonal()
  enemy.push_velocity=(enemy.push_velocity+away*75.).limit_length(190.)
  released=true
 if released:crowd_releases+=1

func rebuild_impact_grid()->void:
 for list in impact_buckets.values():list.clear()
 for enemy:Monster in enemies:
  if not enemy.can_target():continue
  var at:Vector2=enemy.impact_position()
  var c:=Vector2i(floori(at.x/CELL),floori(at.y/CELL))
  if not impact_buckets.has(c):impact_buckets[c]=[]
  impact_buckets[c].append(enemy)

func spawn_alpha()->bool:
 var before:Array=[]
 for enemy:Monster in enemies:
  if enemy.kind=="thorn_wolf" and not enemy.enabled:before.append(enemy)
 if before.is_empty() or not spawn_one("thorn_wolf",false,true):return false
 for enemy in before:
  if enemy.enabled:
   mini_boss=enemy;mini_boss.promote_alpha();apply_stage_actor(mini_boss,"elite",true);mini_boss_spawned=true;return true
 return false

func query_rect(area:Rect2,output:Array[Node2D])->void:
 output.clear()
 var first:=Vector2i(floori(area.position.x/CELL),floori(area.position.y/CELL))
 var last:=Vector2i(floori(area.end.x/CELL),floori(area.end.y/CELL))
 for y in range(first.y,last.y+1):
  for x in range(first.x,last.x+1):
   var bucket:Array=impact_buckets.get(Vector2i(x,y),[])
   for enemy in bucket:
    query_checks+=1
    if enemy.can_target():output.append(enemy)

func _process(_delta:float)->void:
 var fraction:float=hero.presentation_fraction if is_instance_valid(hero) else 1.
 for enemy:Monster in enemies:
  if enemy.enabled:enemy.sample_render(fraction)
 status_art.sample_render(fraction)

func configure_stage(stage:Dictionary,tower:Dictionary)->void:
 stage_spec=stage;tower_spec=tower
 # Prepare the four stage silhouettes before simulation, so the first elite
 # or boss does not decode/upload its texture in the middle of combat.
 var imported=preload("res://scripts/expansion/expansion_art.gd")
 for entry:Dictionary in tower.enemies:
  var spec:Dictionary=entry.get("art",{})
  if not spec.is_empty():imported.texture(spec)
func apply_stage_actor(actor:Node,role:String,scale_stats:bool=true)->void:
 if stage_spec.is_empty():return
 var enemy:Dictionary={}
 for entry:Dictionary in tower_spec.enemies:
  if entry.role==role:enemy=entry;break
 actor.set_expansion_art(enemy.get("art",{}))
 actor.set_meta("tower_enemy_name",enemy.get("name",""))
 if actor.is_boss:actor.boss_name=str(enemy.get("name",actor.boss_name))
 if scale_stats:
  var crowd_health:float=.5 if role=="normal_1" else (.6 if role=="normal_2" else 1.)
  actor.max_health*=float(stage_spec.health_scale)*crowd_health;actor.health=actor.max_health;actor.stats.damage*=float(stage_spec.damage_scale)
