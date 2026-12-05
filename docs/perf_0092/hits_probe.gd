extends SceneTree
const Stats=preload("res://scripts/character_stats.gd")
var game:Node
func _initialize()->void:call_deferred("run")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);game.combat.auto_enabled=false;game.expansion.data.unlocked=200
 var results:Array=[]
 for chapter in [1,10,50]:
  game.start_chapter(chapter);game.combat.director.set_physics_process(false)
  for character in game.catalog:
   var stats:Dictionary=Stats.for_id(str(character.id));var raw:float=float(stats.profile.damage)
   for which in 2:
    var actor=game.combat.targets[0 if which==0 else 44]
    actor.spawn(game.hero.position+Vector2(150,0));game.combat.director.apply_stage_actor(actor,"normal_1" if which==0 else "normal_2")
    actor.state="chase";var hp:float=actor.health;var hits:int=0
    while actor.alive and hits<200:actor.receive_damage(raw,Vector2.RIGHT);hits+=1
    results.append({"chapter":chapter,"character":character.id,"kind":actor.kind,"hp":hp,"noncritical_projectile_damage":raw,"hits":hits})
 var f=FileAccess.open(OS.get_environment("PERF_REPORT"),FileAccess.WRITE);f.store_string(JSON.stringify(results,"  "));f.close();print("HITS_PROBE ",results.size())
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame;quit()
