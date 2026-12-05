extends Control
## "KULELER / ENVANTER / KRİSTALLER" paneli. Kuleler sekmesi ana menüden savaşa
## giden yoldur: kule kartları -> bölüm ızgarası -> BÖLÜME GİR.
## Bütün dokunmatik girdi _input içinde işlenir; tıklanabilir her şey bir Button
## olmalı ve ya `buttons` (kaydırma alanı) ya da fixed_buttons() içinde yer almalı.
const Imported=preload("res://scripts/expansion/expansion_art.gd")
const UITheme=preload("res://scripts/ui_theme.gd")
const DESIGN:=Vector2(680,1160)
const SLOT_NAMES:={"weapon":"Silah","head":"Başlık","armor":"Zırh","gloves":"Eldiven","boots":"Çizme","accessory":"Aksesuar"}
const SLOTS:=["weapon","head","armor","gloves","boots","accessory"]
var host:CanvasLayer
var game:Node
var panel:PanelContainer
var body:VBoxContainer
var scroll:ScrollContainer
var heading:Label
var notice:Label
var gold_label:Label
var close_button:Button
var back_button:Button
var start_button:Button
var tab_buttons:Array[Button]=[]
var buttons:Array[Button]=[]
var tab:String="towers"
var view:String="list"
var chosen_tower:int=1
var chosen_chapter:int=1
var socket_item:String=""
var touch_id:int=-1
var touch_start:=Vector2.ZERO
var tiles:Dictionary={}
var detail:VBoxContainer
var reveal_serial:int=0
var fade_tween:Tween

## Small vector icons, so no glyph has to exist in the UI font.
class Glyph extends Control:
	var kind:String
	var ink:Color
	func _init(shape:String,tint:Color,side:float)->void:
		kind=shape;ink=tint;custom_minimum_size=Vector2(side,side);size=custom_minimum_size;mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw()->void:
		var u:float=minf(size.x,size.y);var o:Vector2=(size-Vector2(u,u))*.5
		match kind:
			"lock":
				draw_arc(o+Vector2(.5,.44)*u,u*.2,PI,TAU,20,ink,u*.09,true)
				draw_line(o+Vector2(.3,.43)*u,o+Vector2(.3,.52)*u,ink,u*.09)
				draw_line(o+Vector2(.7,.43)*u,o+Vector2(.7,.52)*u,ink,u*.09)
				var sb:=StyleBoxFlat.new();sb.bg_color=ink;sb.set_corner_radius_all(maxi(1,int(u*.09)));sb.anti_aliasing=true
				draw_style_box(sb,Rect2(o+Vector2(.18,.5)*u,Vector2(.64,.42)*u))
				draw_circle(o+Vector2(.5,.66)*u,u*.065,Color(0,0,0,.6),true,-1.,true)
				draw_line(o+Vector2(.5,.68)*u,o+Vector2(.5,.8)*u,Color(0,0,0,.6),u*.05)
			"check":
				draw_polyline(PackedVector2Array([o+Vector2(.2,.52)*u,o+Vector2(.42,.74)*u,o+Vector2(.82,.28)*u]),ink,u*.15,true)
			"coin":
				var c:Vector2=o+Vector2(.5,.5)*u
				draw_circle(c,u*.46,ink.darkened(.5),true,-1.,true)
				draw_circle(c+Vector2(0,-u*.03),u*.42,ink,true,-1.,true)
				draw_arc(c+Vector2(0,-u*.03),u*.27,0,TAU,28,ink.darkened(.28),u*.07,true)
				draw_circle(c+Vector2(-u*.13,-u*.17),u*.07,Color(1,1,1,.55),true,-1.,true)
			"crown":
				var pts:=PackedVector2Array([Vector2(.1,.8),Vector2(.1,.34),Vector2(.31,.55),Vector2(.5,.2),Vector2(.69,.55),Vector2(.9,.34),Vector2(.9,.8)])
				for i in pts.size():pts[i]=o+pts[i]*u
				draw_colored_polygon(pts,ink)
				for tip:Vector2 in [Vector2(.1,.3),Vector2(.5,.16),Vector2(.9,.3)]:draw_circle(o+tip*u,u*.08,ink,true,-1.,true)
			"gem":
				var pts:=PackedVector2Array([Vector2(.5,.08),Vector2(.88,.4),Vector2(.5,.94),Vector2(.12,.4)])
				for i in pts.size():pts[i]=o+pts[i]*u
				draw_colored_polygon(pts,ink)
				draw_colored_polygon(PackedVector2Array([pts[0],pts[1],o+Vector2(.5,.4)*u]),ink.lightened(.35))
			"play":
				draw_colored_polygon(PackedVector2Array([o+Vector2(.28,.16)*u,o+Vector2(.84,.5)*u,o+Vector2(.28,.84)*u]),ink)

