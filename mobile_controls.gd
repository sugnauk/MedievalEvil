extends Control
var town
var movement=Vector2.ZERO
var sprint=false
var dodge=false
var joystick_id=-1
var joystick_center=Vector2.ZERO
var touches={}
var buttons={}
var menu_buttons={}
var enabled=false
var last_menu=false
var radius=85.0
var status_label: Label
var dodge_pending=false
var viewport_size=Vector2.ZERO

func setup(t) -> void:
	town=t
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	enabled=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		var mobile=JavaScriptBridge.eval("navigator.maxTouchPoints > 0 && (matchMedia('(pointer: coarse)').matches || /iPhone|iPad|Android/i.test(navigator.userAgent))")
		enabled=enabled or mobile==true
	visible=enabled
	for item in [["attack","Attack",KEY_SPACE],["interact","Use",KEY_E],["parry","Parry",KEY_F],["ability","Skill",KEY_G],["dodge","Dodge",0],["sprint","Run",0],["climb","Climb",KEY_C],["pick","Pick",KEY_P],["rotate","Rotate",KEY_Q],["map","Map",KEY_M],["menu","Menu",KEY_ESCAPE]]:
		buttons[item[0]]={"label":item[1],"key":item[2],"rect":Rect2()}
	for i in range(5):
		menu_buttons[str(i)]={"label":str(i+1),"key":KEY_1+i,"rect":Rect2()}
	menu_buttons["next"]={"label":"Next","key":KEY_N,"rect":Rect2()}
	menu_buttons["tunnel"]={"label":"Tunnel","key":KEY_T,"rect":Rect2()}
	menu_buttons["close"]={"label":"Close","key":KEY_ESCAPE,"rect":Rect2()}
	status_label=Label.new()
	add_child(status_label)
	status_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status_label.add_theme_font_size_override("font_size",17)
	status_label.add_theme_color_override("font_color",Color("#e7d4a9"))
	status_label.text="Rotate phone for a wider view"
	status_label.hide()
	layout()

func layout() -> void:
	viewport_size=get_viewport_rect().size
	var w=viewport_size.x
	var h=viewport_size.y
	var portrait=w<h
	var b=clampf(minf(w,h)*0.115,58,86)
	var gap=b+10
	radius=clampf(minf(w,h)*0.14,70,100)
	joystick_center=Vector2(radius+30,h-radius-34)
	var right=w-24-b/2
	var base=h-30-b/2
	for data in [["attack",0,0],["dodge",1,0],["parry",0,1],["interact",1,1],["ability",0,2],["climb",1,2],["pick",2,1],["sprint",2,0]]:
		buttons[data[0]].rect=Rect2(Vector2(right-gap*data[1]-b/2,base-gap*data[2]-b/2),Vector2(b,b))
	for data in [["menu",0],["map",1],["rotate",2]]:
		buttons[data[0]].rect=Rect2(Vector2(w-20-(data[1]+1)*66,14),Vector2(58,46))
	var menu_w=minf(w-32,560)
	var step=menu_w/5
	for i in range(5):
		menu_buttons[str(i)].rect=Rect2(Vector2((w-menu_w)/2+i*step+3,h-128),Vector2(step-6,58))
	for i in range(3):
		var id=["next","tunnel","close"][i]
		menu_buttons[id].rect=Rect2(Vector2((w-menu_w)/2+i*menu_w/3+3,h-62),Vector2(menu_w/3-6,48))
	if is_instance_valid(status_label):
		status_label.visible=enabled and portrait and not town.paused_menu
		status_label.position=Vector2(18,h-20)
	queue_redraw()

func toggle() -> void:
	enabled=not enabled
	visible=enabled
	reset()
	layout()

func reset() -> void:
	movement=Vector2.ZERO
	sprint=false
	dodge=false
	dodge_pending=false
	joystick_id=-1
	touches.clear()

func _process(_dt: float) -> void:
	if not is_instance_valid(town): return
	if viewport_size!=get_viewport_rect().size: layout()
	if town.paused_menu!=last_menu:
		last_menu=town.paused_menu
		reset()
	if enabled: queue_redraw()

func update_stick(p: Vector2) -> void:
	var v=(p-joystick_center)/radius
	movement=v.limit_length(1)
	if movement.length()<0.12: movement=Vector2.ZERO

func _input(event: InputEvent) -> void:
	if not is_instance_valid(town): return
	if not enabled and event is InputEventScreenTouch and event.pressed:
		enabled=true
		visible=true
		layout()
	if not enabled: return
	if event is InputEventScreenTouch:
		var id=event.index
		if event.pressed:
			press(id,event.position)
		else:
			release(id)
	elif event is InputEventScreenDrag:
		if event.index==joystick_id:
			update_stick(event.position)
			get_viewport().set_input_as_handled()

func press(id: int,p: Vector2) -> void:
	var pool=menu_buttons if town.paused_menu else buttons
	for key in pool:
		if pool[key].rect.has_point(p):
			if town.paused_menu and key.is_valid_int() and town.menu_mode=="pause": return
			if town.paused_menu and key=="next" and town.menu_mode!="board": return
			if town.paused_menu and key=="tunnel" and town.menu_mode!="hq": return
			touches[id]=key
			if key=="sprint": sprint=true
			elif key=="dodge":
				dodge=true
				dodge_pending=true
			else: town.handle_control_key(pool[key].key)
			get_viewport().set_input_as_handled()
			return
	if not town.paused_menu and joystick_id==-1 and p.distance_to(joystick_center)<radius+32:
		joystick_id=id
		update_stick(p)
		get_viewport().set_input_as_handled()

func release(id: int) -> void:
	if id==joystick_id:
		joystick_id=-1
		movement=Vector2.ZERO
	if touches.has(id):
		var key=touches[id]
		touches.erase(id)
		if key=="sprint": sprint=touches.values().has("sprint")
		if key=="dodge": dodge=touches.values().has("dodge")

func _draw() -> void:
	if not enabled or not is_instance_valid(town): return
	if town.paused_menu:
		for key in menu_buttons:
			if key=="next" and town.menu_mode!="board": continue
			if key=="tunnel" and town.menu_mode!="hq": continue
			if key.is_valid_int() and town.menu_mode=="pause": continue
			draw_button(menu_buttons[key],touches.values().has(key))
		return
	draw_circle(joystick_center,radius,Color(0.10,0.10,0.09,0.50))
	draw_arc(joystick_center,radius,0,TAU,48,Color("#a68d60b0"),2.0,true)
	draw_circle(joystick_center+movement*radius*0.68,radius*0.40,Color("#bba67b92"))
	for key in buttons:
		draw_button(buttons[key],touches.values().has(key))

func draw_button(b: Dictionary,pressed: bool) -> void:
	var r: Rect2=b.rect
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#b0955dbd") if pressed else Color("#211e19b8")
	style.border_color=Color("#b49b6bd9")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	draw_style_box(style,r)
	var font=ThemeDB.fallback_font
	var fs=20 if r.size.x>=70 else 16
	var label=str(b.label)
	var text_size=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	draw_string(font,r.get_center()-Vector2(text_size.x/2,-fs*0.33),label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("#f1e2c5"))
