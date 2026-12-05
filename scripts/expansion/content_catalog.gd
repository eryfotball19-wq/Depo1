extends RefCounted
var data:Dictionary={}
var items:Dictionary={}
var gems:Dictionary={}
func _init()->void:
 data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/expansion/catalog.json"))
 apply_quality_assets()
 for entry:Dictionary in data.items:items[entry.id]=entry
 for entry:Dictionary in data.gems:gems[entry.id]=entry
func chapter(number:int)->Dictionary:
 return data.chapters[number-1].duplicate(true) if number>=1 and number<=200 else {}
func tower(number:int)->Dictionary:
 return data.towers[number-1].duplicate(true) if number>=1 and number<=20 else {}
func missing_assets()->Array[String]:
 var missing:Array[String]=[]
 for file:String in data.assets:
  if not FileAccess.file_exists(file):missing.append(file)
 return missing
func chapter_art_ready(number:int)->bool:
 if chapter(number).is_empty():return false
 var spec:Dictionary=tower((number-1)/10+1)
 if not FileAccess.file_exists(spec.map):return false
 for enemy:Dictionary in spec.enemies:
  if not FileAccess.file_exists(enemy.texture):return false
 return true

func apply_quality_assets()->void:
 var maps:Dictionary={};var enemies:Dictionary={}
 var path:String="res://assets/quality_0090/maps/index.json"
 if FileAccess.file_exists(path):maps=JSON.parse_string(FileAccess.get_file_as_string(path)).get("maps",{})
 path="res://assets/quality_0090/enemy_index.json"
 if FileAccess.file_exists(path):enemies=JSON.parse_string(FileAccess.get_file_as_string(path)).get("enemies",{})
 for spec:Dictionary in data.towers:
  if maps.has(str(spec.id)):spec.map_art=maps[str(spec.id)];spec.map=spec.map_art.texture
  for actor:Dictionary in spec.enemies:
   if enemies.has(str(actor.id)):actor.art=enemies[str(actor.id)];actor.texture=actor.art.texture
