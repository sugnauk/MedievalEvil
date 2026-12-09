extends Node3D
# Medieval Evil: original, self-contained isometric crime sandbox.
var art = preload("res://art/medieval_art.gd").new()
var mobile_controls
var desktop_help: Label
var life = preload("res://world_life.gd").new()
var evade_time=0.0
var strike_visual=0.0
var guard_hit_flash=0.0
var weather_overlay
var pixel_rect: ColorRect
var clean_job=false
var torch_lights: Array = []
const SAVE = "user://medieval_evil.cfg"
const LIMIT = 39
const INK = Color("#202c35")
const CLOTHES = [Color("#46678c"),Color("#4c9d88"),Color("#a34b43"),Color("#766398"),Color("#bd9b58")]
const ROLES = ["Outlaw","Merchant","Guard","Monk","Noble"]
const CONTRACTS = [
	["The Tax Collector", "Market", Vector2(-18,-14), 120, 0],
	["The Harbour Master", "Docks", Vector2(23,19), 180, 1],
	["The Abbot", "Abbey", Vector2(-25,23), 240, 3],
	["The Captain", "Barracks", Vector2(24,-17), 320, 2],
	["The Treasurer", "Palace", Vector2(-10,-32), 420, 4],
	["The Spymaster", "Palace", Vector2(10,-32), 520, 4],
	["The Lord Regent", "Palace", Vector2(0,-33), 700, 4],
	["The King", "Palace", Vector2(0,-33), 1000, 4]
]
const JOBS = [
	["Tax Collector","Market",Vector2(-18,-14),120,"blade",[]],
	["Silk Ledger","Market",Vector2(-20,-19),110,"theft",[]],
	["Dockside Delivery","Docks",Vector2(23,19),100,"cargo",[]],
	["The Captain","Barracks",Vector2(24,-17),260,"blade",[0]],
	["Abbey Relic","Abbey",Vector2(-25,23),230,"theft",[1]],
	["Smugglers' Route","Barracks",Vector2(26,-20),220,"cargo",[2]],
	["Lord Regent","Palace",Vector2(0,-33),500,"blade",[3]],
	["Royal Treasury","Palace",Vector2(-10,-32),460,"theft",[4]],
	["Crown's Seal","Palace",Vector2(10,-32),440,"cargo",[5]],
	["The King","Palace",Vector2(0,-33),1000,"blade",[]]
]
const WEAPONS = [["Sword",0,35,2.25,0.52,12],["Dagger",140,22,1.65,0.28,7],["War axe",240,64,2.45,0.94,25],["Spear",210,40,3.5,0.68,16]]
const HQ_ITEMS = [["Infirmary",120],["Training yard",180],["Fence network",220],["Escape tunnel",300]]
var jobs_done: Array = []
var active_job = -1
var job_kind = ""
var cargo_picked = false
var job_options: Array = []
var job_page = 0
var menu_mode = ""
var weapons_owned: Array = [0]
var weapon = 0
var hq_owned: Array = []
var hq_props: Node3D
var jailed = false
var jail_stage = 0
var jail_root: Node3D
var jail_guard: Node3D
var jail_gate: Node3D
var jail_key: Node3D
var jail_alert = 0.0
var jail_clock = 0.0
var ability_cd = 0.0
var smoke_time = 0.0
var player: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var ambient: Environment
var hud: Label
var objective_label: Label
var toast: Label
var action_label: Label
var map_label: Label
var menu: PanelContainer
var menu_text: Label
var health_bar: ProgressBar
var heat_bar: ProgressBar
var guards: Array = []
var citizens: Array = []
var walls: Array[Rect2] = []
var houses: Array = []
var objects: Array = []
var target: Node3D
var target_marker: Label3D
var nav = AStarGrid2D.new()
var gold = 0
var infamy = 0
var completed = 0
var upgrades = [0,0,0]
var unlocked = [true,false,false,false,false]
var outfit = 0
var health = 100.0
var heat = 0.0
var stamina = 100.0
var clock_time = 8.0
var contract_active = false
var target_down = false
var free_job = false
var reward = 0
var angle = 0.0
var attack_cd = 0.0
var dodge_cd = 0.0
var block_time = 0.0
var incident_time = 0.0
var message_timer = 0.0
var notice = ""
var paused_menu = false
var caught = false
var active_zone = ""
var rng = RandomNumberGenerator.new()
var event_name = "Market day"
var event_hour = 10.0
var event_timer = 25.0
var target_hp = 100.0
var target_name = ""
var target_ai: Dictionary = {}
var target_home = Vector3.ZERO
var attack_flash = 0.0
var attack_ring: MeshInstance3D
var stamina_bar: ProgressBar
var compass: Label
var guard_alerts: Array = []
var backup_timer = 0.0
var last_seen = Vector3.ZERO
var search_time = 0.0
var run_loot = 0
var map_open = false
var minimap: Control
var minimap_draw: Node2D

func box(p: Node3D, pos: Vector3, size: Vector3, color: Color, texture_kind: String = "") -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	if texture_kind!="":
		mat=art.material(texture_kind,color,Vector3(0.7,0.7,0.7))
	m.material_override = mat
	p.add_child(m)
	m.position = pos
	return m

func sign3(p: Node3D, txt: String, pos: Vector3, col: Color = Color.WHITE) -> Label3D:
	var l = Label3D.new()
	l.text = txt
	l.font_size = 26
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col
	l.outline_size = 5
	p.add_child(l)
	l.position = pos
	return l

func actor(pos: Vector3, col: Color, kind: String = "civilian") -> Node3D:
	var n = Node3D.new()
	add_child(n)
	n.position = pos
	n.set_meta("person",true)
	box(n,Vector3(0,0.76,0),Vector3(0.62,0.72,0.43),col,"cloth").material_override=art.material("cloth",col).duplicate()
	box(n,Vector3(0,1.31,0),Vector3(0.43,0.43,0.42),Color("#d4ad88"))
	box(n,Vector3(0,1.55,0),Vector3(0.53,0.15,0.54),Color("#55463a") if kind!="guard" else Color("#88939a"),"cloth")
	for s in [-1,1]:
		box(n,Vector3(s*0.2,0.25,0),Vector3(0.24,0.48,0.27),Color("#36343a"),"cloth")
		box(n,Vector3(s*0.4,0.78,0),Vector3(0.17,0.59,0.21),col.darkened(0.12),"cloth")
	box(n,Vector3(0,0.48,0),Vector3(0.65,0.10,0.46),Color("#513d2a"))
	if kind=="player" or kind=="target":
		var cape=box(n,Vector3(0,0.72,-0.29),Vector3(0.62,0.92,0.1),col.darkened(0.27),"cloth")
		cape.rotation.x=-0.18
		n.set_meta("cape",cape)
		box(n,Vector3(0,1.44,-0.11),Vector3(0.55,0.36,0.30),col.darkened(0.25),"cloth")
	if kind=="guard":
		var blade=box(n,Vector3(0.52,0.8,0),Vector3(0.08,1.1,0.12),Color("#bbc1c2"))
		n.set_meta("guard_weapon",blade)
		box(n,Vector3(-0.44,0.72,0.14),Vector3(0.12,0.64,0.54),Color("#854039"))
	var animator=preload("res://art/character_motion.gd").new()
	animator.name="Motion"
	n.add_child(animator)
	animator.setup(n)
	return n

