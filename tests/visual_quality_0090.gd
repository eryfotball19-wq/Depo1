extends SceneTree
## Runtime asset/framing invariants; human native-resolution review is separate.
const Imported=preload("res://scripts/expansion/expansion_art.gd")
var game:Node
var checks:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
 checks.append({"name":label,"passed":ok})
 if not ok:push_error(label)
func texture_image(texture:Texture2D)->Image:
 return texture.atlas.get_image() if texture is AtlasTexture else texture.get_image()
func pictures(node:Node,result:Array)->void:
 if node is TextureRect and node.texture!=null:result.append(node)
 for child in node.get_children():pictures(child,result)
func run()->void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(720,1280)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 if not game.ready_for_play:check("main game starts",false);finish.call_deferred();return
 game.expansion.data.unlocked=200
 check("native viewport is720x1280",root.get_visible_rect().size==Vector2(720,1280))
 var enemy_count:int=0
 for number in range(1,21):
  check("tower starts "+str(number),game.start_chapter((number-1)*10+1))
  var map:Texture2D=game.world.map_texture
  check("map source at least1000pxwide "+str(number),map.get_width()>=1000)
  check("map source keeps3by4aspect "+str(number),absf(float(map.get_width())/float(map.get_height())-.75)<.003)
  var ground=game.world.ground_art;var bounds:Rect2=game.world.map_bounds
  check("map displayed without nonuniform stretching "+str(number),absf(ground.scale.x-ground.scale.y)<.00001 and (ground.texture.get_size()*ground.scale).distance_to(bounds.size)<.01 and ground.position.distance_to(bounds.position)<.01)
  check("camera uses real painted bounds "+str(number),game.camera.limit_left==roundi(bounds.position.x) and game.camera.limit_top==roundi(bounds.position.y) and game.camera.limit_right==roundi(bounds.end.x) and game.camera.limit_bottom==roundi(bounds.end.y))
  check("native hero framing remains readable "+str(number),game.camera.zoom.x>=.7 and game.camera.zoom.y>=.7)
  var thumb:Texture2D=Imported.texture(game.content.tower(number).map_art,384)
  var builds:int=Imported.texture_builds
  var same:Texture2D=Imported.texture(game.content.tower(number).map_art,384)
  check("map UI thumbnail capped andcached "+str(number),maxi(thumb.get_width(),thumb.get_height())<=384 and same==thumb and Imported.texture_builds==builds and texture_image(thumb).has_mipmaps())
  check("map world RGB has actual mipchain "+str(number),texture_image(map).has_mipmaps())
  var tower:Dictionary=game.content.tower(number)
  for enemy:Dictionary in tower.enemies:
   if number<=2:continue # Their source pictures are explicitly still absent.
   enemy_count+=1
   var spec:Dictionary=enemy.art;var id:String=str(enemy.id)
   var valid:bool=spec.has("rgba") and spec.has("anchor") and spec.has("visible_height") and FileAccess.file_exists(str(spec.get("rgba","")))
   check("enemy uses finalized RGBA registration "+id,valid)
   if not valid:continue
   var r:Array=spec.region;var anchor:Array=spec.anchor;var visible:float=float(spec.visible_height)
   var encoded:PackedByteArray=FileAccess.get_file_as_bytes(spec.rgba).decompress(int(r[2])*int(r[3])*4,FileAccess.COMPRESSION_GZIP)
   check("enemy RGBA bytes match crop "+id,encoded.size()==int(r[2])*int(r[3])*4)
   check("enemy anchor and visiblebody in crop "+id,visible>0. and visible<=float(r[3]) and float(anchor[0])>=0. and float(anchor[0])<=float(r[2]) and float(anchor[1])>0. and float(anchor[1])<=float(r[3]))
   var actor=game.combat.director.enemies[0]
   actor.mirrored=false;actor.facing=0;actor.state="idle";actor.hop_height=0.;actor.flash_age=1.;actor.attack_plan.clear()
   actor.set_expansion_art(spec)
   var image:Image=texture_image(actor.sprite.texture)
   check("enemy actual draw has RGBA alpha andmips "+id,image.get_format()==Image.FORMAT_RGBA8 and image.has_mipmaps())
   var geometry:bool=is_equal_approx(actor.source_height,visible) and absf(visible*actor.scale_factor-float(actor.stats.height))<.001
   var ground_error:float=(actor.sprite.position+actor.anchors[actor.frame]*actor.sprite.scale).length()
   check("actual enemy height and feet follow registration "+id,geometry and actor.anchors[actor.frame].distance_to(Vector2(anchor[0],anchor[1]))<.001 and ground_error<.001)
  game.interface.set_open(true)
 check("all72 new enemy registrations tested",enemy_count==72)
 game.interface.content_panel.open("towers")
 var nodes:Array=[];pictures(game.interface.content_panel.body,nodes)
 var ui_ok:bool=nodes.size()==20
 for node:TextureRect in nodes:ui_ok=ui_ok and maxi(node.texture.get_width(),node.texture.get_height())<=384 and node.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 check("actual twenty-card UI uses bounded mip textures",ui_ok)
 game.interface.content_panel.dismiss()
 finish.call_deferred()
func finish()->void:
 var passed:bool=true
 for item in checks:passed=passed and bool(item.passed)
 var report={"version":ProjectSettings.get_setting("application/config/version"),"passed":passed,"checks":checks,"native_test_viewport":[720,1280],"android_device_tested":false,"visual_approval":false,"scope":"runtime resolution, sampling, framing, anchor andcache invariants; human image review separate"}
 var file=FileAccess.open("res://docs/visual_quality_0090.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
 print("VISUAL_QUALITY_0090 ",checks.size()," ",passed)
 if game!=null:
  game.ready_for_play=false;game.hero.frozen=true;game.combat.set_physics_process(false);await game.combat.audio.drain();game.queue_free();await process_frame
 quit(0 if passed else 1)
