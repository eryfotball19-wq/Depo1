extends SceneTree
func _initialize()->void:call_deferred("start")
func texture(path:String)->Texture2D:
 if path.ends_with(".gz"):
  var bytes:=FileAccess.get_file_as_bytes(path).decompress(256*256*2,FileAccess.COMPRESSION_GZIP)
  return ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_RG8,bytes))
 return load("res://scripts/project_art.gd").texture(path)
func start()->void:
 var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/motion_0087/index-candidate.json"))
 var viewport:=SubViewport.new();viewport.size=Vector2i(1000,1440);viewport.transparent_bg=false;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.disable_3d=true;root.add_child(viewport)
 var bg:=ColorRect.new();bg.color=Color("26332b");bg.size=Vector2(1000,1440);viewport.add_child(bg)
 var row:int=0
 var direction:int=int(OS.get_environment("FLOW_ROW")) if not OS.get_environment("FLOW_ROW").is_empty() else 2
 for id in index.characters:
  var r:Dictionary=index.characters[id].rows[direction]
  var flow:Dictionary=r.flows.a1_a2
  for col in 5:
   var sprite:=Sprite2D.new();sprite.texture=texture(r.frames.a1.texture);sprite.centered=false;sprite.scale=Vector2.ONE*(180./256.);sprite.position=Vector2(col*200,row*180);viewport.add_child(sprite)
   var material:=ShaderMaterial.new();material.shader=load("res://assets/combat/pose_blend_0087.gdshader")
   material.set_shader_parameter("pose_b",texture(r.frames.a2.texture));material.set_shader_parameter("flow_ab",texture(flow.forward));material.set_shader_parameter("flow_ba",texture(flow.backward));material.set_shader_parameter("use_flow",true);material.set_shader_parameter("strict_parts",true);material.set_shader_parameter("blend",col*.25)
   material.set_shader_parameter("core_only",id not in ["gezgin","avci"])
   var h:Array=r.frames.a1.head;material.set_shader_parameter("head_center",Vector2(h[0],h[1]))
   sprite.material=material
   var label:=Label.new();label.text=id+" "+str(col*.25);label.position=sprite.position+Vector2(2,2);label.add_theme_font_size_override("font_size",13);viewport.add_child(label)
  row+=1
 await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
 viewport.get_texture().get_image().save_png("/workspace/artifacts/autofire-0087/core-flow-row"+str(direction)+".png")
 print("FLOW_PREVIEW_DONE ",direction);quit()
