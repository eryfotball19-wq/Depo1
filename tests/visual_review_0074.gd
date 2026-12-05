extends SceneTree
var game:Node
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.select_character(4);game.reset_run();game.interface.set_open(false)
 if game.get("quality")!=null:game.quality.mode=3;game.quality.apply_settings()
 Engine.max_fps=0
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2(.7,.3)
 for i in 120:await physics_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SHOT_PATH"))
 if game.get("quality")!=null:
  game.interface.set_open(true);game.quality.open_panel()
  await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("SHOT_PATH").get_base_dir()+"/settings.png")
 quit()
