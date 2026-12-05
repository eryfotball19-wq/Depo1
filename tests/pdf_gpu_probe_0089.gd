extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1000,1100)
 RenderingServer.set_default_clear_color(Color("254936"))
 var registry=preload("res://scripts/expansion/expansion_art.gd");var content=preload("res://scripts/expansion/content_catalog.gd").new()
 var i:int=0
 for tower:Dictionary in content.data.towers:
  for enemy:Dictionary in tower.enemies:
   if enemy.art.is_empty():continue
   var s:=Sprite2D.new();s.texture=registry.texture(enemy.art);s.material=registry.material(enemy.art);s.centered=false;s.scale=Vector2.ONE*(95./s.texture.get_height());s.position=Vector2(i%8*125+12,i/8*120+16);root.add_child(s)
   var label:=Label.new();label.text=str(tower.number)+" "+str(enemy.role);label.position=Vector2(i%8*125,i/8*120);label.add_theme_font_size_override("font_size",11);root.add_child(label);i+=1
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/workspace/artifacts/towers-0089/all-enemy-cutouts.png");print("PDF_GPU_PROBE_DONE");quit()
