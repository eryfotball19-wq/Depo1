extends Node2D
## A bounded pool of attached painted impacts. No particle nodes, per-hit materials,
## or world-space rings. Every live effect keeps the serial of the body it struck.
const KINDS:Array[String]=["arrow","bolt","ice","fire","soul","lightning","dagger","star"]
const CAPACITY:int=96
const Art=preload("res://scripts/project_art.gd")
const ANCHORS=[
 [Vector2(.497,.585),Vector2(.78,.57),Vector2(.79,.57),Vector2(.78,.57),Vector2(.76,.57)],
 [Vector2(.485,.596),Vector2(.78,.58),Vector2(.78,.58),Vector2(.77,.58),Vector2(.75,.58)],
 [Vector2(.461,.573),Vector2(.51,.56),Vector2(.53,.56),Vector2(.53,.55),Vector2(.53,.55)],
 [Vector2(.485,.571),Vector2(.43,.70),Vector2(.45,.69),Vector2(.44,.67),Vector2(.44,.65)],
 [Vector2(.495,.541),Vector2(.44,.57),Vector2(.47,.57),Vector2(.41,.57),Vector2(.445,.61)],
 [Vector2(.464,.497),Vector2(.455,.49),Vector2(.47,.48),Vector2(.45,.52),Vector2(.44,.52)],
 [Vector2(.49,.447),Vector2(.50,.45),Vector2(.50,.46),Vector2(.51,.47),Vector2(.50,.46)],
 [Vector2(.504,.428),Vector2(.46,.43),Vector2(.47,.43),Vector2(.47,.43),Vector2(.48,.43)]
]
var combat:Node2D
var sprites:Array[Sprite2D]=[]
var materials:Array[ShaderMaterial]=[]
var previous_visible:int=0
var active_count:int=0

func setup(owner_combat:Node2D)->void:
 combat=owner_combat;name="PaintedAttachedImpacts";z_index=8
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var atlas:Texture2D=Art.texture("res://assets/combat/impact_atlas_0084.png")
 var image:=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE)
 var quad:=ImageTexture.create_from_image(image)
 for row in KINDS.size():
  var material:=ShaderMaterial.new();material.shader=preload("res://assets/combat/impact_atlas_0084.gdshader")
  material.set_shader_parameter("impact_atlas",atlas)
  material.set_shader_parameter("style_row",row)
  material.set_shader_parameter("phase_anchors",PackedVector2Array(ANCHORS[row]))
  materials.append(material)
 for i in CAPACITY:
  var sprite:=Sprite2D.new();sprite.texture=quad
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  sprite.hide();add_child(sprite);sprites.append(sprite)

func _process(_delta:float)->void:
 if not is_instance_valid(combat):return
 var index:int=0
 var area:Rect2=combat.visible_world.grow(65.)
 for effect in combat.active_effects:
  if not combat.visual_item_visible(effect) or effect["kind"]!="impact" or not area.has_point(effect["pos"]):continue
  if index>=CAPACITY:break
  var style:int=KINDS.find(str(effect["style"]))
  if style<0:continue
  var sprite:Sprite2D=sprites[index];index+=1
  if sprite.material!=materials[style]:sprite.material=materials[style]
  sprite.position=effect["pos"]
  sprite.rotation=(effect["direction"] as Vector2).angle() if style in [0,1,6,7] else 0.
  var extent:Vector2=Vector2(68,48) if style==0 else (Vector2(56,42) if style==1 else (Vector2(48,48) if style==7 else Vector2(56,56)))
  sprite.scale=extent*(1.1 if bool(effect["critical"]) else 1.)
  var progress:float=clampf(combat.render_age(effect)/float(effect["life"]),0.,1.)
  # Vertex color transports per-instance animation time without duplicating material.
  sprite.self_modulate=Color(progress,0.,0.,1.)
  sprite.show()
 for i in range(index,previous_visible):sprites[i].hide()
 previous_visible=index;active_count=index
