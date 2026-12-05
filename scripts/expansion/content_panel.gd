extends Control
const Imported=preload("res://scripts/expansion/expansion_art.gd")
var host:CanvasLayer
var game:Node
var panel:PanelContainer
var body:VBoxContainer
var scroll:ScrollContainer
var heading:Label
var notice:Label
var close_button:Button
var buttons:Array[Button]=[]
var tab:String="towers"
var chosen_tower:int=1
var socket_item:String=""
var touch_id:int=-1
var touch_start:=Vector2.ZERO
func setup(ui:CanvasLayer,controller:Node)->void:
 host=ui;game=controller;name="TowerAndEquipment";z_index=40;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new();shade.color=Color(.02,.025,.055,.95);add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=PanelContainer.new();panel.custom_minimum_size=Vector2(680,1160);panel.add_theme_stylebox_override("panel",host.style(Color("101a2b"),Color("bba16c"),15,2));add_child(panel)
 var layout:=VBoxContainer.new();layout.add_theme_constant_override("separation",12);panel.add_child(layout)
 heading=host.make_label("",25,Color("ffe2a0"),true);layout.add_child(heading)
 var tabs:=HBoxContainer.new();layout.add_child(tabs)
 for entry in [["KULELER","towers"],["ENVANTER","gear"],["KRİSTALLER","gems"]]:
  var b:=Button.new();b.text=entry[0];b.custom_minimum_size=Vector2(210,54);host.apply_button(b);tabs.add_child(b);b.pressed.connect(open.bind(entry[1]))
 notice=host.make_label("",16,Color("c5d5e4"));notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.custom_minimum_size=Vector2(640,58);layout.add_child(notice)
 scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(650,875);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;layout.add_child(scroll)
 body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",12);scroll.add_child(body)
 close_button=Button.new();close_button.text="ANA MENÜ";close_button.custom_minimum_size=Vector2(650,58);host.apply_button(close_button);layout.add_child(close_button);close_button.pressed.connect(dismiss)
 get_viewport().size_changed.connect(reflow);reflow();hide()
func reflow()->void:
 var extent:Vector2=get_viewport_rect().size;panel.scale=Vector2.ONE*minf((extent.x-20.)/680.,(extent.y-20.)/1160.);panel.position=(extent-panel.size*panel.scale)*.5
func dismiss()->void:hide();host.refresh_visibility()
func clear()->void:
 buttons.clear();touch_id=-1
 for node in body.get_children():body.remove_child(node);node.queue_free()
 scroll.scroll_vertical=0