## Rounded progress bar.
class Meter extends Control:
	var ratio:float
	var fill:Color
	var back:Color
	func _init(value:float,tint:Color,base:Color,height:float)->void:
		ratio=clampf(value,0.,1.);fill=tint;back=base;custom_minimum_size=Vector2(0,height);mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw()->void:
		var r:int=int(size.y*.5);var sb:=StyleBoxFlat.new();sb.bg_color=back;sb.set_corner_radius_all(r);sb.anti_aliasing=true
		draw_style_box(sb,Rect2(Vector2.ZERO,size))
		if ratio<=0.:return
		var f:=StyleBoxFlat.new();f.bg_color=fill;f.set_corner_radius_all(r);f.anti_aliasing=true
		var w:float=maxf(size.y,size.x*ratio);draw_style_box(f,Rect2(Vector2.ZERO,Vector2(w,size.y)))
		draw_line(Vector2(r,size.y*.3),Vector2(w-r,size.y*.3),Color(1,1,1,.28),maxf(1.,size.y*.18))

func setup(ui:CanvasLayer,controller:Node)->void:
	host=ui;game=controller;name="TowerAndEquipment";z_index=40;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p:Dictionary=UITheme.palette()
	var shade:=gradient_rect(PackedColorArray([Color(p.bg_top,.97),Color(p.bg_bottom,.985)]),PackedFloat32Array([0.,1.]),true)
	shade.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var halo:=radial_rect(Color(p.glow,.16));add_child(halo);halo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);halo.offset_bottom=560;halo.offset_top=-200
	panel=PanelContainer.new();panel.custom_minimum_size=DESIGN
	var frame:StyleBoxFlat=UITheme.box(Color(p.panel,.96),p.border,26,2,Color(0,0,0,.6),28)
	frame.content_margin_left=15;frame.content_margin_right=15;frame.content_margin_top=14;frame.content_margin_bottom=16
	panel.add_theme_stylebox_override("panel",frame);add_child(panel)
	var layout:=VBoxContainer.new();layout.add_theme_constant_override("separation",10);panel.add_child(layout)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",12);header.custom_minimum_size=Vector2(0,52);layout.add_child(header)
	var crest:=Glyph.new("crown",p.accent,34);crest.size_flags_vertical=Control.SIZE_SHRINK_CENTER;header.add_child(crest)
	heading=UITheme.label("CANAVAR KULESİ",28,p.accent_hot,true,3);heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;header.add_child(heading)
	var chip:=PanelContainer.new();chip.mouse_filter=Control.MOUSE_FILTER_IGNORE;chip.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var chip_style:StyleBoxFlat=UITheme.box(Color(0,0,0,.4),Color(p.accent,.55),22,1);chip_style.content_margin_left=10;chip_style.content_margin_right=16;chip_style.content_margin_top=5;chip_style.content_margin_bottom=5
	chip.add_theme_stylebox_override("panel",chip_style);header.add_child(chip)
	var chip_row:=HBoxContainer.new();chip_row.add_theme_constant_override("separation",8);chip.add_child(chip_row)
	chip_row.add_child(Glyph.new("coin",p.accent,28))
	gold_label=UITheme.label("0",22,p.accent_hot);gold_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;chip_row.add_child(gold_label)
	layout.add_child(divider(2))
	var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",8);layout.add_child(tabs)
	for entry in [["KULELER","towers"],["ENVANTER","gear"],["KRİSTALLER","gems"]]:
		var b:=Button.new();b.text=entry[0];b.custom_minimum_size=Vector2(0,56);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.set_meta("tab",entry[1])
		tabs.add_child(b);prime(b);UITheme.style_button(b,false,14,19);b.pressed.connect(open.bind(entry[1]));tab_buttons.append(b)
	notice=UITheme.label("",16,p.muted,false);notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.custom_minimum_size=Vector2(640,44)
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;layout.add_child(notice)
	scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(650,0);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER;layout.add_child(scroll)
	body=new_body();scroll.add_child(body)
	var footer:=HBoxContainer.new();footer.add_theme_constant_override("separation",12);footer.custom_minimum_size=Vector2(0,72);layout.add_child(footer)
	back_button=Button.new();back_button.text="‹ KULELER";back_button.custom_minimum_size=Vector2(210,70);footer.add_child(back_button);prime(back_button);UITheme.style_button(back_button,false,18,21);back_button.pressed.connect(show_towers)
	close_button=Button.new();close_button.text="ANA MENÜ";close_button.custom_minimum_size=Vector2(210,70);close_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;footer.add_child(close_button);prime(close_button);UITheme.style_button(close_button,false,18,21);close_button.pressed.connect(dismiss)
	start_button=Button.new();start_button.text="BÖLÜME GİR";start_button.custom_minimum_size=Vector2(0,72);start_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;start_button.size_flags_stretch_ratio=1.7
	footer.add_child(start_button);prime(start_button);UITheme.style_button(start_button,true,20,26);start_button.pressed.connect(start_selected)
	get_viewport().size_changed.connect(reflow);reflow();hide()
func reflow()->void:
	# Width-limited (tall) screens get a taller panel so the list uses the extra height.
	var extent:Vector2=get_viewport_rect().size;var fit:float=maxf(.01,minf((extent.x-20.)/DESIGN.x,(extent.y-20.)/DESIGN.y))
	panel.custom_minimum_size=Vector2(DESIGN.x,maxf(DESIGN.y,(extent.y-20.)/fit));panel.size=panel.custom_minimum_size
	panel.scale=Vector2.ONE*fit;panel.position=(extent-panel.size*panel.scale)*.5
func dismiss()->void:hide();host.refresh_visibility()

# --- shared building blocks -------------------------------------------------
func new_body()->VBoxContainer:
	var v:=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",12);return v
