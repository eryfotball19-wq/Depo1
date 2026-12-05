extends SceneTree
var game:Node
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);game.combat.auto_enabled=false;game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 for enemy in game.combat.targets:enemy.deactivate()
 game.camera.zoom=Vector2.ONE*1.6
 game.quality.show_metrics=false
 for i in 4:await process_frame
 for index in range(8):
  game.select_character(index)
  game.hero.set_physics_process(false)
  game.hero.ranged_rig.set_physics_process(false)
  for view in 4:
   game.hero.attack_active=true;game.hero.aim_hold=1.;game.hero.attack_age=float(game.hero.profile["windup"])+.02
   game.hero.attack_direction=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT][view]
   game.hero.actual_velocity=Vector2.RIGHT*game.hero.movement_speed;game.hero.velocity=game.hero.actual_velocity
   game.hero._update_facing(game.hero.actual_velocity)
   game.hero.gait_phase=.30
   game.hero.show_attack_pose();game.hero.ranged_rig.compose()
   await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join("rig_%d_%d.png"%[index,view]))
 game.queue_free();await process_frame;quit()
