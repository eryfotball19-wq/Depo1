extends Node2D
## Visual pool only. Collision and damage remain in CombatManager's fixed-step pool.
const Art=preload("res://scripts/project_art.gd")
const ENERGY=["fire","ice","soul","lightning"]
var combat:Node2D
var sprites:Array[Sprite2D]=[]
var materials:Dictionary={}
var previous_visible:int=0
var last_time:float=-1.
func setup(owner_combat:Node2D)->void:
 combat=owner_combat;z_index=8
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var image:=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE)
 var texture:=ImageTexture.create_from_image(image)
 for i in ENERGY.size():
  var material:=ShaderMaterial.new();material.shader=preload("res://assets/combat/energy_atlas_0085.gdshader")
  material.set_shader_parameter("energy_atlas",Art.texture("res://assets/combat/energy_atlas_0085.png"))
  material.set_shader_parameter("element",i)
  materials[ENERGY[i]]=material
 for i in combat.PROJECTILE_CAPACITY:
  var sprite:=Sprite2D.new();sprite.texture=texture;sprite.hide();add_child(sprite);sprites.append(sprite)
func _process(_delta:float)->void:
 if not is_instance_valid(combat):return
 var fraction:float=combat.visual_fraction
 if combat.elapsed!=last_time:
  for material in materials.values():material.set_shader_parameter("effect_time",combat.elapsed)
  last_time=combat.elapsed
 var index:int=0
 for item in combat.active_projectiles:
  if not combat.visual_item_visible(item) or item["kind"] not in ENERGY or not combat.visible_world.grow(100).has_point(item["pos"]):continue
  var sprite:Sprite2D=sprites[index];index+=1
  if sprite.material!=materials[item["kind"]]:sprite.material=materials[item["kind"]]
  sprite.position=combat.projectile_render_position(item)-(item["direction"] as Vector2)*18.0
  sprite.rotation=(item["direction"] as Vector2).angle()
  var scale_factor:float=lerpf(.50,1.,smoothstep(0.,.045,float(item["age"])))
  sprite.scale=(Vector2(90,42) if item["kind"]=="fire" else (Vector2(84,48) if item["kind"]=="soul" else Vector2(78,36)))*scale_factor
  sprite.show()
 for i in range(index,previous_visible):sprites[i].hide()
 previous_visible=index