## Replaces the scroll content. With `fade` the old content stays on screen as a
## clipped ghost that fades out while the new content enters.
func clear(fade:bool=false)->void:
	buttons.clear();touch_id=-1;tiles.clear();detail=null
	var old:=body;var offset:float=scroll.scroll_vertical
	scroll.remove_child(old);body=new_body();scroll.add_child(body);scroll.scroll_vertical=0
	if not fade or not visible or old.get_child_count()==0:old.queue_free();return
	var ghost:=Control.new();ghost.name="Ghost";ghost.clip_contents=true;ghost.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(ghost)
	ghost.position=scroll.global_position-global_position;ghost.size=scroll.size;ghost.scale=panel.scale
	ghost.add_child(old);old.position=Vector2(0,-offset);old.size.x=scroll.size.x
	var t:=ghost.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(ghost,"modulate:a",0.,.18);t.tween_property(old,"position:y",-offset-18.,.18)
	t.chain().tween_callback(ghost.queue_free)
func text(value:String,size:int=19)->Label:
	var l:Label=UITheme.label(value,size,UITheme.color("text"),false);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(l);return l
func button(parent:Node,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(300,56);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(b);prime(b);UITheme.style_button(b,false,14,19);b.pressed.connect(callback);buttons.append(b);return b
func picture(parent:Node,spec:Dictionary,height:float)->TextureRect:
	if spec.is_empty():return null
	var image:=TextureRect.new();image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;image.texture=Imported.texture(spec,384);image.material=Imported.material(spec);image.custom_minimum_size=Vector2(100,height);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(image)
	return image
func card(parent:Node,bg:Color,edge:Color,separation:int=8)->VBoxContainer:
	var frame:=PanelContainer.new();frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:StyleBoxFlat=UITheme.box(bg,edge,18,1);style.content_margin_top=14;style.content_margin_bottom=14
	frame.add_theme_stylebox_override("panel",style);parent.add_child(frame)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",separation);frame.add_child(v);return v
## UITheme reads these metas with get_meta(key, null), which logs an error when
## the key is missing; seed them so the shared helpers run silently.
func prime(node:Control)->void:
	for key in ["press_tween","enter_tween"]:
		if not node.has_meta(key):node.set_meta(key,false)
func quiet(node:Control)->Control:node.mouse_filter=Control.MOUSE_FILTER_IGNORE;return node
## Anchors `node` across the parent's width, `top` px down and `height` tall.
func band(node:Control,parent:Control,left:float,right:float,top:float,height:float,from_bottom:bool=false)->Control:
	parent.add_child(node);node.anchor_left=0.;node.anchor_right=1.;node.anchor_top=1. if from_bottom else 0.;node.anchor_bottom=node.anchor_top
	node.offset_left=left;node.offset_right=-right
	if from_bottom:node.offset_top=-top-height;node.offset_bottom=-top
	else:node.offset_top=top;node.offset_bottom=top+height
	return node
func gradient_rect(colors:PackedColorArray,offsets:PackedFloat32Array,vertical:bool)->TextureRect:
	var g:=Gradient.new();g.offsets=offsets;g.colors=colors
	var t:=GradientTexture2D.new();t.gradient=g;t.width=4 if vertical else 64;t.height=64 if vertical else 4;t.fill_from=Vector2.ZERO;t.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
	var r:=TextureRect.new();r.texture=t;r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_SCALE;r.mouse_filter=Control.MOUSE_FILTER_IGNORE;return r
func radial_rect(tint:Color)->TextureRect:
	var g:=Gradient.new();g.offsets=PackedFloat32Array([0.,1.]);g.colors=PackedColorArray([tint,Color(tint,0.)])
	var t:=GradientTexture2D.new();t.gradient=g;t.width=128;t.height=128;t.fill=GradientTexture2D.FILL_RADIAL;t.fill_from=Vector2(.5,.5);t.fill_to=Vector2(.5,0.)
	var r:=TextureRect.new();r.texture=t;r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_SCALE;r.mouse_filter=Control.MOUSE_FILTER_IGNORE;return r
func divider(height:int)->TextureRect:
	var a:Color=UITheme.color("accent")
	var d:=gradient_rect(PackedColorArray([Color(a,0.),Color(a,.7),Color(a,0.)]),PackedFloat32Array([0.,.5,1.]),false);d.custom_minimum_size=Vector2(0,height);return d
func caption(value:String,size:int,ink:Color,spacing:int=2)->Label:
	var l:Label=UITheme.label(value,size,ink,true,spacing);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
## Small pill-shaped label (badges, ribbons, status chips).
func pill(value:String,size:int,ink:Color,bg:Color,edge:Color)->Label:
	var l:=caption(value,size,ink,1);var s:StyleBoxFlat=UITheme.box(bg,edge,12,1)
	s.content_margin_left=10;s.content_margin_right=10;s.content_margin_top=2;s.content_margin_bottom=2;l.add_theme_stylebox_override("normal",s);return l
## Crops a texture to `aspect` (w/h); `focus` 0 = top, .5 = centre.
func crop(tex:Texture2D,aspect:float,focus:float)->Texture2D:
	if tex==null:return null
	var base:Texture2D=tex;var area:=Rect2(Vector2.ZERO,tex.get_size())
	if tex is AtlasTexture and (tex as AtlasTexture).atlas!=null:base=(tex as AtlasTexture).atlas;area=(tex as AtlasTexture).region
	var region:Rect2=area
	if area.size.x/area.size.y>aspect:region.size.x=area.size.y*aspect;region.position.x+=(area.size.x-region.size.x)*.5
	else:region.size.y=area.size.x/aspect;region.position.y+=(area.size.y-region.size.y)*focus
	var a:=AtlasTexture.new();a.atlas=base;a.region=region;a.filter_clip=true;return a
func art_rect(spec:Dictionary,aspect:float,limit:int=384)->TextureRect:
	var r:=TextureRect.new();r.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not spec.is_empty():r.texture=crop(Imported.texture(spec,limit),aspect,.06);r.material=Imported.material(spec)
	return r
func set_styles(b:Button,normal:StyleBoxFlat,hover:StyleBoxFlat)->void:
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("hover",hover);b.add_theme_stylebox_override("pressed",hover)
	b.add_theme_stylebox_override("disabled",normal);b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
func plain_button(min_size:Vector2,callback:Callable)->Button:
	var b:=Button.new();b.custom_minimum_size=min_size;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.clip_contents=false
	b.pressed.connect(callback);buttons.append(b);prime(b);UITheme.add_motion(b);return b
func style_tab(b:Button,active:bool)->void:
	var p:Dictionary=UITheme.palette()
	var bg:Color=Color(p.accent,.17) if active else Color(0,0,0,.3);var edge:Color=p.accent if active else Color(p.border,.55)
	b.add_theme_stylebox_override("normal",UITheme.box(bg,edge,14,2,Color(p.glow,.28) if active else Color.TRANSPARENT,10 if active else 0))
	b.add_theme_stylebox_override("hover",UITheme.box(bg.lightened(.08),p.accent_hot,14,2,Color(p.glow,.3),10))
	b.add_theme_color_override("font_color",p.accent_hot if active else p.muted)
func frontier()->int:return clampi(int(game.expansion.data.unlocked),1,200)
func cleared(n:int)->int:return int(game.expansion.data.cleared.get(str(n),0))
func refresh_header()->void:
	gold_label.text=group_digits(int(game.expansion.data.gold))
	for b in tab_buttons:style_tab(b,str(b.get_meta("tab"))==tab)
func group_digits(value:int)->String:
	var s:String=str(absi(value));var out:String=""
	while s.length()>3:out="."+s.substr(s.length()-3)+out;s=s.substr(0,s.length()-3)
	return s+out
func decimal(value:float)->String:return ("%.2f"%value).replace(".",",")
func update_footer()->void:
	var chapter_view:bool=tab=="towers" and view=="chapters"
	back_button.visible=chapter_view;close_button.visible=not chapter_view;start_button.visible=tab=="towers"
	close_button.size_flags_horizontal=Control.SIZE_FILL if tab=="towers" else Control.SIZE_EXPAND_FILL
	if tab!="towers":return
	var n:int=chosen_chapter if chapter_view else frontier();var ready:bool=game.campaign.is_unlocked(n)
	start_button.disabled=not ready
	start_button.text=("BÖLÜME GİR" if ready else "KİLİTLİ") if chapter_view else "DEVAM ET · BÖLÜM %d"%n

# --- entrance animation -----------------------------------------------------
## Fades and lifts in the given nodes once their containers have been laid out.
## Only nodes inside the visible scroll window are staggered.
func reveal(nodes:Array,focus:Control=null)->void:
	reveal_serial+=1;var serial:int=reveal_serial
	for node:CanvasItem in nodes:node.modulate.a=0.
	await get_tree().process_frame
	await get_tree().process_frame
	if serial!=reveal_serial or not visible:
		for node in nodes:
			if is_instance_valid(node):node.modulate.a=1.
		return
	var s:float=maxf(.001,panel.scale.y);var top:float=0.
	if focus!=null and is_instance_valid(focus):
		top=maxf(0.,(focus.global_position.y-body.global_position.y)/s-18.);scroll.scroll_vertical=int(top);top=float(scroll.scroll_vertical)
	var window:=Rect2(0,top,scroll.size.x,scroll.size.y);var staged:Array=[]
	for node:Control in nodes:
		if not is_instance_valid(node):continue
		var rect:=Rect2((node.global_position-body.global_position)/s,node.size)
		if window.intersects(rect):staged.append(node)
		else:node.modulate.a=1.
	for node:Control in staged:prime(node)
	UITheme.stagger_in(staged,.05,28.,.34)
func fade_in_panel()->void:
	if fade_tween!=null and fade_tween.is_valid():fade_tween.kill()
	modulate.a=0.;fade_tween=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT);fade_tween.tween_property(self,"modulate:a",1.,.22)

