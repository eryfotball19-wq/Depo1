extends SceneTree
var game:Node
var checks:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:push_error(label)
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.expansion.data.unlocked=200
 for n in range(1,21):
  var chapter:int=(n-1)*10+1
  check("start tower "+str(n),game.start_chapter(chapter))
  check("actual map texture "+str(n),game.world.tower_number==n and game.world.map_texture!=null)
  var director=game.combat.director
  check("spawn and navigation "+str(n),director.alive_count>0 and director.flow.position_free(game.hero.position))
  var actor=director.enemies[0]
  check("correct imported enemy art "+str(n),not actor.expansion_spec.is_empty() if n>2 else actor.expansion_spec.is_empty())
  game.interface.set_open(true)
 var last_director=game.combat.director;last_director.spawn_boss()
 check("late boss health follows chapter scaling",last_director.boss!=null and is_equal_approx(last_director.boss.max_health,1060.*float(last_director.stage_spec.health_scale)))
 game.expansion.data.unlocked=1;game.expansion.data.cleared={};game.expansion.data.gold=0
 check("locked runtime chapter rejected",not game.start_chapter(2))
 check("chapter1 starts",game.start_chapter(1))
 var director=game.combat.director
 check("boss actual spawn",director.spawn_boss())
 var boss=director.boss;boss.state="chase";boss.health=1.;boss.receive_damage(100000.,Vector2.RIGHT)
 await process_frame;await process_frame
 game.run_build.pending=0;game.finish_queued_victory()
 check("actual victory unlocks2",game.expansion.data.unlocked==2 and game.chapter_reward.get("first_clear",false))
 check("victory equipment reward persisted",game.chapter_reward.get("equipment","")!="" and game.expansion.data.owned.has(game.chapter_reward.equipment))
 var money:int=game.expansion.data.gold;game.finish_queued_victory()
 check("no double victory payout",game.expansion.data.gold==money)
 check("next chapter enters actual next map",game.next_chapter() and game.active_chapter==2)
 game.interface.set_open(true)
 var id:String=str(game.catalog[game.hero.current_index].id);var item:String=id+"_weapon_0";var before:float=game.hero.combat_stats.attack
 check("starter equip",game.equipment.equip(id,item));game.refresh_equipment()
 check("equipped bonus reaches actual hero",game.hero.combat_stats.attack>before)
 game.expansion.data.gold=100
 var gold_before:int=game.expansion.data.gold;var copies:int=game.expansion.data.owned[item]
 check("gold buys one common copy",game.equipment.purchase(item) and game.expansion.data.gold==gold_before-80 and game.expansion.data.owned[item]==copies+1)
 check("insufficient gold purchase rolls back",not game.equipment.purchase(item) and game.expansion.data.gold==20)
 game.interface.content_panel.open("towers")
 check("real menu20 cards",game.interface.content_panel.buttons.size()==20)
 game.interface.content_panel.chapters(20)
 check("chapter menu191to200",game.interface.content_panel.buttons.size()==10)
 game.interface.content_panel.open("gear")
 check("inventory30 compatible templates",game.interface.content_panel.buttons.size()==66)
 game.interface.content_panel.dismiss()
 game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame
 var passed:bool=true
 for c in checks:passed=passed and c.passed
 var f=FileAccess.open("res://docs/tower_integration_0089.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":passed,"checks":checks},"  "));f.close();print("TOWER_INTEGRATION ",checks.size()," ",passed);quit(0 if passed else 1)
