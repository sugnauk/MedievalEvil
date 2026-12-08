extends Node3D

var player: Node3D
var camera: Camera3D
var hud: Label
var guards: Array = []
var walls: Array[Rect2] = []
var civilians: Array = []
var target: Node3D
var disguise: Node3D
var hideout: Node3D
var loot: Node3D
var heat := 0.0
var gold := 0
var health := 100.0
var dressed := false
var contract_done := false
var finished := false
var notice := "Find the merchant's outfit or explore the town."
var cooldown := 0.0
var angle := 0.0

func mesh_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m

func actor(pos: Vector3, color: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	mesh_box(n, Vector3(0,0.55,0),Vector3(0.65,0.9,0.45),color)
	mesh_box(n,Vector3(0,1.15,0),Vector3(0.44,0.44,0.44),Color("#d4ad88"))
	mesh_box(n,Vector3(0,1.43,0),Vector3(0.55,0.15,0.55),color.darkened(0.3))
	return n

func house(x: float,z: float,w: float,d: float) -> void:
	var h := 2.8
	mesh_box(self,Vector3(x,h/2,z),Vector3(w,h,d),Color("#b1a084"))
	var roof := mesh_box(self,Vector3(x,h+0.35,z),Vector3(w+0.5,0.75,d+0.5),Color("#674338"))
	mesh_box(self,Vector3(x,0.9,z+d/2+0.02),Vector3(0.75,1.8,0.07),Color("#47372b"))
	for xx in [-1,1]:
		mesh_box(self,Vector3(x+xx*w*0.30,1.9,z+d/2+0.03),Vector3(0.55,0.65,0.08),Color("#403d36"))
	walls.append(Rect2(x-w/2,z-d/2,w,d))

func _ready() -> void:
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#26322f")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d3d8c4")
	e.ambient_light_energy = 0.65
	env.environment = e
	add_child(env)
	mesh_box(self,Vector3(0,-0.15,0),Vector3(48,0.3,48),Color("#77776b"))
	for x in range(-22,23,2):
		for z in range(-22,23,2):
			mesh_box(self,Vector3(x,0.01,z),Vector3(1.92,0.035,1.92),Color("#858377").darkened(float(abs(x*13+z*7)%5)*0.018))
	for p in [Vector2(-15,-13),Vector2(-6,-13),Vector2(5,-13),Vector2(15,-13),Vector2(-15,0),Vector2(15,0),Vector2(-15,13),Vector2(-6,13),Vector2(6,13),Vector2(15,13)]:
		house(p.x,p.y,6,7)
	for x in [-9,0,9]:
		mesh_box(self,Vector3(x,0.5,-3),Vector3(2,1,1.3),Color("#795d3c"))
		mesh_box(self,Vector3(x,2.0,-3),Vector3(2.5,0.2,1.8),Color("#8e5144"))
		walls.append(Rect2(x-1,-3.65,2,1.3))
	player = actor(Vector3(0,0,19),Color("#314c68"))
	target = actor(Vector3(1,0,-19),Color("#b58c38"))
	disguise = mesh_box(self,Vector3(-9,0.35,6),Vector3(0.8,0.7,0.8),Color("#50958a"))
	loot = mesh_box(self,Vector3(9,0.35,6),Vector3(0.8,0.7,0.8),Color("#d8a846"))
	hideout = mesh_box(self,Vector3(0,0.06,21),Vector3(3,0.12,2),Color("#4e916a"))
	for i in range(6):
		var x := float(-10+i*4)
		var n := actor(Vector3(x,0,-7),Color("#9b4440"))
		guards.append({"node":n,"a":Vector3(x,0,-7),"b":Vector3(x,0,8),"goal":Vector3(x,0,8),"face":Vector3.FORWARD})
	for i in range(12):
		var x := float(-10+(i%6)*4)
		var z := float(3+(i/6)*4)
		var n := actor(Vector3(x,0,z),Color("#a19a79"))
		civilians.append({"node":n,"a":Vector3(x,0,z),"b":Vector3(x+1.5,0,z+2),"goal":Vector3(x+1.5,0,z+2)})
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 23
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.035,0.045,0.05,0.85)
	panel.size = Vector2(850,112)
	layer.add_child(panel)
	hud = Label.new()
	hud.position = Vector2(14,10)
	hud.add_theme_font_size_override("font_size",18)
	layer.add_child(hud)
	update_camera()

func clear_at(p: Vector3) -> bool:
	if abs(p.x)>23 or abs(p.z)>23:
		return false
	for r in walls:
		if r.grow(0.42).has_point(Vector2(p.x,p.z)):
			return false
	return true

