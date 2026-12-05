extends SceneTree
const Solver=preload("res://scripts/aim_solver.gd")
var failures:Array=[]
var checks:Array=[]
var game:Node
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"pass":ok})
 if not ok:failures.append(label)
 print(label,": ",ok)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func run()->void:
 # Verify interception by measuring miss distance at projectile arrival.
 for velocity in [Vector2(0,136),Vector2(-90,40),Vector2(160,-70),Vector2.ZERO]:
  var offset:=Vector2(330,-40)
  var aim:Vector2=Solver.intercept(offset,velocity,610,2)
  var travel_time:float=offset.dot(aim)/(610.-velocity.dot(aim))
  check("interception_"+str(velocity),(aim*610.*travel_time-offset-velocity*travel_time).length()<.01)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false)
 game.combat.director.set_physics_process(false)
 game.pickups.set_physics_process(false)
 game.hero.test_input_enabled=true
 for index in 8:
  game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
  for enemy in game.combat.targets:enemy.deactivate()
  game.combat.clear_transients();game.hero.apply_build({},{});game.hero.invulnerability=0
  game.hero.position=Vector2(1152,1628);game.hero.test_direction=Vector2.ZERO
  var enemy:Node2D=game.combat.targets[0]
  enemy.spawn(game.hero.position+Vector2(260,0));enemy.state="chase";enemy.health=100000;enemy.max_health=100000
  game.combat.director.rebuild_impact_grid()
  game.combat.auto_enabled=true
  var before:int=game.hero.releases_emitted
  game.hero.test_direction=Vector2(0,1)
  await frames(65)
  check("moving_release_"+str(index),game.hero.releases_emitted>before)
  check("moving_keeps_full_speed_"+str(index),absf(game.hero.velocity.length()-game.hero.movement_speed)<.1)
  check("moving_stays_alive_"+str(index),game.hero.current_health>0)
  # A valid target can leave range during windup; it must not receive a new shot.
  game.hero.cancel_attack();game.hero.attack_cooldown=0;game.hero.test_direction=Vector2.ZERO
  game.combat.clear_transients();game.combat.current_target=enemy;game.combat.locked_target=enemy;game.combat.locked_serial=enemy.spawn_serial
  game.hero.try_attack(Vector2.RIGHT)
  enemy.position=game.hero.position+Vector2(1100,0)
  var shots:int=game.combat.released_projectiles
  game.combat.on_release(0,Vector2.RIGHT)
  check("release_rechecks_range_"+str(index),game.combat.released_projectiles==shots)
 var joystick=game.joystick
 joystick.begin(Vector2(100,900));joystick.update_knob(Vector2(600,900));joystick.update_knob(Vector2(590,900))
 check("floating_joystick_origin_follows_long_drag",joystick.direction.x>0 and joystick.origin.x>100)
 joystick.update_knob(joystick.origin-Vector2(40,0))
 check("floating_joystick_opposite_direction",joystick.direction.x<0)
 joystick.reset();check("release_clears_touch",joystick.direction==Vector2.ZERO)
 var result={"version":"0.0.7.5","checks":checks,"failures":failures,"passed":failures.is_empty(),"engine":Engine.get_version_info()["string"]}
 var output=FileAccess.open("res://docs/acceptance_0075.json",FileAccess.WRITE);output.store_string(JSON.stringify(result,"  "));output.close()
 game.combat.set_physics_process(false);game.hero.frozen=true
 await game.combat.audio.drain()
 game.queue_free();await process_frame
 quit(0 if failures.is_empty() else 1)
