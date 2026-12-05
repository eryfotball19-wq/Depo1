extends SceneTree
var game:Node
var checks:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"check":label,"passed":ok})
 if not ok:push_error(label)
func frames(count:int)->void:
 for i in count:await physics_frame
 await process_frame
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 var ui=game.interface
 check("starts_in_main_menu",ui.is_open and ui.home.visible and not ui.run_overlay.visible)
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check("focus_loss_in_menu_does_not_create_run",ui.is_open and not ui.run_overlay.visible and not game.run_active)
 ui.set_open(false);game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.RIGHT
 game.combat.auto_enabled=false;game.combat.director.spawning=false
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.director.alive_count=0
 await frames(10)
 var point:Vector2=game.hero.position;var elapsed:float=game.combat.director.elapsed
 var health:float=game.hero.current_health
 game.run_build.add_experience(5)
 var experience:int=game.run_build.experience
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check("focus_loss_shows_pause_in_world",not ui.is_open and not ui.home.visible and ui.run_overlay.visible and ui.run_overlay.mode=="pause")
 check("pause_explains_focus_loss",ui.run_overlay.reason=="focus_lost" and "odağını" in ui.run_overlay.detail.text)
 check("pause_disables_player_and_touch",game.hero.frozen and not game.joystick.enabled)
 await frames(15)
 check("pause_preserves_position_time_health_experience",game.hero.position==point and game.combat.director.elapsed==elapsed and game.hero.current_health==health and game.run_build.experience==experience)
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check("focus_gain_waits_for_explicit_resume",ui.run_overlay.visible and game.hero.frozen)
 ui.run_overlay.primary.pressed.emit();await frames(3)
 check("resume_continues_same_run",not ui.is_blocking() and game.run_active and not game.run_ended and game.hero.position.x>point.x and game.run_build.experience==experience)
 game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check("android_background_shows_pause",ui.run_overlay.visible and ui.run_overlay.reason=="background" and not ui.home.visible)
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check("repeated_lifecycle_does_not_open_menu",ui.run_overlay.visible and not ui.is_open)
 ui.back();await frames(2)
 check("back_resumes_pause",not ui.is_blocking())
 ui.back();check("back_during_play_pauses",ui.run_overlay.visible and not ui.is_open)
 ui.run_overlay.secondary.pressed.emit()
 check("main_menu_requires_explicit_button",ui.is_open and ui.home.visible and game.run_active and not game.run_ended)
 ui.set_open(false)
 game.run_build.add_experience(game.run_build.threshold()+1)
 ui.present_pending_perks()
 check("pending_perk_open",ui.level_up.visible)
 var offer:Array=game.run_build.offer.duplicate()
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT);ui.back()
 check("focus_and_back_preserve_perk_offer",ui.level_up.visible and game.run_build.offer==offer and not ui.is_open and not ui.run_overlay.visible)
 ui.level_up.busy=false
 game.pick_perk(str(game.run_build.offer[0]));ui.level_up.dismiss();ui.refresh_visibility()
 game.hero.invulnerability=0;game.hero.take_damage(100000,1.)
 await process_frame;await process_frame
 check("death_shows_explicit_defeat",ui.run_overlay.visible and ui.run_overlay.mode=="defeat" and "YENİLDİ" in ui.run_overlay.heading.text and not ui.is_open and not ui.home.visible)
 check("death_stops_run_and_saves_mastery",game.run_ended and not game.run_active and game.hero.frozen and not game.progression_dirty)
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT);ui.back()
 check("focus_and_back_do_not_restart_dead_run",game.run_ended and ui.run_overlay.mode=="defeat" and game.hero.current_health==0)
 ui.run_overlay.primary.pressed.emit();await frames(2)
 check("retry_restores_live_play",game.run_active and not game.run_ended and game.hero.current_health==game.hero.max_health and not ui.is_blocking() and game.run_build.level==1)
 for index in 8:
  ui.set_open(true);game.select_character(index);game.reset_run();ui.set_open(false)
  var actor=game.hero.ranged_rig
  var loads:int=actor.runtime_texture_loads
  for row in 3:
   actor.aim_row=row;actor.load_row()
   for state in actor.current_row.frames:actor.frame_texture(state)
   for flow in actor.current_row.flows.values():actor.flow_texture(flow.forward);actor.flow_texture(flow.backward)
  check("all_assets_cached_before_play_"+str(index),loads==actor.runtime_texture_loads)
  var cache_size:int=actor.frame_cache.size();actor.reset();actor.prepare_character()
  check("retry_keeps_cache_"+str(index),loads==actor.runtime_texture_loads and actor.frame_cache.size()==cache_size)
 var passed:bool=true
 for result in checks:passed=passed and result.passed
 var report={"version":ProjectSettings.get_setting("application/config/version"),"passed":passed,"checks":checks,"android_device_tested":false}
 var file=FileAccess.open("res://docs/run_lifecycle_0085.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("RUN_LIFECYCLE_0085 ",checks.size()," ",passed)
 game.queue_free();await process_frame;quit(0 if passed else 1)
