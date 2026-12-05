extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var profile:Dictionary=game.progression.for_id("avci")
 var ok:bool=game.progression.selected_character=="avci" and profile.level==7 and profile.xp==95 and profile.points==4 and profile.ranks.get("attack")==2
 ok=ok and game.quality.target_fps==30 and game.quality.mode==1 and not game.quality.show_metrics and game.quality.muted
 var report:Dictionary={"passed":ok,"seeded_by_original_project":true,"user_directory":OS.get_user_data_dir(),"profile":profile,"fps":game.quality.target_fps,"mode":game.quality.mode,"selected":game.progression.selected_character,"engine":Engine.get_version_info().string}
 var f=FileAccess.open("res://docs/save_continuity_0084.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("SAVE_CONTINUITY_0084 ",JSON.stringify(report))
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if ok else 1)
