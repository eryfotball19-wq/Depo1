extends SceneTree
var game:Node
var frames:int=0
var busy:bool=false
var traces:Array=[]
var output:String
var with_camera:bool=false
var warmup:int=12
func _initialize()->void:call_deferred("start")
func start()->void:
 output=OS.get_environment("MOTION_PROBE_OUT");DirAccess.make_dir_recursive_absolute(output)
 with_camera=OS.get_environment("MOTION_CAMERA")=="1"
 if not OS.get_environment("MOTION_WARMUP").is_empty():warmup=int(OS.get_environment("MOTION_WARMUP"))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(480,360)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);game.interface.root.hide();game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.set_physics_process(false);game.world.hide();game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.combat.hide();game.pickups.set_physics_process(false);game.pickups.hide();game.quality.ambience.set_process(false);game.quality.ambience.hide()
 for e in game.combat.targets:e.deactivate()
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT*.6
 game.hero.motion_style=game.hero.motion_style.duplicate();game.hero.motion_style.bob=0.;game.hero.motion_style.lean=0.;game.hero.motion_style.sway=0.
 game.hero.ranged_rig.set_physics_process(false);game.hero.ranged_rig.set_process(false);game.hero.ranged_rig.hide();game.hero.body_sprite.hide();game.hero.shadow.hide();game.hero.footfall_art.hide()
 game.hero.position=Vector2(1152,1628);game.hero.reset_physics_interpolation();game.hero.presentation_primed=false
 game.camera.enabled=with_camera;game.camera.position_smoothing_enabled=OS.get_environment("MOTION_SMOOTH")=="1";game.camera.zoom=Vector2.ONE;game.camera.reset_smoothing();game.camera.force_update_scroll()
 if not with_camera:root.canvas_transform=Transform2D(0.,Vector2(90,180)-game.hero.position)
 var square:=Polygon2D.new();square.polygon=PackedVector2Array([Vector2(-3,-3),Vector2(3,-3),Vector2(3,3),Vector2(-3,3)]);square.color=Color.RED;square.position=Vector2(0,-50);game.hero.visual_root.add_child(square)
func _process(_delta:float)->bool:
 if game==null or busy:return false
 frames+=1
 if frames>warmup and frames<warmup+41:busy=true;capture.call_deferred(frames)
 elif frames>=warmup+41:busy=true;finish.call_deferred()
 return false
func capture(number:int)->void:
 await RenderingServer.frame_post_draw
 var h=game.hero
 traces.append({"frame":number,"physics_frame":Engine.get_physics_frames(),"fraction":h.presentation_fraction,"root":h.position,"previous":h.motion_root_previous,"current":h.motion_root_current,"visual_reported":h.visual_root.global_position,"camera_transform":root.canvas_transform})
 root.get_texture().get_image().save_png(output.path_join("%03d.png"%number));busy=false
func finish()->void:
 var file=FileAccess.open(output.path_join("trace.json"),FileAccess.WRITE);file.store_string(JSON.stringify({"camera":with_camera,"version":ProjectSettings.get_setting("application/config/version"),"traces":traces},"  "));file.close()
 game.queue_free();await process_frame;print("SCREEN_MOTION_DONE ",output);quit()