func move_actor(n: Node3D, delta_pos: Vector3) -> void:
	var p := n.position
	var q := p+Vector3(delta_pos.x,0,0)
	if clear_at(q): p=q
	q=p+Vector3(0,0,delta_pos.z)
	if clear_at(q): p=q
	n.position=p

func near(n: Node3D, radius: float=2.0) -> bool:
	return is_instance_valid(n) and player.position.distance_to(n.position)<radius

func visible_between(a: Vector3,b: Vector3) -> bool:
	for i in range(1,12):
		if not clear_at(a.lerp(b,float(i)/12.0)):
			return false
	return true

func update_camera() -> void:
	var offset := Vector3(14,22,14).rotated(Vector3.UP,angle)
	camera.position=player.position+offset
	camera.look_at(player.position)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_R:
		get_tree().reload_current_scene()
	if event.keycode==KEY_Q: angle-=PI/2
	if event.keycode==KEY_TAB: angle+=PI/2
	if event.keycode==KEY_E and not finished:
		if near(disguise):
			dressed=true
			disguise.queue_free()
			notice="Merchant disguise equipped. Restricted courtyard is safer."
			var body := player.get_child(0) as MeshInstance3D
			body.material_override.albedo_color=Color("#50958a")
		elif near(loot):
			gold+=30
			heat=minf(100,heat+35)
			loot.queue_free()
			notice="Stolen goods! Escape the patrols."
		elif near(hideout) and heat<15:
			if contract_done:
				gold+=150
				finished=true
				notice="Contract completed. R to replay."
			else:
				notice="Safehouse: return after defeating the Baron."
		elif near(hideout):
			notice="Lose the guards before returning."
	if event.keycode==KEY_SPACE and not finished and cooldown<=0:
		cooldown=0.55
		if near(target,2.1):
			target.queue_free()
			contract_done=true
			heat=100
			notice="Baron defeated. Lose pursuit and return to the green safehouse."
		else:
			for g in guards:
				if near(g.node,2.0):
					var away: Vector3 = (g.node.position-player.position).normalized()
					move_actor(g.node,away*2.5)
					heat=minf(100,heat+25)
					notice="Guard staggered."
					break

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player): return
	cooldown=maxf(0,cooldown-dt)
	if not finished:
		var dir := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		var forward := -camera.global_transform.basis.z
		forward.y=0
		forward=forward.normalized()
		var right := camera.global_transform.basis.x
		right.y=0
		right=right.normalized()
		var motion := (right*dir.x-forward*dir.z).normalized()
		var sprint := Input.is_physical_key_pressed(KEY_SHIFT)
		move_actor(player,motion*(7.0 if sprint else 4.2)*dt)
		if player.position.z < -16 and not dressed and not contract_done:
			heat=minf(100,heat+dt*12)
		var seen := false
		for g in guards:
			var n: Node3D=g.node
			var diff := player.position-n.position
			var range_limit := 8.0 if heat>15 else (3.0 if dressed else 5.0)
			var detects := diff.length()<range_limit and visible_between(n.position,player.position) and (heat>15 or diff.normalized().dot(g.face)>0.35)
			if detects and (heat>0 or not dressed or sprint or player.position.z < -16):
				seen=true
				heat=minf(100,heat+dt*18)
			var goal: Vector3=g.goal
			if detects and heat>15: goal=player.position
			elif n.position.distance_to(goal)<0.6:
				g.goal=g.b if g.goal==g.a else g.a
				goal=g.goal
			var v := (goal-n.position).normalized()
			if v.length()>0.01: g.face=v
			move_actor(n,v*(5.1 if detects and heat>15 else 1.7)*dt)
			if heat>15 and diff.length()<1.15:
				health=maxf(0,health-dt*22)
		for c in civilians:
			var n: Node3D=c.node
			if n.position.distance_to(c.goal)<0.4: c.goal=c.b if c.goal==c.a else c.a
			var v: Vector3=(c.goal-n.position).normalized()
			move_actor(n,v*1.0*dt)
		if not seen: heat=maxf(0,heat-dt*9)
		if health<=0:
			finished=true
			notice="Captured. Press R to restart."
	update_camera()
	var objective := "Defeat the Baron (gold clothing, north courtyard)" if not contract_done else "Lose heat and return to green safehouse (south)"
	hud.text="MEDIEVAL EVIL   |   Health %d   Heat %d   Gold %d   Disguise: %s\n%s\n%s\nWASD move | Shift sprint | E interact | Space attack | Q / Tab rotate | R restart" % [health,heat,gold,"Merchant" if dressed else "None",objective,notice]
