extends Node2D
var active_effects:Array=[]
var visible_world:=Rect2(0,0,720,1280)
func visual_item_visible(effect:Dictionary)->bool:return effect["active"]
func render_age(effect:Dictionary)->float:return effect["age"]