# --- tabs -------------------------------------------------------------------
func open(mode:String="towers")->void:
	var fresh:bool=not visible;var changed:bool=fresh or mode!=tab or view!="list";var back_from:int=chosen_tower if view=="chapters" else 0
	tab=mode;view="list";clear(changed and not fresh);show();host.refresh_visibility()
	if fresh:fade_in_panel()
	var id:String=str(game.catalog[game.hero.current_index].id);var p:Dictionary=UITheme.palette()
	refresh_header()
	notice.text="İlerleme %d/200 bölüm · Sıradaki bölümü tamamlayarak yeni bölümler aç."%game.expansion.data.cleared.size() if mode=="towers" else str(game.catalog[game.hero.current_index].name)+" · Kuşanılan eşya savaş niteliklerini etkiler. Karakterin çizilmiş kıyafeti değişmez."
	var entering:Array=[];var focus:Control=null
	if mode=="towers":
		var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",14);grid.add_theme_constant_override("v_separation",14);body.add_child(grid)
		var target:int=back_from if back_from>0 else (frontier()-1)/10+1
		for tower:Dictionary in game.content.data.towers:
			var c:=tower_card(tower);grid.add_child(c);entering.append(c)
			if int(tower.number)==target and target>2:focus=c
	elif mode=="gear":
		for item:Dictionary in game.content.data.items:
			if item["class"]!=game.content.data.character_classes[id] or (item.character!="" and item.character!=id):continue
			var count:int=int(game.expansion.data.owned.get(item.id,0));var equipped:bool=game.expansion.data.loadouts.get(id,{}).get(item.slot,"")==item.id
			var rarity:Dictionary=game.content.data.rarities[int(item.tier)]
			var box:=card(body,Color(p.panel_alt,.75),Color(p.accent,.8) if equipped else Color(p.border,.7));picture(box,item.art,110)
			var title:Label=UITheme.label(str(item.name)+" · "+str(rarity.name)+" ×"+str(count),18,Color(str(rarity.color)).lightened(.25));title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(title)
			var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);box.add_child(row)
			var equip:=button(row,"ÇIKAR" if equipped else "KUŞAN",equip_item.bind(id,str(item.id),equipped));equip.disabled=count<1
			var forge:=button(row,"3 KOPYAYI BİRLEŞTİR",combine_item.bind(str(item.id)));forge.disabled=int(item.tier)>=4 or count<3+(1 if equipped else 0)
			if int(item.tier)==0:
				var buy:=button(box,"KOPYA AL · 80 ALTIN",buy_item.bind(str(item.id)));buy.disabled=int(game.expansion.data.gold)<80
			entering.append(box.get_parent())
	elif mode=="gems":
		text("Kristal takmak için kuşanılmış eşyanı seç. Bir kristal başka eşyada kullanılıyorsa tekrar takılmaz.",18)
		for slot:String in game.expansion.data.loadouts.get(id,{}):
			var item_id:String=game.expansion.data.loadouts[id][slot];var item:Dictionary=game.content.items[item_id]
			button(body,("✓ " if socket_item==item_id else "")+str(item.name),choose_socket.bind(item_id))
		if socket_item!="" and game.expansion.data.sockets.has(socket_item):button(body,"TAKILI KRİSTALİ ÇIKAR",remove_gem)
		for gem:Dictionary in game.content.data.gems:
			var count:int=int(game.expansion.data.gems.get(gem.id,0))
			if count<=0:continue
			var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);body.add_child(row);picture(row,gem.art,72)
			button(row,str(gem.id)+" ×"+str(count),socket_gem.bind(str(gem.id)))
		if game.expansion.data.gems.is_empty():text("İlk bölüm zaferinden sonra kristal kazanırsın.")
		entering.append_array(body.get_children())
	update_footer();reflow()
	if changed:reveal(entering,focus)
