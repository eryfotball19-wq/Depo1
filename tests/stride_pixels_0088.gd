extends SceneTree
## Actual GPU pixels: isolate a fixed authored attack from body recoil/camera.
const Stride=preload("res://scripts/locomotion_stride.gd")
var sprite:Sprite2D
var material_pose:ShaderMaterial
func _initialize()->void:call_deferred("run")
func snap(path:String)->void:
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path)
func run()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(256,256);root.transparent_bg=true
 sprite=Sprite2D.new();sprite.centered=false;sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR;root.add_child(sprite)
 material_pose=ShaderMaterial.new();material_pose.shader=load("res://assets/combat/pose_blend_0088.gdshader");sprite.material=material_pose
 var index:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/motion_0087/index.json"))
 var directory:String=OS.get_environment("STRIDE_PIXEL_DIR");DirAccess.make_dir_recursive_absolute(directory)
 for id:String in index.characters:
  for row in 3:
   sprite.texture=ImageTexture.create_from_image(Image.load_from_file(index.characters[id].rows[row].frames.a2.texture));material_pose.set_shader_parameter("pose_b",sprite.texture)
   material_pose.set_shader_parameter("stride_center_guard",id=="golge" and row==0)
   for direction:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
    var prefix:String=directory.path_join(id+"-"+str(row)+("-horizontal" if direction.x else "-vertical"))
    material_pose.set_shader_parameter("attack_stride",false)
    await snap(prefix+"-rest.png")
    material_pose.set_shader_parameter("attack_stride",true)
    for step in 4:
     var phase:float=step*.25
     material_pose.set_shader_parameter("stride_left",Stride.foot_offset(phase,direction,1.))
     material_pose.set_shader_parameter("stride_right",Stride.foot_offset(phase+.5,direction,1.))
     await snap(prefix+"-"+str(step)+".png")
 print("STRIDE_PIXELS_DONE");quit()
