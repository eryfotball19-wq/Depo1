extends Node2D
## One prebuilt ice mesh with per-enemy instances. No per-frame triangulation.
var director:Node2D
var ice_art:MultiMeshInstance2D
var instances:MultiMesh
var bar_back:=PackedVector2Array()
var bar_front:=PackedVector2Array()
var bar_colors:=PackedColorArray()
var had_bars:bool=false
var health_count:int=0
var frozen_count:int=0
func setup(owner_director:Node2D)->void:
 director=owner_director;name="SharedEnemyHealthAndIce";z_index=5
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var points:=PackedVector2Array();var colors:=PackedColorArray();var uv:=PackedVector2Array();var indices:=PackedInt32Array()
 for i in range(-1,2):
  var at:=Vector2(i*24.*.55,0. if i!=0 else 6.)
  var tip:Vector2=at+Vector2(i*3.,-(10.+absf(i)*4.))
  var n:int=points.size()
  for point in [at-Vector2(4,0),tip,at+Vector2(4,0),at+Vector2(0,3)]:
   points.append(point);colors.append(Color(.28,.78,.96,.85));uv.append(Vector2(i,0))
  indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
  # Fixed, narrow highlight geometry. It is part of the same immutable mesh.
  var normal:Vector2=(tip-at).orthogonal().normalized()*.65
  n=points.size()
  for point in [at-normal,tip-normal,tip+normal,at+normal]:
   points.append(point);colors.append(Color(.84,.98,1.,1.));uv.append(Vector2(i,0))
  indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
 var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
 instances=MultiMesh.new();instances.transform_format=MultiMesh.TRANSFORM_2D;instances.use_colors=true;instances.use_custom_data=true;instances.mesh=mesh;instances.instance_count=director.CAPACITY;instances.visible_instance_count=0
 ice_art=MultiMeshInstance2D.new();ice_art.multimesh=instances
 var material:=ShaderMaterial.new();material.shader=preload("res://assets/monsters/ice_status_instances.gdshader");ice_art.material=material;add_child(ice_art)
func sample_render(fraction:float)->void:
 var backs:=PackedVector2Array();var fronts:=PackedVector2Array();var inks:=PackedColorArray()
 health_count=0;frozen_count=0
 for enemy in director.enemies:
  if not enemy.enabled or not enemy.alive or not enemy.render_visible:continue
  var base:Vector2=to_local(enemy.render_ground(fraction))
  if not enemy.is_boss and enemy.health<enemy.max_health and enemy.flash_age<1.25:
   var origin:Vector2=base+Vector2(-24.,-float(enemy.stats["height"])-12.)
   backs.append(origin);backs.append(origin+Vector2(48,0))
   fronts.append(origin);fronts.append(origin+Vector2(48.*enemy.health/enemy.max_health,0))
   inks.append(Color("a7da80") if enemy.kind!="thorn_brute" else Color("edbd79"));health_count+=1
  if enemy.slow_timer<=0.:continue
  instances.set_instance_transform_2d(frozen_count,Transform2D(0.,base))
  instances.set_instance_color(frozen_count,Color(1.,1.,1.,minf(1.,enemy.slow_timer*5.)))
  instances.set_instance_custom_data(frozen_count,Color(enemy.radius/64.,0.,0.,0.));frozen_count+=1
 if instances.visible_instance_count!=frozen_count:instances.visible_instance_count=frozen_count
 if not backs.is_empty() or had_bars:
  bar_back=backs;bar_front=fronts;bar_colors=inks;queue_redraw()
 had_bars=not backs.is_empty()
func _draw()->void:
 if bar_back.is_empty():return
 draw_multiline(bar_back,Color(.04,.07,.04,.9),4.,true)
 draw_multiline_colors(bar_front,bar_colors,3.,true)