func show_towers()->void:open("towers")

func tower_card(tower:Dictionary)->Button:
	var p:Dictionary=UITheme.palette();var number:int=int(tower.number);var first:int=int(tower.first_chapter);var last:int=int(tower.last_chapter)
	var reach:int=frontier();var unlocked:bool=first<=reach;var done:int=0
	for n in range(first,last+1):done+=1 if cleared(n)>0 else 0
	var total:int=last-first+1;var current:bool=unlocked and reach<=last and done<total;var complete:bool=done>=total
	var b:=plain_button(Vector2(0,340),chapters.bind(number));b.name="Tower%02d"%number
	var bg:Color=p.panel_alt if unlocked else Color(p.panel,.9).darkened(.25)
	var edge:Color=p.primary_border if current else (Color(p.accent,.75) if complete else (p.border if unlocked else Color(p.border,.4)))
	set_styles(b,UITheme.box(bg,edge,18,3 if current else 2,Color(p.glow,.4) if current else Color.TRANSPARENT,16 if current else 0),UITheme.box(bg.lightened(.08),p.accent_hot,18,3,Color(p.glow,.35),14))
	var frame:=Panel.new();frame.clip_contents=true;quiet(frame);frame.add_theme_stylebox_override("panel",UITheme.box(Color.BLACK,Color(edge,.6),10,1));band(frame,b,9,9,9,252)
	var art:=art_rect(tower.get("map_art",{}),300./250.);frame.add_child(art);art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not unlocked:art.modulate=Color(.3,.3,.38)
	band(gradient_rect(PackedColorArray([Color(0,0,0,0),Color(0,0,0,.88)]),PackedFloat32Array([0.,1.]),true),frame,0,0,0,130,true)
	var badge:=pill("%02d"%number,17,p.accent_hot,Color(0,0,0,.6),Color(p.accent,.6));frame.add_child(badge);badge.position=Vector2(8,8)
	if current:
		var ribbon:=pill("DEVAM",15,Color.WHITE,p.primary,p.primary_border);frame.add_child(ribbon);ribbon.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);ribbon.offset_left=-92;ribbon.offset_right=-8;ribbon.offset_top=8;ribbon.offset_bottom=36
	elif complete:
		var mark:=Glyph.new("check",p.accent_hot,30);frame.add_child(mark);mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);mark.offset_left=-38;mark.offset_right=-8;mark.offset_top=8;mark.offset_bottom=38
	if not unlocked:
		var lock:=Glyph.new("lock",Color(p.text,.85),62);frame.add_child(lock);lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER);lock.offset_left=-31;lock.offset_right=31;lock.offset_top=-62;lock.offset_bottom=0
		var shut:=caption("KİLİTLİ",16,Color(p.text,.8),3);band(shut,frame,0,0,132,26)
	var title:=UITheme.label(str(tower.name),23,p.accent_hot if unlocked else p.muted,true,1);band(title,frame,12,10,34,32,true)
	var boss:String=str(tower.enemies[3].name) if tower.enemies.size()>3 else ""
	var guard:=UITheme.label("Bekçi · "+boss,14,Color(p.text,.75) if unlocked else Color(p.muted,.7),false);band(guard,frame,12,10,10,22,true)
	var range_label:=UITheme.label("Bölüm %d–%d"%[first,last],16,p.muted,false);band(range_label,b,14,14,268,26)
	var count:=UITheme.label("%d/%d"%[done,total],17,p.accent_hot if done>0 else p.muted,true);count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;band(count,b,14,14,268,26)
	band(Meter.new(float(done)/total,p.accent if not complete else p.accent_hot,Color(0,0,0,.45),10),b,14,14,302,10)
	return b