func house(x: float,z: float,w: float,d: float,style: int) -> void:
	var n = Node3D.new()
	add_child(n)
	n.position = Vector3(x,0,z)
	var district=zone(Vector3(x,0,z))
	var h = 2.6+float(style%3)*0.6
	if district=="Palace": h+=1.8
	if district=="Docks": h-=0.45
	if district=="Abbey": h+=0.7
	var wall_col = [Color("#bda985"),Color("#a4a09a"),Color("#b59875"),Color("#9a9890")][style%4]
	if district=="Palace" or district=="Abbey": wall_col=Color("#a9a79a")
	if district=="Docks": wall_col=Color("#887353")
	box(n,Vector3(0,h/2,0),Vector3(w,h,d),wall_col,"stone" if district=="Palace" or district=="Abbey" else "plaster")
	var roof = box(n,Vector3(0,h+0.58,0),Vector3(w+0.5,1.2,d+0.5),Color("#8b5144") if style%2==0 else Color("#526775"),"roof")
	var pitched=PrismMesh.new()
	pitched.size=Vector3(w+0.5,1.2,d+0.5)
	roof.mesh=pitched
	for side in [-1,1]:
		for xx in [-1,0,1]:
			box(n,Vector3(xx*w*0.42,h/2,side*(d/2+0.025)),Vector3(0.13,h,0.07),Color("#584637"),"wood")
		box(n,Vector3(0,h*0.66,side*(d/2+0.04)),Vector3(w,0.14,0.1),Color("#584637"),"wood")
		for xx in [-1,1]:
			box(n,Vector3(xx*w*0.27,h*0.79,side*(d/2+0.07)),Vector3(0.60,0.52,0.08),Color("#464c4d"))
	box(n,Vector3(0,0.85,d/2+0.07),Vector3(0.85,1.7,0.12),Color("#4b372c"),"wood")
	box(n,Vector3(w*0.3,h+0.85,d*0.2),Vector3(0.6,1.2,0.6),Color("#77766b"),"stone")
	box(n,Vector3(0,0.20,0),Vector3(w+0.09,0.40,d+0.09),Color("#8b897c"),"stone")
	for side in [-1,1]:
		for xx in [-1,1]:
			box(n,Vector3(xx*w*0.27,h*0.79,side*(d/2+0.12)),Vector3(0.08,0.52,0.08),Color("#9a8058"),"wood")
			box(n,Vector3(xx*w*0.27,h*0.79,side*(d/2+0.12)),Vector3(0.60,0.08,0.08),Color("#9a8058"),"wood")
	if district=="Palace" or district=="Barracks":
		for xx in [-1,0,1]:
			box(n,Vector3(xx*w*0.31,h+0.9,d/2),Vector3(0.55,0.7,0.55),Color("#a7a292"),"stone")
	elif district=="Docks":
		box(n,Vector3(0,1.7,d/2+0.18),Vector3(w*0.76,0.3,0.35),Color("#62472f"),"wood")
	elif district=="Market":
		for i in range(6):
			box(n,Vector3(-w*0.42+i*w*0.168,1.9,d/2+0.48),Vector3(w*0.168,0.12,0.9),Color("#a75b45") if i%2==0 else Color("#dbca9e"),"cloth")
	# Distinct facade silhouettes, all with the same collision footprint.
	if district=="Old Town":
		box(n,Vector3(0,h*0.72,0),Vector3(w+0.28,h*0.44,d+0.24),wall_col,"plaster")
		for side in [-1,1]:
			for xx in [-1,1]:
				var brace=box(n,Vector3(xx*w*0.23,h*0.73,side*(d/2+0.17)),Vector3(0.11,h*0.53,0.11),Color("#554337"),"wood")
				brace.rotation.z=xx*0.55
	elif district=="Abbey":
		for xx in [-1,0,1]:
			box(n,Vector3(xx*w*0.26,h*0.67,d/2+0.09),Vector3(0.40,1.55,0.13),Color("#474d5b"))
			box(n,Vector3(xx*w*0.26,h*0.67,d/2+0.16),Vector3(0.08,1.55,0.08),Color("#ba9c64"))
	elif district=="Docks":
		for xx in [-1,1]:
			box(n,Vector3(xx*w*0.32,0.85,d/2+0.12),Vector3(1.15,1.65,0.16),Color("#58452f"),"wood")
	elif district=="Palace":
		for xx in [-1,1]:
			box(n,Vector3(xx*w*0.38,h*0.5,d/2+0.16),Vector3(0.42,h,0.44),Color("#c2b9a3"),"stone")
		box(n,Vector3(0,h*0.82,d/2+0.19),Vector3(1.35,0.8,0.12),Color("#81453d"),"cloth")
	walls.append(Rect2(x-w/2,z-d/2,w,d))
	houses.append({"node":n,"roof":roof,"bounds":Rect2(x-w/2,z-d/2,w,d),"roof_y":h+1.25})

func point_of_interest(pos: Vector3, title: String, color: Color, kind: String, val: int=0) -> void:
	var n = Node3D.new()
	add_child(n)
	n.position = pos
	box(n,Vector3(0,0.15,0),Vector3(1.65,0.30,1.65),color.darkened(0.35))
	if kind=="loot":
		art.chest(n,Vector3.ZERO)
	elif kind=="board":
		box(n,Vector3(0,1.0,0),Vector3(0.18,2,0.18),Color("#655039"),"wood")
		box(n,Vector3(0,1.45,0),Vector3(1.5,0.9,0.15),Color("#c5ad7b"),"wood")
	else:
		box(n,Vector3(0,0.48,0),Vector3(0.75,0.65,0.75),color,"cloth")
	var marker=sign3(n,"+",Vector3(0,1.8,0),color.lightened(0.35))
	marker.hide()
	objects.append({"node":n,"type":kind,"val":val,"name":title,"used":false,"marker":marker})

func plaza(x: float,z: float,title: String,col: Color) -> void:
	box(self,Vector3(x,0.025,z),Vector3(13,0.04,13),col,"cobble")
	var n = Node3D.new()
	add_child(n)
	n.position=Vector3(x,0,z)
	n.name=title.capitalize()

func build_city() -> void:
	box(self,Vector3(0,-0.22,0),Vector3(80,0.4,80),Color("#777a70"),"cobble")
	for x in range(-36,37,4):
		for z in range(-36,37,4):
			box(self,Vector3(x,-0.005,z),Vector3(3.94,0.04,3.94),Color("#a09c8a").darkened(float(abs(x*19+z*13)%7)*0.018),"cobble")
	plaza(-18,-14,"MARKET",Color("#91836a"))
	plaza(23,19,"DOCKS",Color("#777d70"))
	plaza(-25,23,"ABBEY",Color("#8e8a7b"))
	plaza(24,-17,"BARRACKS",Color("#777b80"))
	plaza(0,-32,"PALACE",Color("#a29b87"))
	plaza(0,30,"OLD TOWN",Color("#8a806d"))
	var layout = [
		[-31,-29,8,7],[-19,-29,7,7],[19,-29,7,7],[31,-29,8,7],
		[-33,-13,6,10],[-6,-18,6,8],[7,-18,6,8],[34,-15,6,8],
		[-32,1,7,8],[-18,1,8,6],[-5,-3,7,6],[8,-3,7,6],[21,1,7,8],[34,1,6,8],
		[-33,13,6,7],[-11,15,7,8],[4,13,7,8],[15,11,5,6],[34,13,6,8],
		[-33,34,6,6],[-17,34,7,6],[-7,21,5,5],[9,25,6,7],[24,34,7,6],[34,33,6,6]
	]
	for i in range(layout.size()):
		var a = layout[i]
		house(a[0],a[1],a[2],a[3],i)
	for x in [-36,-28,-20,-12,-4,4,12,20,28,36]:
		box(self,Vector3(x,0.75,-38.7),Vector3(7.8,1.5,0.5),Color("#858378"),"stone")
	for x in [18,23,28]:
		box(self,Vector3(x,0.12,38),Vector3(3,0.3,3.3),Color("#6f543b"),"wood")
	box(self,Vector3(26,-0.12,39.1),Vector3(26,0.12,1.5),Color("#446c75"),"water")
	art.decorate(self)
	build_landmarks()
	point_of_interest(Vector3(0,0,31),"SAFEHOUSE",Color("#59a978"),"home")
	point_of_interest(Vector3(-18,0,-8),"CONTRACT BOARD",Color("#d2a65e"),"board")
	point_of_interest(Vector3(-24,0,-9),"MERCHANT",CLOTHES[1],"outfit",1)
	point_of_interest(Vector3(24,0,-10),"GUARD OUTFIT",CLOTHES[2],"outfit",2)
	point_of_interest(Vector3(-23,0,17),"MONK ROBE",CLOTHES[3],"outfit",3)
	point_of_interest(Vector3(0,0,-26),"NOBLE COAT",CLOTHES[4],"outfit",4)
	point_of_interest(Vector3(3,0,31),"FENCE / SHOP",Color("#c89a52"),"shop")
	point_of_interest(Vector3(-3,0,31),"HEALER",Color("#a9cd9a"),"heal")
	point_of_interest(Vector3(0,0,35),"HEADQUARTERS",Color("#b9955c"),"hq")
	for p in [Vector2(-19,-18),Vector2(27,20),Vector2(-27,27),Vector2(27,-20),Vector2(14,32),Vector2(-27,6),Vector2(13,3),Vector2(-12,25)]:
		point_of_interest(Vector3(p.x,0,p.y),"Stash",Color("#cba34e"),"loot",rng.randi_range(20,55))

