extends SceneTree
var game:Node
var tick:int=0
var released_at:int=-1
var records:Array=[]
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await physics_frame
 await process_frame
func _physics_process(_delta:float)->bool:tick+=1;return false
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);await frames(4)
 game.hero.attack_released.connect(func(_index:int,_direction:Vector2):if released_at<0:released_at=tick)
 for index in 8:
  game.interface.set_open(true);game.select_character(index);game.reset_run();game.interface.set_open(false)
  game.combat.director.set_physics_process(false)
  for foe in game.combat.targets:foe.deactivate()
  game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT
  game.hero.position=Vector2(1152,1628);game.hero.velocity=Vector2.ZERO;game.hero.actual_velocity=Vector2.ZERO
  var foe=game.combat.targets[0];foe.spawn(Vector2(1320,1770));foe.state="chase";foe.health=5000;foe.max_health=5000
  var initial:int=game.hero.releases_emitted
  await frames(18)
  var moving_shots:int=game.hero.releases_emitted-initial
  game.hero.attack_cooldown=0;game.hero.test_direction=Vector2.ZERO;released_at=-1;var stopped_at:int=tick
  await frames(36)
  records.append({"id":game.catalog[index]["id"],"stop_to_shot_ms":float(released_at-stopped_at)*1000./60. if released_at>=0 else -1,"moving_shots":moving_shots,"camera_local_offset":game.camera.position.length()})
 var passed:bool=true
 for row in records:passed=passed and row["moving_shots"]==0 and row["stop_to_shot_ms"]>0
 var report={"version":ProjectSettings.get_setting("application/config/version"),"records":records,"passed":passed}
 var f=FileAccess.open(OS.get_environment("RESPONSE_REPORT") if not OS.get_environment("RESPONSE_REPORT").is_empty() else "user://response_probe.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print(JSON.stringify(report))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if passed else 1)