# --- chapter list -----------------------------------------------------------
func chapters(number:int)->void:
	var tower:Dictionary=game.content.tower(number)
	if tower.is_empty():return
	var animate:bool=visible;chosen_tower=number;view="chapters";tab="towers";clear(animate)
	var p:Dictionary=UITheme.palette();var first:int=int(tower.first_chapter);var last:int=int(tower.last_chapter);var reach:int=frontier()
	chosen_chapter=first
	if reach>=first and reach<=last:chosen_chapter=reach
	elif reach>last:
		var stored:int=int(game.expansion.data.get("selected",first));chosen_chapter=stored if stored>=first and stored<=last else last
	refresh_header();notice.text="Bir bölüm seç ve BÖLÜME GİR’e dokun."
	var entering:Array=[]
	# Banner
	var banner:=Panel.new();banner.clip_contents=true;quiet(banner);banner.custom_minimum_size=Vector2(0,196)
	banner.add_theme_stylebox_override("panel",UITheme.box(Color.BLACK,Color(p.accent,.55),16,2));body.add_child(banner);entering.append(banner)
	var art:=art_rect(tower.get("map_art",{}),650./196.,0);banner.add_child(art);art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if first>reach:art.modulate=Color(.4,.4,.48)
	var side:=gradient_rect(PackedColorArray([Color(0,0,0,.9),Color(0,0,0,.55),Color(0,0,0,0)]),PackedFloat32Array([0.,.55,1.]),false);banner.add_child(side);side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band(gradient_rect(PackedColorArray([Color(0,0,0,0),Color(0,0,0,.7)]),PackedFloat32Array([0.,1.]),true),banner,0,0,0,70,true)
	var info:=VBoxContainer.new();info.add_theme_constant_override("separation",4);quiet(info);band(info,banner,22,180,16,170)
	info.add_child(UITheme.label("KULE %02d"%number,16,p.accent,true,4))
	info.add_child(UITheme.label(str(tower.name),36,p.accent_hot,true,2))
	var boss_row:=HBoxContainer.new();boss_row.add_theme_constant_override("separation",8);info.add_child(boss_row)
	boss_row.add_child(Glyph.new("crown",p.spark,22));boss_row.add_child(UITheme.label("Bekçi · "+str(tower.enemies[3].name),16,p.text,false))
	var done:int=0
	for n in range(first,last+1):done+=1 if cleared(n)>0 else 0
	var progress:=HBoxContainer.new();progress.add_theme_constant_override("separation",12);info.add_child(progress)
	var meter:=Meter.new(float(done)/(last-first+1),p.accent,Color(1,1,1,.16),12);meter.custom_minimum_size=Vector2(230,12);meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER;progress.add_child(meter)
	progress.add_child(UITheme.label("%d/%d TAMAMLANDI"%[done,last-first+1],15,p.accent_hot,true,1))
	# Chapter grid
	var section:=UITheme.label("BÖLÜMLER",16,p.muted,true,4);body.add_child(section);entering.append(section)
	var grid:=GridContainer.new();grid.columns=5;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",12);body.add_child(grid)
	for n in range(first,last+1):
		var tile:=chapter_tile(n);grid.add_child(tile);tiles[n]=tile;entering.append(tile)
	# Selected chapter details
	detail=card(body,Color(0,0,0,.3),Color(p.border,.85),10);entering.append(detail.get_parent())
	fill_detail();style_tiles();update_footer();reflow()
	if animate:reveal(entering)

