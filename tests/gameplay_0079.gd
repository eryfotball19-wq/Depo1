extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"pass":ok});print(label,": ",ok)
 if not ok:failures.append(label)
func frames(n:int)->void:
 for i in n:await physics_frame
 await process_frame
func clean(index:int=1)->void:
 game.interface.set_open(true)
 game.select_character(index);game.reset_run();game.interface.set_open(false)
 game.combat.auto_enabled=false;game.combat.director.set_physics_process(false)
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.director.alive_count=0
 game.combat.clear_transients();game.combat.director.rebuild_impact_grid()
 game.hero.position=Vector2(1152,1628);game.hero.velocity=Vector2.ZERO
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO
 game.hero.current_health=game.hero.max_health;game.hero.invulnerability=0
 game.hero.cancel_attack();game.hero.attack_cooldown=0
 game.pickups.set_physics_process(false)
func actor(at:Vector2,kind:String="moss_slime")->Node2D:
 for enemy in game.combat.targets:
  if not enemy.enabled and enemy.kind==kind:
   enemy.spawn(at);enemy.state="chase";enemy.health=100000;enemy.max_health=100000
   enemy.hit_material.set_shader_parameter("opacity",1.0)
   game.combat.director.alive_count+=1
   game.combat.director.rebuild_impact_grid()
   return enemy
 return null
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 Engine.max_fps=0
 await frames(2)
 check("scene_ready",game.ready_for_play)
 check("pool_96",game.combat.targets.size()==96)
 check("initial_14",game.combat.director.alive_count==14)
 clean();await frames(2)
 var start:Vector2=game.hero.position
 game.hero.test_direction=Vector2.RIGHT
 await frames(1)
 check("input_responds_first_tick",game.hero.velocity.x>=game.hero.movement_speed-.1)
 await frames(12)
 var straight:float=game.hero.position.distance_to(start)
 game.hero.test_direction=Vector2.ZERO;await frames(1)
 check("release_stops_first_tick",game.hero.velocity==Vector2.ZERO)
 clean();await frames(2);start=game.hero.position
 game.hero.test_direction=Vector2(1,1)
 await frames(13)
 var diagonal:float=game.hero.position.distance_to(start)
 check("diagonal_same_speed",absf(diagonal-straight)<1.0)
 game.hero.test_direction=Vector2.LEFT;await frames(1)
 check("reversal_first_tick",game.hero.velocity.x< -game.hero.movement_speed+.1)
 game.joystick.begin(Vector2(100,100));game.joystick.update_knob(Vector2(102,102))
 check("joystick_deadzone",game.joystick.direction==Vector2.ZERO)
 game.joystick.update_knob(Vector2(174,100))
 check("joystick_full_speed",is_equal_approx(game.joystick.direction.length(),1.0));game.joystick.reset()
 for index in 8:
  clean(index);await frames(2)
  var enemy=actor(game.hero.position+Vector2(280,0))
  game.combat.auto_enabled=true;game.hero.test_direction=Vector2.DOWN
  var before:int=game.combat.released_projectiles
  var health:float=enemy.health
  await frames(100)
  check("moving_autofire_"+str(index),game.combat.released_projectiles>before)
  check("moving_projectile_damage_"+str(index),enemy.health<health)
  check("walking_not_overridden_"+str(index),game.hero.facing_row==0)
 clean();await frames(2)
 var far=actor(game.hero.position+Vector2(240,0))
 var near=actor(game.hero.position+Vector2(110,0))
 check("nearest_target",game.combat.choose_target(600)==near)
 game.combat.auto_enabled=true;await frames(3)
 near.deactivate();await frames(2)
 check("retarget_after_death",game.combat.locked_target==far or game.combat.current_target==far)
 game.interface.set_open(true);var shots:int=game.combat.released_projectiles
 await frames(40)
 check("pause_blocks_shots",shots==game.combat.released_projectiles)
 clean();await frames(2)
 var wall_enemy=actor(game.hero.position+Vector2(90,0))
 await frames(2)
 game.hero.test_direction=Vector2.RIGHT
 var hp:float=game.hero.current_health
 for i in 45:
  await physics_frame
  wall_enemy.manual_update(1.0/60,game.hero,Vector2.ZERO,Vector2.ZERO)
 await process_frame
 var separation:float=(game.hero.position+Vector2(0,-7)).distance_to(wall_enemy.position+Vector2(0,-5))
 check("monster_blocks_player",separation>=wall_enemy.radius+16.0 and game.hero.position.x<wall_enemy.position.x)
 check("no_hidden_contact_damage",game.hero.current_health==hp)
 check("enemy_announces_attack_before_damage",wall_enemy.state in ["windup","active","recover"])
 clean();await frames(2)
 var player_at:Vector2=game.hero.position
 var charging=actor(player_at+Vector2(100,0),"thorn_wolf")
 await frames(2)
 for i in 90:
  await physics_frame
  charging.manual_update(1.0/60,game.hero,Vector2.LEFT,Vector2.ZERO)
 await process_frame
 check("player_blocks_monster",charging.position.x>game.hero.position.x+30)
 clean();await frames(2)
 # A real physics wall must hide targets and stop projectiles.
 var barrier:=StaticBody2D.new();barrier.collision_layer=1;barrier.collision_mask=0
 var collider:=CollisionShape2D.new();var rect:=RectangleShape2D.new();rect.size=Vector2(24,180);collider.shape=rect
 barrier.add_child(collider);barrier.position=game.hero.position+Vector2(120,-45);game.add_child(barrier)
 var hidden=actor(game.hero.position+Vector2(210,0))
 var visible_enemy=actor(game.hero.position+Vector2(-250,0))
 await frames(2)
 check("nearest_eligible_ignores_wall",game.combat.choose_target(600)==visible_enemy)
 check("wall_blocks_visibility",not game.combat.visible_target(hidden,game.hero.muzzle_position()))
 barrier.queue_free();await frames(2)
 check("visibility_returns_after_wall",game.combat.visible_target(hidden,game.hero.muzzle_position()))
 check("fast_projectile_swept_hit",game.combat.swept_circle_entry(Vector2(0,0),Vector2(500,0),Vector2(240,0),20)>0)
 check("projectile_near_miss",game.combat.swept_circle_entry(Vector2(0,0),Vector2(500,0),Vector2(240,40),20)<0)
 check("projectile_starts_inside",game.combat.swept_circle_entry(Vector2(240,0),Vector2(500,0),Vector2(240,0),20)==0)
 clean();await frames(2)
 # Spatial broad phase must include a tall boss across a cell boundary.
 var boss=actor(Vector2(1152,1500),"thorn_brute");boss.promote_boss();game.combat.director.rebuild_impact_grid()
 var candidates:Array[Node2D]=[]
 game.combat.director.query_rect(Rect2(boss.impact_position()-Vector2(5,5),Vector2(10,10)).grow(50),candidates)
 check("boss_impact_grid",boss in candidates)
 boss.deactivate();var normal=actor(Vector2(1152,1500),"thorn_brute")
 check("boss_pool_radius_resets",normal.impact_radius==normal.radius+3)
 game.combat.clear_transients()
 for i in 96:game.combat.allocate_projectile()
 check("projectile_pool_capacity",game.combat.active_projectiles.size()==96 and game.combat.free_projectiles.is_empty())
 check("pool_saturation_safe",game.combat.allocate_projectile().is_empty())
 game.combat.clear_transients()
 check("pool_reset",game.combat.free_projectiles.size()==96 and game.combat.active_projectiles.is_empty())
 var count:int=game.combat.targets.size()
 for preset in 4:
  game.quality.mode=preset;game.quality.apply_settings()
  check("quality_keeps_gameplay_"+str(preset),game.combat.targets.size()==count and Engine.physics_ticks_per_second==60)
 game.quality.mode=0;game.quality.apply_settings();Engine.max_fps=0
 game.interface.set_open(true);game.interface._open_settings()
 check("settings_open",game.quality.overlay.visible)
 var old_mode:int=game.quality.mode
 var point:Vector2=game.quality.buttons[0].get_global_rect().get_center()
 var press:=InputEventScreenTouch.new();press.index=8;press.pressed=true;press.position=point;root.push_input(press,true)
 var release:=InputEventScreenTouch.new();release.index=8;release.pressed=false;release.position=point;root.push_input(release,true)
 check("settings_touch_changes_quality",game.quality.mode==(old_mode+1)%4)
 var saved:=ConfigFile.new()
 check("settings_persist",saved.load(game.quality.SAVE_PATH)==OK and int(saved.get_value("video","mode",-1))==game.quality.mode)
 game.quality.mode=0;game.quality.apply_settings();game.quality.save_settings();Engine.max_fps=0
 game.interface.back();check("settings_back",not game.quality.overlay.visible)
 var result={"checks":checks,"failures":failures,"passed":failures.is_empty(),"engine":Engine.get_version_info()["string"]}
 var file=FileAccess.open("res://docs/gameplay_0079.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 print("FAILURES: ",failures)
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false)
 await game.combat.audio.drain()
 game.queue_free();await process_frame
 quit(0 if failures.is_empty() else 1)
