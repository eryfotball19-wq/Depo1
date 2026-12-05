extends SceneTree
func _initialize()->void:call_deferred("start")
func start()->void:
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var results:Array=[]
 for i in 8:
  game.select_character(i)
  var actor=game.hero.ranged_rig
  var cold:Array=[];var warm:Array=[]
  for repetition in 2:
   for row in 3:
    actor.aim_row=row;actor.load_row()
    for state in actor.current_row.frames:
     var time:int=Time.get_ticks_usec();actor.frame_texture(state)
     (cold if repetition==0 else warm).append(float(Time.get_ticks_usec()-time)/1000.)
    for key in actor.current_row.flows:
     var flow:Dictionary=actor.current_row.flows[key]
     var time:int=Time.get_ticks_usec();actor.flow_texture(flow.forward);actor.flow_texture(flow.backward)
     (cold if repetition==0 else warm).append(float(Time.get_ticks_usec()-time)/1000.)
  cold.sort();warm.sort()
  results.append({"character":game.catalog[i].id,"first_use_max_ms":cold.back(),"cached_max_ms":warm.back(),"frame_textures":actor.frame_cache.size(),"flow_textures":actor.flow_cache.size()})
 var report={"engine":Engine.get_version_info().string,"adapter":RenderingServer.get_video_adapter_name(),"android":false,"results":results}
 var out=FileAccess.open(OS.get_environment("PROBE_OUT"),FileAccess.WRITE);out.store_string(JSON.stringify(report,"  "));out.close();print(JSON.stringify(report))
 game.queue_free();await process_frame;quit()