func chapter_tile(n:int)->Button:
	var p:Dictionary=UITheme.palette();var stage:Dictionary=game.content.chapter(n)
	var unlocked:bool=game.campaign.is_unlocked(n);var next:bool=n==frontier() and cleared(n)==0;var boss:bool=bool(stage.get("final_boss",false))
	var b:=plain_button(Vector2(0,112),select_chapter.bind(n));b.name="Chapter%03d"%n
	if next:
		var halo:=Panel.new();quiet(halo);halo.show_behind_parent=true;halo.add_theme_stylebox_override("panel",UITheme.box(Color.TRANSPARENT,p.accent_hot,18,3,Color(p.glow,.7),18))
		b.add_child(halo);halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);halo.offset_left=-3;halo.offset_top=-3;halo.offset_right=3;halo.offset_bottom=3
		var pulse:=halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE);pulse.tween_property(halo,"modulate:a",.25,.8);pulse.tween_property(halo,"modulate:a",1.,.8)
	if boss:
		var crown:=Glyph.new("crown",p.spark if unlocked else Color(p.muted,.6),24);b.add_child(crown);crown.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);crown.offset_left=-12;crown.offset_right=12;crown.offset_top=8;crown.offset_bottom=32
	if unlocked:
		var num:=caption(str(n),36 if n<100 else 32,Color.WHITE if next else p.text,0);band(num,b,0,0,30 if boss else 22,50)
	else:
		var lock:=Glyph.new("lock",Color(p.muted,.8),40);b.add_child(lock);lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);lock.offset_left=-20;lock.offset_right=20;lock.offset_top=30 if boss else 24;lock.offset_bottom=lock.offset_top+40
		var small:=caption(str(n),17,Color(p.muted,.8),0);band(small,b,0,0,10,24,true)
	var tag:String="BOSS" if boss else ("SIRADA" if next else "")
	if unlocked and tag!="":band(caption(tag,13,p.accent_hot if next else p.spark,2),b,0,0,10,20,true)
	if cleared(n)>0:
		var seal:=Panel.new();quiet(seal);seal.add_theme_stylebox_override("panel",UITheme.box(Color("2f7a3a"),Color("bdf5a0"),13,2))
		b.add_child(seal);seal.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);seal.offset_left=-32;seal.offset_right=-6;seal.offset_top=6;seal.offset_bottom=32
		var tick:=Glyph.new("check",Color.WHITE,20);seal.add_child(tick);tick.position=Vector2(3,3)
	return b

func style_tiles()->void:
	var p:Dictionary=UITheme.palette();var reach:int=frontier()
	for n:int in tiles:
		var b:Button=tiles[n];var unlocked:bool=game.campaign.is_unlocked(n);var next:bool=n==reach and cleared(n)==0;var selected:bool=n==chosen_chapter
		var bg:Color=p.primary if next else (p.panel_alt if unlocked else Color(p.panel).darkened(.35))
		var edge:Color=p.primary_border if next else (Color(p.accent,.6) if cleared(n)>0 else (p.border if unlocked else Color(p.border,.35)))
		var width:int=2;var glow:Color=Color.TRANSPARENT;var glow_size:int=0
		if selected:edge=p.accent_hot;width=4;glow=Color(p.glow,.55);glow_size=12
		set_styles(b,UITheme.box(bg,edge,16,width,glow,glow_size),UITheme.box(bg.lightened(.1),p.accent_hot,16,width,Color(p.glow,.4),10))
		b.z_index=1 if selected else 0

