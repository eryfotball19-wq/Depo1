extends SceneTree
var game:Node
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,passed:bool)->void:
 checks.append({"name":label,"passed":passed})
 if not passed:failures.append(label);push_error(label)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(true);game.select_character(0);game.reset_run();game.interface.set_open(false)
 game.hero.test_input_enabled=true;game.hero.test_direction=Vector2.ZERO;game.hero.position=Vector2(1152,1628)
 game.hero.set_physics_process(false);game.combat.set_physics_process(false);game.combat.director.set_physics_process(false);game.pickups.set_physics_process(false)
 game.combat.auto_enabled=false;Engine.max_fps=0
 for enemy in game.combat.targets:enemy.deactivate()
 game.combat.clear_transients();await physics_frame;await process_frame
 var enemy:Node=game.combat.targets[0];enemy.spawn(game.hero.position+Vector2(240,0));enemy.state="chase";enemy.health=100000.;enemy.max_health=100000.;enemy.set_art_opacity(1.)
 game.combat.director.rebuild_impact_grid()
 game.hero.attack_cooldown=0.;game.hero.try_attack(Vector2.RIGHT)
 game.combat.locked_target=enemy;game.combat.locked_serial=enemy.spawn_serial
 var direction:Vector2=game.combat.prepare_release(0,Vector2.RIGHT)
 var cached_origin:Vector2=game.combat.prepared_release.origin
 enemy.position+=Vector2(0,120)
 var changed_direction:Vector2=game.combat.aim_direction(enemy,cached_origin)
 game.hero.release_tick_fraction=.75
 game.combat.on_release(0,Vector2.LEFT)
 var shot:Dictionary=game.combat.active_projectiles.back()
 check("release direction solved once before pose commitment",(shot.direction as Vector2).distance_to(direction)<.00001 and direction.distance_to(changed_direction)>.1)
 check("release uses predicted authored socket",(shot.pos as Vector2).distance_to(cached_origin)<.001)
 var start:Vector2=shot.pos;var speed:float=shot.speed
 game.combat.update_projectile(shot,1./60.)
 check("newborn simulates only remainder of release tick",absf((shot.pos as Vector2).distance_to(start)-speed/60.*.25)<.02)
 game.combat.visual_fraction=.50
 check("bullet invisible before the hand releases",not game.combat.visual_item_visible(shot))
 game.combat.visual_fraction=.875
 var halfway:Vector2=start.lerp(shot.pos,.5)
 check("first render interpolates only its actual birth interval",game.combat.visual_item_visible(shot) and game.combat.projectile_render_position(shot).distance_to(halfway)<.001)
 var muzzle:Dictionary={}
 for fx in game.combat.active_effects:
  if fx.kind=="muzzle":muzzle=fx;break
 var release_offset:Vector2=muzzle.local_hit
 game.hero.attack_direction=Vector2.UP
 game.combat._process(0.)
 check("old muzzle flash keeps its release-local socket",muzzle.local_hit==release_offset)
 await physics_frame;await process_frame
 var before:Vector2=shot.pos;game.combat.update_projectile(shot,1./60.)
 check("subsequent tick uses normal projectile speed",absf((shot.pos as Vector2).distance_to(before)-speed/60.)<.02)
 game.combat.clear_transients();var reused:Dictionary=game.combat.allocate_projectile()
 check("pooled projectile clears birth state",reused.birth_frame==-1 and not reused.birth_update_pending)
 game.combat.clear_transients();game.hero.cancel_attack()
 enemy.position=game.hero.position+Vector2(150,0);enemy.render_previous=enemy.position;enemy.render_current=enemy.position;enemy.hop_height=14.
 var styles:Array=["arrow","bolt","ice","fire","soul","lightning","dagger","star"]
 for style in styles:game.combat.register_hit(enemy,1.,Vector2.RIGHT,style,Color.WHITE)
 var style_count:Dictionary={}
 for fx in game.combat.active_effects:
  if fx.kind=="impact":style_count[fx.style]=true
 check("every weapon creates its own attached aftermath",style_count.size()==8)
 var effect:Dictionary={}
 for fx in game.combat.active_effects:
  if fx.kind=="impact" and fx.style=="arrow":effect=fx;break
 enemy.position+=Vector2(15,7);enemy.render_previous=enemy.position;enemy.render_current=enemy.position;enemy.hop_height=23.;enemy.update_art(0.)
 game.combat._process(0.)
 var expected:Vector2=enemy.visual_hit_position(effect.local_hit,game.combat.visual_fraction)
 check("impact follows interpolated body hop and squash",(effect.pos as Vector2).distance_to(expected)<.001)
 var hits_before:int=game.combat.total_hits
 for i in 200:game.combat.register_hit(enemy,1.,Vector2.RIGHT,"ice",Color.WHITE)
 var ice_count:int=0
 for fx in game.combat.active_effects:
  if fx.active and fx.kind=="impact" and fx.style=="ice" and fx.target==enemy:ice_count+=1
 check("repeated hits do not stack unbounded same-body effects",ice_count==1 and game.combat.total_hits==hits_before+200)
 check("damage labels remain bounded without changing actual hit count",game.combat.live_damage_labels<=24)
 var previous:Vector2=effect.pos;enemy.deactivate();enemy.spawn(enemy.position+Vector2(200,0));game.combat._process(0.)
 check("old effect cannot attach to recycled monster",not effect.active and effect.pos==previous)
 var image:=Image.load_from_file("res://assets/combat/impact_atlas_0084.png")
 check("painted atlas includes real transparent padding",not image.is_empty() and image.get_format()==Image.FORMAT_RGBA8 and image.get_pixel(0,0).a<.05)
 var report:Dictionary={"version":"0.0.8.4","engine":Engine.get_version_info().string,"checks":checks,"passed":checks.size()-failures.size(),"total":checks.size(),"failures":failures,"android_device_tested":false}
 var file=FileAccess.open("res://docs/combat_feedback_0084.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print("COMBAT_FEEDBACK_0084 ",report.passed,"/",report.total," ",failures)
 game.ready_for_play=false;game.hero.frozen=true;await game.combat.audio.drain();game.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
