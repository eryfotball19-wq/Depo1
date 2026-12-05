extends SceneTree
var game:Node
var scenario:int=-1
var frame:int=0
var previous:int=0
var times:Array=[]
var calls:Array=[]
var cpu:Array=[]
var results:Array=[]
var saved_materials:Array=[]
var finishing:bool=false
const CASES=["full_health_no_status","all_damaged","all_damaged_frozen","status_hidden"]
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false);game.interface.root.hide();game.quality.mode=2;game.quality.show_metrics=false;game.quality.apply_settings();Engine.max_fps=0
 game.set_physics_process(false);game.hero.set_physics_process(false);game.pickups.set_physics_process(false);game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.combat.auto_enabled=false;game.quality.ambience.hide();game.quality.ambience.set_process(false)
 game.hero.hide();game.hero.position=Vector2(1152,1628);game.camera.position_smoothing_enabled=false;game.camera.zoom=Vector2.ONE*.8
 for entry in game.world.foreground_records:saved_materials.append(entry.art.material)
 var added:int=0
 for e in game.combat.targets:
  if added>=72:break
  e.spawn(game.hero.position+Vector2((added%9-4)*44,(added/9-4)*44));e.state="chase";e.health=100000.;e.max_health=100000.;e.set_art_opacity(1.);e.update_art(0.);e.sprite_base_position=e.sprite.position;added+=1
 prepare(0)
func prepare(index:int)->void:
 scenario=index;frame=0;times.clear();calls.clear();cpu.clear()
 if game.combat.director.get("status_art")!=null:game.combat.director.status_art.show()
 game.world.show()
 for i in game.world.foreground_records.size():
  var entry=game.world.foreground_records[i];entry.layer.show();entry.art.material=saved_materials[i]
 for e in game.combat.targets:
  if not e.enabled:continue
  e.show();e.shadow.show()
 for e in game.combat.targets:
  if not e.enabled:continue
  e.health=100000. if index==0 else 50000.;e.max_health=100000.;e.flash_age=.2;e.slow_timer=5. if index>=2 else 0.;e.slow_amount=.5
  e.update_art(0.)
  if index==3:e.status.hide()
 if index==3 and game.combat.director.get("status_art")!=null:game.combat.director.status_art.hide()
 previous=Time.get_ticks_usec()
func _process(_delta:float)->bool:
 if finishing or not is_instance_valid(game):return false
 var now:int=Time.get_ticks_usec()
 if frame>=15:
  times.append(float(now-previous)/1000.);calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME));cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
 previous=now;frame+=1
 if scenario==2 and frame==3:screenshot.call_deferred()
 if frame>=65:
  times.sort();calls.sort();cpu.sort();results.append({"case":CASES[scenario],"median":times[25],"p95":times[47],"calls":calls[25],"process_cpu_ms":cpu[25]});print(JSON.stringify(results.back()))
  if scenario<CASES.size()-1:prepare(scenario+1)
  else:finishing=true;finish.call_deferred()
 return false
func finish()->void:
 var report={"engine":Engine.get_version_info().string,"version":ProjectSettings.get_setting("application/config/version"),"adapter":RenderingServer.get_video_adapter_name(),"samples":50,"fixed_fps":60,"static_poses":true,"scenarios":results}
 var file=FileAccess.open(OS.get_environment("ABLATION_OUT"),FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit()

func screenshot()->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("ABLATION_OUT").get_basename()+".png")
