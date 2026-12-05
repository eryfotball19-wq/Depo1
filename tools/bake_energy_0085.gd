extends SceneTree
func _initialize()->void:call_deferred("bake")
func bake()->void:
 var viewport:=SubViewport.new();viewport.size=Vector2i(1536,192);viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.disable_3d=true;root.add_child(viewport)
 var image:=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE)
 var white:=ImageTexture.create_from_image(image)
 var shader:=Shader.new();shader.code=FileAccess.get_file_as_string("res://assets/combat/energy_projectile.gdshader").replace("render_mode unshaded;","render_mode unshaded, blend_disabled;")
 for row in 4:
  for frame in 16:
   var material:=ShaderMaterial.new();material.shader=shader
   material.set_shader_parameter("element",row);material.set_shader_parameter("effect_time",frame/24.)
   material.set_shader_parameter("ink",[Color("ff650b"),Color("55cfff"),Color("26edc5"),Color("ffd13a")][row])
   var art:=Sprite2D.new();art.texture=white;art.material=material;art.centered=false;art.position=Vector2(frame*96,row*48);art.scale=Vector2(96,48);viewport.add_child(art)
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var atlas:=viewport.get_texture().get_image()
 assert(atlas.save_png("res://assets/combat/energy_atlas_0085.png")==OK)
 print("ENERGY_ATLAS_0085 ",atlas.get_size())
 quit()