func fill_detail()->void:
	if detail==null:return
	for node in detail.get_children():detail.remove_child(node);node.queue_free()
	var p:Dictionary=UITheme.palette();var n:int=chosen_chapter;var stage:Dictionary=game.content.chapter(n);var tower:Dictionary=game.content.tower(chosen_tower)
	if stage.is_empty() or tower.is_empty():return
	var unlocked:bool=game.campaign.is_unlocked(n);var wins:int=cleared(n);var boss:bool=bool(stage.get("final_boss",false))
	var top:=HBoxContainer.new();top.add_theme_constant_override("separation",10);detail.add_child(top)
	var title:=UITheme.label("BÖLÜM %d"%n,30,p.accent_hot,true,2);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(title)
	if boss:top.add_child(pill("BOSS",15,Color.WHITE,p.primary,p.primary_border))
	var state:Label
	if not unlocked:state=pill("KİLİTLİ",15,p.muted,Color(0,0,0,.4),Color(p.border,.5))
	elif wins>0:state=pill("TAMAMLANDI ×%d"%wins,15,Color("dfffd0"),Color("2f7a3a"),Color("bdf5a0"))
	else:state=pill("SIRADAKİ",15,p.accent_hot,Color(p.accent,.15),p.accent)
	state.size_flags_vertical=Control.SIZE_SHRINK_CENTER;top.add_child(state)
	var local:int=int(stage.get("local",n-int(tower.first_chapter)+1))
	detail.add_child(UITheme.label("%s · %d. kat"%[str(tower.name),local],16,p.muted,false))
	detail.add_child(divider(1))
	var facts:=GridContainer.new();facts.columns=2;facts.add_theme_constant_override("h_separation",16);facts.add_theme_constant_override("v_separation",6);detail.add_child(facts)
	var foes:Array=[]
	for enemy:Dictionary in tower.enemies:
		if str(enemy.role).begins_with("normal"):foes.append(str(enemy.name))
	var finale:String=""
	for enemy:Dictionary in tower.enemies:
		if str(enemy.role)==("boss" if boss else "elite"):finale=str(enemy.name)
	for row in [["Düşmanlar",", ".join(foes)],["Bölüm sonu",finale+(" (boss)" if boss else "")],["Düşman gücü","Can ×%s · Hasar ×%s"%[decimal(float(stage.health_scale)),decimal(float(stage.damage_scale))]]]:
		facts.add_child(UITheme.label(row[0],16,p.muted,false))
		var value:=UITheme.label(row[1],16,p.text,true);value.size_flags_horizontal=Control.SIZE_EXPAND_FILL;value.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;facts.add_child(value)
	detail.add_child(divider(1))
	var first_win:bool=wins==0
	detail.add_child(UITheme.label("İLK ZAFER ÖDÜLLERİ" if first_win else "TEKRAR ÖDÜLÜ",16,p.accent,true,3))
	var rewards:=HBoxContainer.new();rewards.alignment=BoxContainer.ALIGNMENT_CENTER;rewards.add_theme_constant_override("separation",12);detail.add_child(rewards)
	var gold:=reward_slot(rewards,group_digits(int(stage.first_clear_gold if first_win else stage.replay_gold)),"Altın",p.accent_hot)
	var coin:=Glyph.new("coin",p.accent,54);gold.add_child(coin);gold.move_child(coin,0);coin.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	if first_win:
		var hero:String=str(game.catalog[game.hero.current_index].id);var classes:Dictionary=game.content.data.character_classes
		if classes.has(hero):
			var slot:String=SLOTS[(n-1)%6];var family:String=hero+"_weapon" if slot=="weapon" else str(classes[hero])+"_"+slot
			var item:Dictionary=game.content.items.get(family+"_"+str(int(stage.equipment_tier)),{})
			if not item.is_empty():
				var rarity:Dictionary=game.content.data.rarities[int(item.tier)]
				var gear:=reward_slot(rewards,str(item.name),str(SLOT_NAMES.get(slot,slot))+" · "+str(rarity.name),Color(str(rarity.color)).lightened(.2))
				var img:=picture(gear,item.get("art",{}),54)
				if img!=null:gear.move_child(img,0)
		var gems:Array=game.content.data.gems
		if not gems.is_empty():
			var gem:Dictionary=gems[(n-1)%gems.size()]
			var stone:=reward_slot(rewards,"Kristal","×1",p.text)
			var shot:=picture(stone,gem.get("art",{}),54)
			if shot!=null:stone.move_child(shot,0)
func reward_slot(parent:Node,value:String,sub:String,ink:Color)->VBoxContainer:
	var p:Dictionary=UITheme.palette();var frame:=PanelContainer.new();frame.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.custom_minimum_size=Vector2(176,0)
	var s:StyleBoxFlat=UITheme.box(Color(p.panel_alt,.85),Color(p.border,.7),14,1);s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=8;s.content_margin_bottom=8
	frame.add_theme_stylebox_override("panel",s);parent.add_child(frame)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",2);frame.add_child(v)
	var main:=caption(value,17,ink,0);main.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(main)
	v.add_child(caption(sub,13,p.muted,0))
	return v
func select_chapter(n:int)->void:
	if n==chosen_chapter and game.campaign.is_unlocked(n):start(n);return
	chosen_chapter=n;style_tiles();fill_detail();update_footer()
	if detail!=null:
		var frame:Control=detail.get_parent();frame.modulate.a=.35
		frame.create_tween().set_trans(Tween.TRANS_SINE).tween_property(frame,"modulate:a",1.,.2)
	if tiles.has(n):
		var tile:Button=tiles[n];UITheme.tween_scale(tile,Vector2.ONE*1.06,.08)
		get_tree().create_timer(.09).timeout.connect(settle.bind(tile))
func settle(tile:Button)->void:
	if is_instance_valid(tile):UITheme.tween_scale(tile,Vector2.ONE,.2,Tween.TRANS_BACK)
func start_selected()->void:start(chosen_chapter if view=="chapters" else frontier())
func start(number:int)->void:
	hide()
	if not game.start_chapter(number):show();notice.text="Bu bölüm henüz açılamadı."

# --- equipment / gems -------------------------------------------------------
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
## Screen-space hit test that honours the panel's fit scale (get_global_rect does not).
func hit(node:Control,point:Vector2)->bool:return (node.get_global_transform()*Rect2(Vector2.ZERO,node.size)).has_point(point)
func fixed_buttons()->Array[Button]:
	var all:Array[Button]=[];all.append_array(tab_buttons);all.append_array([back_button,close_button,start_button]);return all
func _input(event:InputEvent)->void:
	if not visible:return
	if event is InputEventScreenTouch:
		if event.pressed:touch_id=event.index;touch_start=event.position
		elif touch_id==event.index:
			touch_id=-1
			if touch_start.distance_to(event.position)<22.:
				var all:Array[Button]=fixed_buttons()
				if hit(scroll,event.position):all.append_array(buttons)
				for b in all:
					if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and hit(b,event.position):b.pressed.emit();break
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		scroll.scroll_vertical-=roundi(event.relative.y/panel.scale.y);get_viewport().set_input_as_handled()

func buy_item(item:String)->void:
	var ok:bool=game.equipment.purchase(item);open("gear")
	if not ok:notice.text="Yeterli altın yok veya kayıt yapılamadı."
func remove_gem()->void:
	if game.equipment.unsocket(socket_item):game.refresh_equipment()
	open("gems")
