extends SceneTree
const Art=preload("res://scripts/project_art.gd")
var count:int=0
var fixture:Node2D
func _initialize()->void:call_deferred("start")
func start()->void:
 root.size=Vector2i(720,1280)
 var background:=ColorRect.new();background.color=Color("20362b");background.size=Vector2(720,1280);root.add_child(background)
 fixture=preload("res://tests/impact_fixture_0084.gd").new();root.add_child(fixture)
 var font:Font=Art.font("res://assets/fonts/ui_bold.ttf")
 var art:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/monsters/catalog.json"))["thorn_brute"]
 var region:Array=art["frames"][0]["region"];var anchor:Array=art["frames"][0]["anchor"]
 var texture:=AtlasTexture.new();texture.atlas=Art.texture(art["texture"]);texture.region=Rect2(region[0],region[1],region[2],region[3])
 var styles:Array=["arrow","bolt","ice","fire","soul","lightning","dagger","star"]
 for row in styles.size():
  var label:=Label.new();label.text=styles[row];label.position=Vector2(15,105+row*140);label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",16);root.add_child(label)
  for column in 3:
   var at:=Vector2(210+column*180,110+row*140)
   var target:=Sprite2D.new();target.centered=false;target.texture=texture;target.scale=Vector2.ONE*(88./float(art["source_height"]))
   target.position=at+Vector2(0,40)-Vector2(anchor[0],anchor[1])*target.scale;fixture.add_child(target)
   fixture.active_effects.append({"active":true,"kind":"impact","style":styles[row],"pos":at,"direction":Vector2.RIGHT,"critical":false,"age":[.025,.22,.62][column],"life":1.})
 var renderer=preload("res://scripts/impact_renderer.gd").new();fixture.add_child(renderer);renderer.setup(fixture)
 for column in 3:
  var label:=Label.new();label.text=["Temas","Ana etki","Sönüm"][column];label.position=Vector2(175+column*180,20);label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",20);root.add_child(label)
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/workspace/artifacts/impact_review_0084.png")
 print("IMPACT_ATLAS_REVIEW 24 cells captured")
 quit()