func clear_at(p: Vector3) -> bool:
	if abs(p.x)>LIMIT or abs(p.z)>LIMIT: return false
	for r in walls:
		if r.grow(0.43).has_point(Vector2(p.x,p.z)): return false
	return true

func build_nav() -> void:
	nav.region = Rect2i(-LIMIT,-LIMIT,LIMIT*2+1,LIMIT*2+1)
	nav.cell_size = Vector2.ONE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in range(-LIMIT,LIMIT+1):
		for z in range(-LIMIT,LIMIT+1):
			if not clear_at(Vector3(x,0,z)): nav.set_point_solid(Vector2i(x,z))

func cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(p.x),-LIMIT,LIMIT),clampi(roundi(p.z),-LIMIT,LIMIT))

func closest_cell(p: Vector3) -> Vector2i:
	var c = cell(p)
	if not nav.is_point_solid(c): return c
	for radius in range(1,5):
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var q = c+Vector2i(x,z)
				if nav.region.has_point(q) and not nav.is_point_solid(q): return q
	return c

func move_actor(n: Node3D, v: Vector3) -> void:
	var p = n.position
	var q = p+Vector3(v.x,0,0)
	if clear_at(q): p=q
	q=p+Vector3(0,0,v.z)
	if clear_at(q): p=q
	n.position=p
	if v.length_squared()>0.0001:
		n.rotation.y=atan2(v.x,v.z)

func line_clear(a: Vector3,b: Vector3) -> bool:
	var steps = maxi(2,ceili(a.distance_to(b)*2))
	for i in range(1,steps):
		if not clear_at(a.lerp(b,float(i)/steps)): return false
	return true

func random_clear(center: Vector3, radius: float) -> Vector3:
	for i in range(45):
		var p = center+Vector3(rng.randf_range(-radius,radius),0,rng.randf_range(-radius,radius))
		if clear_at(p): return p
	return center

func make_guard(p: Vector3, elite: bool=false) -> void:
	var n = actor(p,Color("#943e37") if not elite else Color("#c2a458"),"guard")
	var alert = sign3(n,"",Vector3(0,2.1,0),Color("#f6c66a"))
	guards.append({"node":n,"home":p,"goal":random_clear(p,7),"path":[],"replan":0.0,"face":Vector3.FORWARD,"hp":80 if elite else 55,"elite":elite,"stun":0.0,"state":"patrol","suspicion":0.0,"alert":alert})

func spawn_npcs() -> void:
	for p in [Vector2(-18,-14),Vector2(24,-17),Vector2(-25,23),Vector2(23,19),Vector2(0,-29),Vector2(0,8),Vector2(-27,-6),Vector2(27,7)]:
		for i in range(2):
			var pos = random_clear(Vector3(p.x,0,p.y),5)
			make_guard(pos,p.y < -25)
		for i in range(4):
			var pos = random_clear(Vector3(p.x,0,p.y),6)
			var n = actor(pos,[Color("#b4a17b"),Color("#81927d"),Color("#82728d"),Color("#a07860")][i])
			citizens.append({"node":n,"home":pos,"goal":random_clear(pos,6),"path":[],"replan":0.0,"panic":0.0})

func navigate(a: Dictionary, destination: Vector3, speed: float, dt: float) -> void:
	var n: Node3D = a.node
	a.replan -= dt
	if a.replan<=0:
		a.replan = rng.randf_range(0.45,0.85)
		if line_clear(n.position,destination):
			a.path=[]
		else:
			var route = nav.get_id_path(closest_cell(n.position),closest_cell(destination))
			a.path=[]
			for i in range(1,route.size()):
				a.path.append(Vector3(route[i].x,0,route[i].y))
	var next = destination
	if not a.path.is_empty():
		if n.position.distance_to(a.path[0])<0.65: a.path.pop_front()
		if not a.path.is_empty(): next=a.path[0]
	var v = next-n.position
	if v.length()>0.18:
		var d = v.normalized()
		a["face"]=d
		move_actor(n,d*minf(speed*dt,v.length()))

func load_progress() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(SAVE)!=OK: return
	gold = int(cfg.get_value("progress","gold",0))
	infamy = int(cfg.get_value("progress","infamy",0))
	completed = clampi(int(cfg.get_value("progress","completed",0)),0,CONTRACTS.size())
	upgrades = cfg.get_value("progress","upgrades",[0,0,0])
	unlocked = cfg.get_value("progress","unlocked",[true,false,false,false,false])
	jobs_done=cfg.get_value("career","jobs",[])
	if not cfg.has_section_key("career","jobs"):
		for i in range(mini(completed,8)): jobs_done.append([0,2,4,3,7,8,6,9][i])
	completed=jobs_done.size()
	weapons_owned=cfg.get_value("career","weapons",[0])
	weapon=clampi(int(cfg.get_value("career","weapon",0)),0,3)
	if not weapons_owned.has(weapon): weapon=0
	hq_owned=cfg.get_value("career","hq",[])
	jailed=bool(cfg.get_value("career","jailed",false))
	life.load_data(cfg)

func save_progress() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("progress","gold",gold)
	cfg.set_value("progress","infamy",infamy)
	cfg.set_value("progress","completed",completed)
	cfg.set_value("progress","upgrades",upgrades)
	cfg.set_value("progress","unlocked",unlocked)
	cfg.set_value("career","jobs",jobs_done)
	cfg.set_value("career","weapons",weapons_owned)
	cfg.set_value("career","weapon",weapon)
	cfg.set_value("career","hq",hq_owned)
	cfg.set_value("career","jailed",jailed)
	life.save(cfg)
	cfg.save(SAVE)

func _ready() -> void:
	rng.randomize()
	load_progress()
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-55,-35,0)
	sun.shadow_enabled=true
	sun.light_energy=1.28
	ambient=Environment.new()
	ambient.background_mode=Environment.BG_COLOR
	ambient.background_color=Color("#26322f")
	ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color=Color("#e0d7be")
	ambient.ambient_light_energy=0.82
	var world = WorldEnvironment.new()
	world.environment=ambient
	add_child(world)
	build_city()
	add_torch(Vector3(0,2.1,33))
	add_torch(Vector3(-18,2.1,-9))
	add_torch(Vector3(24,2.1,-11))
	add_torch(Vector3(-25,2.1,19))
	build_nav()
	player=actor(Vector3(0,0,28),CLOTHES[0],"player")
	attack_ring = MeshInstance3D.new()
	var ring = TorusMesh.new()
	ring.inner_radius=1.35
	ring.outer_radius=1.8
	attack_ring.mesh=ring
	var ring_mat=StandardMaterial3D.new()
	ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color=Color("#e6c16d")
	attack_ring.material_override=ring_mat
	add_child(attack_ring)
	attack_ring.hide()
	spawn_npcs()
	camera=Camera3D.new()
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=21
	camera.current=true
	camera.near=0.1
	camera.far=140.0
	camera.make_current()
	build_visual_layers()
	build_hud()
	life.setup(self)
	setup_mobile()
	refresh_hq()
	refresh_weapon()
	if jailed: enter_jail(false)
	update_camera()
	say("Welcome to Old Town. Visit the contract board in the Market, or explore freely.",12)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.medievalEvilReady = true;")

