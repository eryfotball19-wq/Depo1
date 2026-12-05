extends SceneTree
const Imported=preload("res://scripts/expansion/expansion_art.gd")
var game:Node
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);Engine.max_fps=0
 game.expansion.data.unlocked=200
 var maps:Array=[]
 for tower in [1,2,1,2,3,1]:
  var builds:int=Imported.texture_builds;var start:int=Time.get_ticks_usec()
  game.start_chapter(tower*10)
  maps.append({"tower":tower,"ms":(Time.get_ticks_usec()-start)/1000.,"texture_builds":Imported.texture_builds-builds})
  await process_frame;await process_frame
 var ui_start:int=Time.get_ticks_usec()
 for tower in game.content.data.towers:Imported.texture(tower.map_art,384)
 var ui_ms:float=(Time.get_ticks_usec()-ui_start)/1000.
 var poses:Array=[]
 for character in 8:
  game.interface.set_open(true);game.select_character(character)
  var rig=game.hero.ranged_rig
  rig.prepare_character()
  var initial:int=rig.runtime_texture_loads;var misses:Array=[]
  for cycle in 3:
   var start:int=Time.get_ticks_usec();var loads:int=rig.runtime_texture_loads
   for row in 3:
    rig.aim_row=row;rig.load_row()
    for key:String in rig.current_row.flows:
     var entry:Dictionary=rig.current_row.flows[key]
     rig.flow_texture(entry.forward);rig.flow_texture(entry.backward)
   misses.append({"ms":(Time.get_ticks_usec()-start)/1000.,"disk_loads":rig.runtime_texture_loads-loads})
  poses.append({"character":character,"prepared_flow_count":rig.flow_cache.size(),"cycles":misses})
 var report={"maps":maps,"thumbnail_panel_ms":ui_ms,"poses":poses,"environment":"Linux Godot4.7.2 headless; wall-clock asset/navigation costs, not Android FPS","engine":Engine.get_version_info().string}
 var f=FileAccess.open(OS.get_environment("PERF_REPORT"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print(JSON.stringify(report))
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