func text(value:String,size:int=19)->Label:
 var l:Label=host.make_label(value,size,Color("dce6f5"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(l);return l
func button(parent:Node,label:String,callback:Callable)->Button:
 var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(300,56);host.apply_button(b);parent.add_child(b);b.pressed.connect(callback);buttons.append(b);return b
func picture(parent:Node,spec:Dictionary,height:float)->void:
 if spec.is_empty():return
 var image:=TextureRect.new();image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;image.texture=Imported.texture(spec,384);image.material=Imported.material(spec);image.custom_minimum_size=Vector2(100,height);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(image)
func open(mode:String="towers")->void:
 tab=mode;clear();show();host.refresh_visibility();var id:String=str(game.catalog[game.hero.current_index].id)
 heading.text="CANAVAR KULESİ · %d ALTIN"%int(game.expansion.data.gold)
 notice.text="20 kule / 200 bölüm · Bir sonraki bölümü açmak için seçili bölümü tamamla." if mode=="towers" else str(game.catalog[game.hero.current_index].name)+" · Kuşanılan eşya savaş niteliklerini etkiler. Karakterin çizilmiş kıyafeti değişmez."
 if mode=="towers":
  var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",12);body.add_child(grid)
  for tower:Dictionary in game.content.data.towers:
   var box:=VBoxContainer.new();box.custom_minimum_size=Vector2(304,250);grid.add_child(box);picture(box,tower.map_art,180)
   button(box,"%02d · %s\n%03d–%03d"%[tower.number,tower.name,tower.first_chapter,tower.last_chapter],chapters.bind(int(tower.number)))
 elif mode=="gear":
  for item:Dictionary in game.content.data.items:
   if item["class"]!=game.content.data.character_classes[id] or (item.character!="" and item.character!=id):continue
   var count:int=int(game.expansion.data.owned.get(item.id,0));var equipped:bool=game.expansion.data.loadouts.get(id,{}).get(item.slot,"")==item.id
   var box:=VBoxContainer.new();body.add_child(box);picture(box,item.art,110)
   var title:Label=host.make_label(str(item.name)+" · "+str(game.content.data.rarities[int(item.tier)].name)+" ×"+str(count),18,Color("f0d8a8"));box.add_child(title)
   var row:=HBoxContainer.new();box.add_child(row)
   var equip:=button(row,"ÇIKAR" if equipped else "KUŞAN",equip_item.bind(id,str(item.id),equipped));equip.disabled=count<1
   var forge:=button(row,"3 KOPYAYI BİRLEŞTİR",combine_item.bind(str(item.id)));forge.disabled=int(item.tier)>=4 or count<3+(1 if equipped else 0)
   if int(item.tier)==0:
    var buy:=button(box,"KOPYA AL · 80 ALTIN",buy_item.bind(str(item.id)));buy.disabled=int(game.expansion.data.gold)<80
 elif mode=="gems":
  text("Kristal takmak için kuşanılmış eşyanı seç. Bir kristal başka eşyada kullanılıyorsa tekrar takılmaz.",18)
  for slot:String in game.expansion.data.loadouts.get(id,{}):
   var item_id:String=game.expansion.data.loadouts[id][slot];var item:Dictionary=game.content.items[item_id]
   button(body,("✓ " if socket_item==item_id else "")+str(item.name),choose_socket.bind(item_id))
  if socket_item!="" and game.expansion.data.sockets.has(socket_item):button(body,"TAKILI KRİSTALİ ÇIKAR",remove_gem)
  for gem:Dictionary in game.content.data.gems:
   var count:int=int(game.expansion.data.gems.get(gem.id,0))
   if count<=0:continue
   var row:=HBoxContainer.new();body.add_child(row);picture(row,gem.art,72)
   button(row,str(gem.id)+" ×"+str(count),socket_gem.bind(str(gem.id)))
  if game.expansion.data.gems.is_empty():text("İlk bölüm zaferinden sonra kristal kazanırsın.")
 reflow()
func chapters(number:int)->void:
 chosen_tower=number;clear();var tower:Dictionary=game.content.tower(number);notice.text=tower.name+" · Son bölümde "+str(tower.enemies[3].name)
 picture(body,tower.map_art,260)
 for n in range(int(tower.first_chapter),int(tower.last_chapter)+1):
  var label:String="BÖLÜM %03d%s"%[n," · BOSS" if n%10==0 else ""]
  if game.expansion.data.cleared.has(str(n)):label+=" · TAMAMLANDI"
  var b:=button(body,label,start.bind(n));b.disabled=not game.campaign.is_unlocked(n)
 reflow()
func start(number:int)->void:
 hide()
 if not game.start_chapter(number):show();notice.text="Bu bölüm henüz açılamadı."
func equip_item(id:String,item:String,equipped:bool)->void:
 var ok:bool=game.equipment.unequip(id,str(game.content.items[item].slot)) if equipped else game.equipment.equip(id,item)
 if ok:game.refresh_equipment()
 open("gear")
 if not ok:notice.text="Kuşanma kaydedilemedi; mevcut eşyan korundu."
func combine_item(item:String)->void:
 var ok:bool=game.equipment.combine(item);open("gear")
 if not ok:notice.text="Üç boş kopya gerekli; kuşanılmış kopya korunur."
func choose_socket(item:String)->void:socket_item=item;open("gems")
func socket_gem(gem:String)->void:
 var ok:bool=game.equipment.socket(socket_item,gem)
 if ok:game.refresh_equipment()
 open("gems");notice.text="Kristal takıldı." if ok else "Önce kuşanılmış eşyanı seç; kristal başka eşyada kullanılıyor olabilir."
func _input(event:InputEvent)->void:
 if not visible:return
 if event is InputEventScreenTouch:
  if event.pressed:touch_id=event.index;touch_start=event.position
  elif touch_id==event.index:
   touch_id=-1
   if touch_start.distance_to(event.position)<22.:
    if close_button.get_global_rect().has_point(event.position):dismiss()
    else:
     var all:Array[Button]=[]
     for node in panel.get_child(0).get_child(1).get_children():
      if node is Button:all.append(node)
     if scroll.get_global_rect().has_point(event.position):all.append_array(buttons)
     for b in all:
      if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):b.pressed.emit();break
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:
  scroll.scroll_vertical-=roundi(event.relative.y/panel.scale.y);get_viewport().set_input_as_handled()

func buy_item(item:String)->void:
 var ok:bool=game.equipment.purchase(item);open("gear")
 if not ok:notice.text="Yeterli altın yok veya kayıt yapılamadı."
func remove_gem()->void:
 if game.equipment.unsocket(socket_item):game.refresh_equipment()
 open("gems")
