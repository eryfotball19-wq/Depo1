extends SceneTree
var game:Node
func _initialize()->void:call_deferred("start")
func start()->void:
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 game.interface.set_open(false)
 game.hero.position+=Vector2(111,23)
 game.combat.director.elapsed=17.5
 var point:Vector2=game.hero.position
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 print("BEFORE_FOCUS ",JSON.stringify({"main_menu_open":game.interface.is_open,"home_visible":game.interface.home.visible,"run_active":game.run_active,"position_preserved":point==game.hero.position,"elapsed":game.combat.director.elapsed}))
 game.interface.set_open(false)
 game.hero.invulnerability=0
 game.hero.take_damage(100000,1.0)
 await process_frame
 await process_frame
 print("BEFORE_DEATH ",JSON.stringify({"main_menu_open":game.interface.is_open,"home_visible":game.interface.home.visible,"run_ended":game.run_ended,"health":game.hero.current_health}))
 game.queue_free();await process_frame;quit()