func make_label(parent: Control, size: int, color: Color=Color("#f0e5ce")) -> Label:
	var l=Label.new()
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func build_hud() -> void:
	var layer=CanvasLayer.new()
	layer.layer=3
	add_child(layer)
	var root=Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var panel=PanelContainer.new()
	root.add_child(panel)
	panel.position=Vector2(14,14)
	panel.custom_minimum_size=Vector2(345,0)
	panel.add_theme_stylebox_override("panel",parchment_style())
	var stack=VBoxContainer.new()
	panel.add_child(stack)
	hud=make_label(stack,16)
	health_bar=ProgressBar.new()
	health_bar.custom_minimum_size=Vector2(0,11)
	health_bar.show_percentage=false
	stack.add_child(health_bar)
	heat_bar=ProgressBar.new()
	heat_bar.custom_minimum_size=Vector2(0,10)
	heat_bar.show_percentage=false
	stack.add_child(heat_bar)
	stamina_bar=ProgressBar.new()
	stamina_bar.custom_minimum_size=Vector2(0,8)
	stamina_bar.show_percentage=false
	stack.add_child(stamina_bar)
	for pair in [[health_bar,Color("#9d514a")],[heat_bar,Color("#d6a451")],[stamina_bar,Color("#69a7ac")]]:
		var style=StyleBoxFlat.new()
		style.bg_color=pair[1]
		pair[0].add_theme_stylebox_override("fill",style)
	objective_label=make_label(stack,16,Color("#f1d291"))
	objective_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size=Vector2(330,0)
	toast=make_label(root,18)
	toast.position=Vector2(18,122)
	toast.add_theme_color_override("font_shadow_color",Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x",2)
	toast.add_theme_constant_override("shadow_offset_y",2)
	action_label=make_label(root,20,Color("#fff1b0"))
	action_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action_label.position=Vector2(15,570)
	var help=make_label(root,14)
	desktop_help=help
	help.text="WASD Move  •  Shift Sprint  •  E Interact  •  Space Attack  •  G Ability  •  F Parry  •  Ctrl Dodge  •  P Pickpocket  •  C Climb  •  M Map  •  V Pixels"
	help.position=Vector2(15,616)
	map_label=make_label(root,16)
	map_label.position=Vector2(850,15)
	compass=make_label(root,18,Color("#e9d5a1"))
	compass.position=Vector2(850,70)
	map_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	menu=PanelContainer.new()
	root.add_child(menu)
	menu.position=Vector2(285,130)
	menu.custom_minimum_size=Vector2(580,360)
	menu.add_theme_stylebox_override("panel",parchment_style())
	var v=VBoxContainer.new()
	menu.add_child(v)
	menu_text=make_label(v,20)
	menu_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	menu_text.custom_minimum_size=Vector2(550,320)
	menu.hide()
	var city_map=preload("res://city_map.gd").new()
	city_map.town=self
	city_map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(city_map)

func say(msg: String, seconds: float=5.0) -> void:
	notice=msg
	message_timer=seconds

func zone(p: Vector3) -> String:
	if p.z < -25: return "Palace"
	if p.x < -12 and p.z < -5: return "Market"
	if p.x > 12 and p.z < -5: return "Barracks"
	if p.x < -15 and p.z > 12: return "Abbey"
	if p.x > 12 and p.z > 10: return "Docks"
	return "Old Town"

func required_outfit(p: Vector3) -> int:
	if p.z < -28: return 4
	if p.x>18 and p.z < -14: return 2
	if p.x < -21 and p.z>20: return 3
	return 0

func permitted(p: Vector3) -> bool:
	var role=required_outfit(p)
	return role==0 or outfit==role or (outfit==2 and role!=4)

func near(n: Node3D, r: float=2.3) -> bool:
	return is_instance_valid(n) and not n.is_queued_for_deletion() and player.position.distance_to(n.position)<r

func nearest_object() -> Dictionary:
	var best={}
	var distance=2.5
	for o in objects:
		if o.used or not is_instance_valid(o.node): continue
		var d=player.position.distance_to(o.node.position)
		if d<distance:
			distance=d
			best=o
	return best

func equip(i: int) -> void:
	outfit=i
	unlocked[i]=true
	var body=player.get_child(0) as MeshInstance3D
	body.material_override.albedo_color=CLOTHES[i]
	save_progress()
	say("Disguise: "+ROLES[i])

func crime(amount: float, text: String) -> void:
	heat=minf(100,heat+amount)
	incident_time=2.0
	last_seen=player.position
	search_time=7.0
	say(text)

func available_jobs() -> Array:
	var out=[]
	var mastery=int(jobs_done.has(6))+int(jobs_done.has(7))+int(jobs_done.has(8))
	for i in range(JOBS.size()):
		if jobs_done.has(i): continue
		if i==9 and mastery<2: continue
		var ok=true
		for req in JOBS[i][5]:
			if not jobs_done.has(req): ok=false
		if ok: out.append(i)
	if out.is_empty(): out=[0,1,2]
	return out

func show_board() -> void:
	if contract_active:
		say("Finish your current job first.")
		return
	job_options=available_jobs()
	job_page=0
	menu_mode="board"
	paused_menu=true
	menu.show()
	render_board()

func render_board() -> void:
	var lines="THE UNDERWORLD / CONTRACTS\nChoose your path to the Crown.\n\n"
	for j in range(job_page*5,mini(job_page*5+5,job_options.size())):
		var data=JOBS[job_options[j]]
		lines+="%d  %s / %s / %dg\n" % [j%5+1,data[0],str(data[4]).capitalize(),data[3]]
	lines+="\n1–5 Choose  |  N Next page  |  Esc Close"
	menu_text.text=lines

func start_contract(id: int=-1) -> void:
	if contract_active or jailed: return
	var options=available_jobs()
	if id==-1: id=options[0]
	if not options.has(id): return
	active_job=id
	free_job=jobs_done.has(id)
	var data=JOBS[id]
	job_kind=data[4]
	clean_job=false
	cargo_picked=false
	var p: Vector2=Vector2(23,27) if job_kind=="cargo" else data[2]
	target_home=Vector3(p.x,0,p.y)
	if not clear_at(target_home): target_home=random_clear(target_home,3)
	target_name=str(data[0])
	target_hp=60.0+float(data[5].size())*40.0+(65 if id==9 else 0)
	if job_kind=="blade":
		target=actor(target_home,Color("#c5a14e"),"target")
	else:
		target=Node3D.new()
		add_child(target)
		target.position=target_home
		art.chest(target,Vector3.ZERO)
	target_marker=sign3(target,"!",Vector3(0,2,0),Color("#ffdc85"))
	target_ai={"node":target,"goal":random_clear(target_home,4),"path":[],"replan":0.0}
	reward=data[3]+(50 if free_job else 0)
	contract_active=true
	target_down=false
	paused_menu=false
	menu.hide()
	say("New job: "+target_name+" / "+str(data[1]),7)

func collect_job() -> bool:
	if not contract_active or target_down or job_kind=="blade" or not near(target,2.5): return false
	if job_kind=="cargo" and not cargo_picked:
		cargo_picked=true
		var p: Vector2=JOBS[active_job][2]
		target.position=Vector3(p.x,0,p.y)
		if not clear_at(target.position): target.position=random_clear(target.position,3)
		crime(12,"Cargo collected. Deliver it to the marked district.")
		return true
	target.queue_free()
	target_down=true
	crime(35 if job_kind=="theft" else 12,"Objective secured. Return to headquarters.")
	return true

func cash_out() -> void:
	if run_loot>0: life.bank()
	gold+=roundi(run_loot*(1.25 if hq_owned.has(2) else 1.0))
	run_loot=0
	if contract_active and target_down:
		gold+=reward+(60 if clean_job else 0)
		infamy+=2 if active_job==9 else 1
		if not jobs_done.has(active_job): jobs_done.append(active_job)
		completed=jobs_done.size()
		contract_active=false
		target_down=false
		say("Contract complete! +%d gold." % reward,7)
		if active_job==9: say("THE CROWN HAS FALLEN. Continue your career.",12)
	else:
		say("Headquarters: loot banked.")
	health=100 if hq_owned.has(0) else maxf(health,75)
	save_progress()
	for o in objects:
		if o.type=="loot" and o.used:
			o.used=false
			o.node.show()

func interact() -> void:
	if jailed:
		jail_interact()
		return
	if life.indoor:
		life.room_action()
		return
	if life.hiding:
		life.emerge()
		return
	if not life.roof.is_empty() or life.leap_time>0: return
	if try_quiet_job(): return
	if collect_job(): return
	if life.rob_caravan(): return
	var o=nearest_object()
	if o.is_empty():
		say("Nothing nearby to interact with.",2)
		return
	if life.handle_object(o): return
	match o.type:
		"home":
			if heat>12:
				say("Lose the pursuit before entering your safehouse.")
			else:
				cash_out()
		"board": show_board()
		"hq": show_hq()
		"outfit":
			if heat>30:
				say("Cannot change clothes during active pursuit.")
			else:
				equip(o.val)
		"loot":
			o.used=true
			o.node.hide()
			run_loot+=o.val
			crime(30,"Stole %d gold. Bank it at your safehouse." % o.val)
		"shop": show_shop()

		"heal":
			if gold>=20:
				gold-=20
				health=100
				save_progress()
				say("Healed for 20 gold.")
			else: say("Healing costs 20 gold.")

func show_shop() -> void:
	menu_mode="shop"
	paused_menu=true
	menu.show()
	menu_text.text="THE ARMOURY\n\n"
	for i in range(WEAPONS.size()):
		var item=WEAPONS[i]
		menu_text.text+="%d  %s  %s\n" % [i+1,item[0],"Equipped" if weapon==i else "Owned" if weapons_owned.has(i) else str(item[1])+"g" if life.influence+infamy*2>=[0,3,8,8][i] else "Rank locked"]
	menu_text.text+="\nSword: riposte | Dagger: vanish | Axe: sweep | Spear: lunge\n1–4 Equip / purchase  |  Esc Close"

func buy(i: int) -> void:
	if i<0 or i>=WEAPONS.size(): return
	if not weapons_owned.has(i):
		if life.influence+infamy*2<[0,3,8,8][i]:
			say("Build your criminal reputation to unlock this weapon.")
			return
		if gold<WEAPONS[i][1]:
			say("Not enough gold.")
			return
		gold-=WEAPONS[i][1]
		weapons_owned.append(i)
	weapon=i
	refresh_weapon()
	save_progress()
	paused_menu=false
	menu.hide()
	say("Equipped "+str(WEAPONS[i][0]))

func show_hq() -> void:
	if heat>12:
		say("Lose the guards first.")
		return
	menu_mode="hq"
	paused_menu=true
	menu.show()
	menu_text.text="YOUR HEADQUARTERS\n\n"
	for i in range(HQ_ITEMS.size()):
		menu_text.text+="%d  %s  %s\n" % [i+1,HQ_ITEMS[i][0],"Built" if hq_owned.has(i) else str(HQ_ITEMS[i][1])+"g"]
	menu_text.text+="\nHeal fully / Faster stamina / +25% loot / Tunnel travel\n1–4 Build  |  T Tunnel  |  Esc Close"

func buy_hq(i: int) -> void:
	if hq_owned.has(i) or gold<HQ_ITEMS[i][1]: return
	gold-=HQ_ITEMS[i][1]
	hq_owned.append(i)
	refresh_hq()
	save_progress()
	show_hq()

func refresh_weapon() -> void:
	if not is_instance_valid(player): return
	var old=player.get_node_or_null("Weapon")
	if old:
		player.remove_child(old)
		old.queue_free()
	var n=Node3D.new()
	n.name="Weapon"
	player.add_child(n)
	n.position=Vector3(0.46,0.68,0.12)
	var length=[0.85,0.42,0.65,1.55][weapon]
	box(n,Vector3(0,length*0.4,0),Vector3(0.09,length,0.10),Color("#74563b"),"wood")
	if weapon==2:
		box(n,Vector3(0.13,length*0.8,0),Vector3(0.38,0.31,0.12),Color("#aeb8bc"),"stone")
	else:
		box(n,Vector3(0,length*0.76,0),Vector3(0.11,length*0.58,0.10),Color("#bdc6c6"))

func special() -> void:
	if jailed or life.indoor or life.hiding or not life.roof.is_empty() or ability_cd>0 or stamina<20: return
	stamina-=20
	ability_cd=8.0
	match weapon:
		0:
			block_time=1.5
			animate_actor(player,"parry",0.55)
			say("Riposte: extended parry window.",2)
		1:
			smoke_time=4.0
			heat=maxf(0,heat-25)
			say("Vanish: briefly concealed.",2)
		2:
			attack_flash=0.28
			for g in guards.duplicate():
				if near(g.node,3.0):
					g.hp-=55
					g.stun=1.4
					if g.hp<=0:
						fall_actor(g.node)
						guards.erase(g)
			crime(25,"Sweeping strike.")
		3:
			for i in range(9): move_actor(player,player.transform.basis.z*0.28)
			attack_cd=0
			attack()
			say("Spear lunge.",2)

func in_attack_arc(n: Node3D,reach: float) -> bool:
	if not near(n,reach): return false
	var d=n.position-player.position
	if d.length()<1.2: return true
	return player.transform.basis.z.dot(d.normalized())>0.30

func animate_actor(n: Node3D,pose: String,duration: float,style: int=0) -> void:
	if not is_instance_valid(n): return
	var m=n.get_node_or_null("Motion")
	if m: m.play(pose,duration,style)

func fall_actor(n: Node3D) -> void:
	if not is_instance_valid(n): return
	var m=n.get_node_or_null("Motion")
	if m: m.play("fall",0.48)
	else: n.queue_free()

func attack() -> void:
	if jailed or life.indoor or life.hiding or not life.roof.is_empty() or life.leap_time>0: return
	var w=WEAPONS[weapon]
	if attack_cd>0 or stamina<w[5]: return
	attack_cd=w[4]
	stamina-=w[5]
	attack_flash=0.13
	strike_visual=0.22
	animate_actor(player,"swing",minf(0.52,w[4]),weapon)
	if life.hit_bounty(w[2],w[3]): return
	if contract_active and not target_down and job_kind=="blade" and in_attack_arc(target,w[3]):
		target_hp-=w[2]
		if target_hp<=0:
			fall_actor(target)
			target_down=true
			crime(75,"Target defeated. Escape and bank your reward.")
		else:
			animate_actor(target,"hit",0.28)
			target_marker.text="!"
			crime(35,"Target hit! Keep fighting or retreat.")
		return
	var nearest={}
	var dist=float(w[3])
	for g in guards:
		var d=player.position.distance_to(g.node.position)
		if d<dist and in_attack_arc(g.node,w[3]):
			dist=d
			nearest=g
	if not nearest.is_empty():
		nearest.hp-=w[2]
		nearest.stun=0.65
		nearest["windup"]=0.0
		animate_actor(nearest.node,"hit",0.32)
		crime(28,"Guard hit.")
		if nearest.hp<=0:
			fall_actor(nearest.node)
			guards.erase(nearest)
			run_loot+=10
			crime(18,"Guard defeated. +10 unbanked gold.")
		return
	for c in citizens:
		if near(c.node,1.7):
			c.panic=8.0
			crime(20,"Citizen alarmed the guards.")
			return

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	handle_control_key(event.keycode)

func handle_control_key(key: int) -> void:
	if key==KEY_F8:
		if is_instance_valid(mobile_controls): mobile_controls.toggle()
		return
	if key==KEY_ESCAPE:
		paused_menu=not paused_menu
		menu.visible=paused_menu
		menu_mode="pause" if paused_menu else ""
		if paused_menu:
			menu_text.text="MEDIEVAL EVIL\n\nCareer jobs: %d / 10\nGold: %d   Infamy: %d\nWeapon: %s\n\nEsc Resume" % [completed,gold,infamy,WEAPONS[weapon][0]]
		return
	if paused_menu:
		if menu_mode=="board" and key==KEY_N:
			job_page=(job_page+1)%maxi(1,ceili(job_options.size()/5.0))
			render_board()
		elif menu_mode=="hq" and key==KEY_T and hq_owned.has(3):
			paused_menu=false
			menu.hide()
			player.position=Vector3(23,0,25)
			say("Reached the Docks through your tunnel.")
		elif key>=KEY_1 and key<=KEY_5:
			var i=key-KEY_1
			if menu_mode=="board" and job_page*5+i<job_options.size(): start_contract(job_options[job_page*5+i])
			elif menu_mode=="shop" and i<4: buy(i)
			elif menu_mode=="hq" and i<4: buy_hq(i)
			elif menu_mode=="enterprise" and i<4: life.buy_enterprise(i)
		return
	if jailed:
		if key==KEY_E: jail_interact()
		if key==KEY_Q: angle-=PI/2
		if key==KEY_TAB: angle+=PI/2
		return
	match key:
		KEY_Q: angle-=PI/2
		KEY_TAB: angle+=PI/2
		KEY_E:
			animate_actor(player,"interact",0.32)
			interact()
		KEY_SPACE: attack()
		KEY_G: special()
		KEY_P: life.start_pick()
		KEY_C: life.traverse()
		KEY_V: pixel_rect.visible=not pixel_rect.visible
		KEY_F:
			if stamina>=10 and not life.indoor:
				block_time=0.38
				animate_actor(player,"parry",0.38)
				stamina-=10
		KEY_M: map_open=not map_open
		KEY_1:
			if unlocked[0] and heat<15: equip(0)
		KEY_2,KEY_3,KEY_4,KEY_5:
			var i=key-KEY_1
			if unlocked[i] and heat<15 and player.position.z>26: equip(i)

func update_camera() -> void:
	var offset=Vector3(14,22,14).rotated(Vector3.UP,angle)
	camera.position=player.position+offset
	camera.look_at(player.position+Vector3(0,0.45,0))
	camera.size=36 if map_open else 21
	# Fade obstructing buildings without disabling their collision.
	for h in houses:
		var n: Node3D=h.node
		var delta=n.position-player.position
		var toward=Vector3(offset.x,0,offset.z).normalized()
		var forward=delta.dot(toward)
		var side=(delta-toward*forward).length()
		var obstruct=forward>0 and forward<8 and side<4
		for m in n.get_children():
			if m is MeshInstance3D: m.transparency=0.72 if obstruct else 0.0

func update_guard(g: Dictionary, dt: float, sprint: bool) -> bool:
	var n: Node3D=g.node
	g.stun=maxf(0,g.stun-dt)
	var diff=player.position-n.position
	var distance=diff.length()
	var range_limit=9.0 if heat>20 else 5.5
	if event_name=="Royal procession" and zone(n.position)=="Palace": range_limit+=2.0
	if event_name=="Market festival" and zone(n.position)=="Market": range_limit*=0.75
	if clock_time>20 or clock_time<6: range_limit*=0.74
	var suspicious=not permitted(player.position) or (sprint and distance<3 and not permitted(n.position)) or incident_time>0
	var sees=distance<range_limit and line_clear(n.position,player.position) and (heat>20 or distance<2 or diff.normalized().dot(g.face)>0.2)
	if sees and (suspicious or heat>15):
		g.suspicion=minf(100,g.suspicion+dt*(80 if heat>20 else 35))
	else: g.suspicion=maxf(0,g.suspicion-dt*24)
	var detected=sees and (g.suspicion>35 or heat>20) and smoke_time<=0 and not life.concealment()
	if detected:
		g.state="pursuit"
		last_seen=player.position
		search_time=7
		heat=minf(100,heat+dt*11)
	elif heat>15 and search_time>0 and (g.state=="pursuit" or n.position.distance_to(last_seen)<13):
		if g.state!="search":
			g["search_goal"]=random_clear(last_seen,4.5)
		g.state="search"
	else:
		g.state="patrol"
	var goal: Vector3=g.goal
	var speed=1.8
	if g.state=="pursuit":
		goal=player.position
		speed=5.2 if g.elite else 4.6
	elif g.state=="search":
		goal=g.get("search_goal",last_seen)
		if n.position.distance_to(goal)<0.8:
			g.search_goal=random_clear(last_seen,5.5)
			goal=g.search_goal
		speed=3.5
	elif n.position.distance_to(goal)<0.7:
		g.goal=random_clear(g.home,7)
		goal=g.goal
	g.alert.text="!" if g.state=="pursuit" else "?" if g.state=="search" or g.suspicion>12 else ""
	g.alert.visible=distance<12
	g["attack_wait"]=maxf(0,float(g.get("attack_wait",0))-dt)
	g.node.scale=g.node.scale.lerp(Vector3.ONE,minf(1,dt*8))
	if g.stun>0:
		g["windup"]=0.0
	elif g.get("windup",0.0)>0:
		g.windup=maxf(0,g.windup-dt)
		g.alert.text="!!"
		if g.windup<=0:
			g.attack_wait=1.15
			animate_actor(n,"guard_strike",0.28)
			if detected and distance<2.0 and evade_time<=0:
				if block_time>0:
					g.stun=1.25
					animate_actor(n,"hit",0.35)
					animate_actor(player,"parry",0.3)
					block_time=0
					say("Parry! Guard staggered.",1.5)
				else:
					health=maxf(0,health-(22 if g.elite else 13))
					guard_hit_flash=0.18
					animate_actor(player,"hit",0.28)
	elif detected and distance<1.75 and g.attack_wait<=0:
		g["windup"]=0.42
		animate_actor(n,"windup",0.42)
	else:
		if g.stun<=0: navigate(g,goal,speed,dt)
	return detected

func _physics_process(dt: float) -> void:
	if is_instance_valid(mobile_controls): update_mobile_layout()
	if not is_instance_valid(player) or paused_menu: return
	if jailed:
		jail_tick(dt)
		return
	if life.indoor:
		life.room_tick(dt)
		return
	evade_time=maxf(0,evade_time-dt)
	strike_visual=maxf(0,strike_visual-dt)
	guard_hit_flash=maxf(0,guard_hit_flash-dt)

	ability_cd=maxf(0,ability_cd-dt)
	smoke_time=maxf(0,smoke_time-dt)
	attack_cd=maxf(0,attack_cd-dt)
	attack_flash=maxf(0,attack_flash-dt)
	attack_ring.visible=attack_flash>0
	attack_ring.position=player.position+Vector3(0,0.09,0)
	dodge_cd=maxf(0,dodge_cd-dt)
	block_time=maxf(0,block_time-dt)
	incident_time=maxf(0,incident_time-dt)
	message_timer=maxf(0,message_timer-dt)
	search_time=maxf(0,search_time-dt)
	clock_time=fmod(clock_time+dt*0.08,24.0)
	event_timer-=dt
	if event_timer<=0:
		event_timer=50.0
		event_name=["Market festival","Royal procession","Evening watch","Quiet streets"][rng.randi_range(0,3)]
		say("City event: "+event_name,4)
	var night=clock_time>20 or clock_time<6
	sun.light_energy=0.50 if night else 1.28
	for light in torch_lights:
		light.light_energy=(1.6 if night else 0.35)+sin(Time.get_ticks_msec()*0.013+light.position.x)*0.12
	ambient.ambient_light_energy=0.55 if night else 0.82
	var input=movement_input()
	var x=input.x
	var y=input.y
	var f=-camera.global_transform.basis.z
	f.y=0
	f=f.normalized()
	var right=camera.global_transform.basis.x
	right.y=0
	var motion=(right.normalized()*x-f*y).normalized()
	var sprint=(Input.is_physical_key_pressed(KEY_SHIFT) or (is_instance_valid(mobile_controls) and mobile_controls.sprint)) and stamina>3 and motion.length()>0
	var speed=4.3 if weapon!=2 else 4.0
	if sprint:
		speed+=2.7
		stamina=maxf(0,stamina-dt*16)
	else: stamina=minf(100,stamina+dt*(31 if hq_owned.has(1) else 23))
	if (Input.is_physical_key_pressed(KEY_CTRL) or (is_instance_valid(mobile_controls) and (mobile_controls.dodge or mobile_controls.dodge_pending))) and dodge_cd<=0 and stamina>=22 and motion.length()>0 and not life.concealment():
		stamina-=22
		dodge_cd=0.7
		evade_time=0.30
		if is_instance_valid(mobile_controls): mobile_controls.dodge_pending=false
		animate_actor(player,"dodge",0.30)
		for i in range(7): move_actor(player,motion*0.26)
	if not life.move_override(motion*speed*dt,dt): move_actor(player,motion*speed*dt)
	if contract_active and not target_down and is_instance_valid(target) and job_kind=="blade":
		if target_hp < 60.0+float(JOBS[active_job][5].size())*40.0+(65 if active_job==9 else 0):
			if target.position.distance_to(target_ai.goal)<0.7 or target.position.distance_to(player.position)<3:
				var away=(target.position-player.position).normalized()
				target_ai.goal=random_clear(target.position+away*4,2)
			navigate(target_ai,target_ai.goal,3.1,dt)
		else:
			if target.position.distance_to(target_ai.goal)<0.7: target_ai.goal=random_clear(target_home,4)
			navigate(target_ai,target_ai.goal,0.85,dt)
	var seen=false
	for g in guards:
		if update_guard(g,dt,sprint): seen=true
	for c in citizens:
		var n: Node3D=c.node
		if heat>30 and n.position.distance_to(player.position)<5 and line_clear(n.position,player.position):
			c.panic=5
			var away=(n.position-player.position).normalized()
			c.goal=random_clear(n.position+away*4,3)
		c.panic=maxf(0,c.panic-dt)
		if n.position.distance_to(c.goal)<0.8: c.goal=random_clear(c.home,7)
		navigate(c,c.goal,3.5 if c.panic>0 else 1.25,dt)
	if not seen and incident_time<=0:
		heat=maxf(0,heat-dt*(5.5 if search_time>0 else 10))
	backup_timer=maxf(0,backup_timer-dt)
	if heat>75 and backup_timer<=0 and guards.size()<20:
		var p=random_clear(player.position,13)
		if p.distance_to(player.position)>7: make_guard(p,true)
		backup_timer=9
	if health<=0:
		life.reset_attempt()
		enter_jail(true)
		return

	update_camera()
	active_zone=zone(player.position)
	var level=clampi(ceili(heat/20.0),0,5)
	hud.text="%s  |  %dg (+%d)  |  %s" % [active_zone,gold,run_loot,"WANTED "+str(level)+"/5" if level>0 else "Unnoticed"]
	health_bar.value=health
	heat_bar.value=heat
	stamina_bar.value=stamina
	var task="Visit the Market board or explore."
	var destination=Vector3(-18,0,-8)
	if contract_active:
		task="Return to Old Town when safe." if target_down else ("Eliminate: " if job_kind=="blade" else "Deliver: " if cargo_picked else "Collect: ")+target_name
		destination=Vector3(0,0,31) if target_down or not is_instance_valid(target) else target.position
		if not target_down and is_instance_valid(target):
			task+="  |  %d m" % player.position.distance_to(target.position)
	var direction=destination-player.position
	var screen_x=direction.dot(camera.global_transform.basis.x)
	var camera_forward=-camera.global_transform.basis.z
	camera_forward.y=0
	var screen_y=direction.dot(camera_forward.normalized())
	var arrow="↑" if abs(screen_y)>abs(screen_x) and screen_y>0 else "↓" if abs(screen_y)>abs(screen_x) else "→" if screen_x>0 else "←"
	compass.text="%s  Objective  %dm" % [arrow,direction.length()]
	objective_label.text=task
	toast.text=notice if message_timer>0 else ""
	var o=nearest_object()
	action_label.text="[E] "+str(o.name) if not o.is_empty() else ""
	if contract_active and not target_down and is_instance_valid(target):
		target_marker.visible=near(target,8)
		if near(target,WEAPONS[weapon][3] if job_kind=="blade" else 2.5): action_label.text="[SPACE] Engage" if job_kind=="blade" else "[E] Secure objective"
		if can_quiet_job(): action_label.text="[E] Quiet takedown (+60g)"
	for item in objects:
		item.marker.visible=not item.used and near(item.node,4)
	map_label.text="%02d:%02d  |  %s\n%s  •  %s" % [int(clock_time),int(fmod(clock_time,1.0)*60),ROLES[outfit],WEAPONS[weapon][0],"G: Ready" if ability_cd<=0 else "G: "+str(ceili(ability_cd))+"s"]
	life.tick(dt)
	weather_overlay.weather=life.weather
	if life.hiding: action_label.text="[E] Emerge"
	elif not life.roof.is_empty(): action_label.text="[C] Leap / descend"
	elif not life.nearest_citizen().is_empty() and action_label.text=="": action_label.text="[P] Pickpocket"


func refresh_hq() -> void:
	if is_instance_valid(hq_props):
		remove_child(hq_props)
		hq_props.queue_free()
	hq_props=Node3D.new()
	add_child(hq_props)
	if hq_owned.has(0):
		box(hq_props,Vector3(-3.6,0.35,34),Vector3(1.3,0.7,0.7),Color("#b7b39a"),"cloth")
		art.chest(hq_props,Vector3(-4,0,35))
	if hq_owned.has(1):
		box(hq_props,Vector3(4,0.9,34),Vector3(0.3,1.8,0.3),Color("#856441"),"wood")
		box(hq_props,Vector3(4,1.2,34),Vector3(1.1,0.7,0.45),Color("#a68d60"),"cloth")
	if hq_owned.has(2):
		art.stall(hq_props,Vector3(-5,0,37),Color("#558477"))
	if hq_owned.has(3):
		box(hq_props,Vector3(5,0.08,37),Vector3(1.8,0.16,1.8),Color("#554131"),"wood")
		box(hq_props,Vector3(5,0.2,37),Vector3(1.3,0.08,0.12),Color("#b69c6e"))

func enter_jail(penalty: bool) -> void:
	if penalty:
		gold=maxi(0,gold-25)
		run_loot=0
		if is_instance_valid(target): target.queue_free()
		contract_active=false
		target_down=false
	jailed=true
	jail_stage=0
	jail_alert=0
	jail_clock=0
	health=100
	heat=0
	stamina=100
	map_open=false
	paused_menu=false
	menu.hide()
	player.position=Vector3(60,0,0)
	if not is_instance_valid(jail_root):
		jail_root=Node3D.new()
		add_child(jail_root)
		box(jail_root,Vector3(60,-0.16,0),Vector3(12,0.3,12),Color("#77746b"),"stone")
		for x in [54,66]:
			box(jail_root,Vector3(x,1.25,0),Vector3(0.4,2.5,12),Color("#6d6d64"),"stone")
		box(jail_root,Vector3(60,1.25,-6),Vector3(12,2.5,0.4),Color("#6d6d64"),"stone")
		for x in [56,64]:
			box(jail_root,Vector3(x,1.25,6),Vector3(4,2.5,0.4),Color("#6d6d64"),"stone")
		jail_gate=Node3D.new()
		jail_root.add_child(jail_gate)
		for x in [-1.5,-1,-0.5,0,0.5,1,1.5]:
			box(jail_gate,Vector3(60+x,1.1,6),Vector3(0.10,2.2,0.12),Color("#515659"))
		jail_key=Node3D.new()
		jail_root.add_child(jail_key)
		jail_key.position=Vector3(56.5,0,-3.5)
		art.chest(jail_key,Vector3.ZERO)
		jail_guard=actor(Vector3(63,0,1),Color("#9f5142"),"guard")
		jail_guard.reparent(jail_root)
	jail_root.show()
	jail_gate.show()
	jail_key.show()
	save_progress()
	say("Captured. Reach the workbench, then escape past the sentry.",9)

func jail_interact() -> void:
	if jail_stage==0 and near(jail_key,2):
		jail_stage=1
		jail_key.hide()
		jail_gate.hide()
		say("Gate unlocked. Avoid the sentry and reach the exit.")
	elif jail_stage==1 and player.position.distance_to(Vector3(60,0,5.3))<2.0:
		escape_jail()
	else:
		say("Find the workbench, then the gate.",2)

func escape_jail() -> void:
	jailed=false
	jail_root.hide()
	health=75
	heat=30
	incident_time=2
	player.position=Vector3(23,0,25)
	last_seen=player.position
	save_progress()
	say("Escaped! Lose the guards before returning home.",6)

func jail_tick(dt: float) -> void:
	jail_clock+=dt
	message_timer=maxf(0,message_timer-dt)
	var input=movement_input()
	input.y=-input.y
	var forward=-camera.global_transform.basis.z
	forward.y=0
	var right=camera.global_transform.basis.x
	right.y=0
	var motion=(right.normalized()*input.x+forward.normalized()*input.y).normalized()
	player.position.x=clampf(player.position.x+motion.x*3.6*dt,54.6,65.4)
	player.position.z=clampf(player.position.z+motion.z*3.6*dt,-5.4,5.4)
	if motion.length()>0.1: player.rotation.y=atan2(motion.x,motion.z)
	jail_guard.position=Vector3(60+3.5*sin(jail_clock*0.8),0,1.7+1.4*cos(jail_clock*0.8))
	if player.position.distance_to(jail_guard.position)<2.5:
		jail_alert=minf(100,jail_alert+dt*48)
	else: jail_alert=maxf(0,jail_alert-dt*35)
	if jail_alert>=100:
		player.position=Vector3(60,0,-1)
		jail_stage=0
		jail_alert=0
		jail_key.show()
		jail_gate.show()
		say("The sentry caught you. Try again.",4)
	update_camera()
	hud.text="THE GAOL | Suspicion %d%%" % jail_alert
	health_bar.value=100
	heat_bar.value=jail_alert
	stamina_bar.value=100
	objective_label.text="Reach the workbench" if jail_stage==0 else "Reach the southern gate"
	map_label.text="PRISON BREAK"
	compass.text=""
	action_label.text="[E] Workbench" if jail_stage==0 and near(jail_key,2) else "[E] Escape" if jail_stage==1 and player.position.distance_to(Vector3(60,0,5.3))<2 else ""
	toast.text=notice if message_timer>0 else ""


func parchment_style() -> StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=Color("#211e19e8")
	s.border_color=Color("#987a47")
	s.set_border_width_all(1)
	s.content_margin_left=12
	s.content_margin_right=12
	s.content_margin_top=8
	s.content_margin_bottom=8
	return s

func build_landmarks() -> void:
	var abbey=Node3D.new()
	add_child(abbey)
	abbey.position=Vector3(-38,0,24)
	box(abbey,Vector3(0,3.2,0),Vector3(2.8,6.4,4),Color("#aaa49b"),"stone")
	box(abbey,Vector3(0,6.7,0),Vector3(3.0,0.5,4.2),Color("#555960"),"roof")
	box(abbey,Vector3(0,7.7,0),Vector3(0.3,1.6,0.3),Color("#6b5332"),"wood")
	box(abbey,Vector3(0,8.0,0),Vector3(1.3,0.23,0.3),Color("#6b5332"),"wood")
	for z in [-1,1]:
		box(abbey,Vector3(1.42,4.6,z),Vector3(0.08,1.55,0.65),Color("#665b79"))
	for p in [Vector3(36,0,-22),Vector3(36,0,-8),Vector3(-36,0,-23)]:
		box(self,p+Vector3(0,1.8,0),Vector3(0.17,3.6,0.17),Color("#665238"),"wood")
		box(self,p+Vector3(0.6,2.8,0),Vector3(1.1,1.35,0.10),Color("#813c36"),"cloth")
	for x in [20,29]:
		box(self,Vector3(x,2.5,38),Vector3(0.3,5,0.3),Color("#795437"),"wood")
	box(self,Vector3(24.5,5,38),Vector3(9.6,0.32,0.32),Color("#795437"),"wood")
	box(self,Vector3(-4.5,1.7,36),Vector3(0.22,3.4,0.22),Color("#655137"),"wood")
	box(self,Vector3(4.5,1.7,36),Vector3(0.22,3.4,0.22),Color("#655137"),"wood")
	box(self,Vector3(0,3.35,36),Vector3(9.3,0.22,0.5),Color("#805b37"),"wood")


func build_visual_layers() -> void:
	var render_layer=CanvasLayer.new()
	render_layer.layer=1
	add_child(render_layer)
	pixel_rect=ColorRect.new()
	render_layer.add_child(pixel_rect)
	pixel_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader_mat=ShaderMaterial.new()
	shader_mat.shader=preload("res://art/pixel_view.gdshader")
	pixel_rect.material=shader_mat
	var atmosphere=CanvasLayer.new()
	atmosphere.layer=2
	add_child(atmosphere)
	weather_overlay=preload("res://art/weather_overlay.gd").new()
	atmosphere.add_child(weather_overlay)
	weather_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func can_quiet_job() -> bool:
	if not contract_active or target_down or job_kind!="blade" or not near(target,1.65) or heat>12: return false
	var direction=(player.position-target.position).normalized()
	return target.transform.basis.z.dot(direction)<-0.25

func try_quiet_job() -> bool:
	if not can_quiet_job(): return false
	fall_actor(target)
	animate_actor(player,"swing",0.3,1)
	target_down=true
	clean_job=true
	crime(12,"Quiet takedown. Optional clean approach bonus earned.")
	return true


func add_torch(p: Vector3) -> void:
	var lamp=OmniLight3D.new()
	lamp.light_color=Color("#ffb36a")
	lamp.light_energy=0.45
	lamp.omni_range=6.0
	lamp.omni_attenuation=1.4
	lamp.shadow_enabled=false
	add_child(lamp)
	lamp.position=p
	torch_lights.append(lamp)
	var flame=box(self,p,Vector3(0.13,0.24,0.13),Color("#f7ba5b"))
	var m=flame.material_override as StandardMaterial3D
	m.emission_enabled=true
	m.emission=Color("#f5a052")
	m.emission_energy_multiplier=1.4


func movement_input() -> Vector2:
	var v=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if is_instance_valid(mobile_controls) and mobile_controls.enabled:
		v+=mobile_controls.movement
	return v.limit_length(1.0)

func setup_mobile() -> void:
	var layer=CanvasLayer.new()
	layer.layer=5
	add_child(layer)
	mobile_controls=preload("res://mobile_controls.gd").new()
	layer.add_child(mobile_controls)
	mobile_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mobile_controls.setup(self)
	update_mobile_layout()

func update_mobile_layout() -> void:
	var on=mobile_controls.enabled
	desktop_help.visible=not on
	var screen=get_viewport().get_visible_rect().size
	var panel=hud.get_parent().get_parent()
	panel.position=Vector2(12,10)
	map_label.visible=not on
	compass.position=Vector2(screen.x-300,78) if on else Vector2(850,70)
	action_label.position=Vector2(screen.x*0.36,screen.y-235) if on else Vector2(15,570)
	menu.position=Vector2(maxf(12,(screen.x-580)/2),maxf(10,(screen.y-480)/2)) if on else Vector2(285,130)
	if is_instance_valid(life.weather_label): life.weather_label.visible=not on
