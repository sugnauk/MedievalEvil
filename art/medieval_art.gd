extends RefCounted
var textures: Dictionary = {}
var materials: Dictionary = {}

func texture(kind: String) -> ImageTexture:
	if textures.has(kind): return textures[kind]
	var img = Image.create(64,64,false,Image.FORMAT_RGBA8)
	var rand = RandomNumberGenerator.new()
	rand.seed = 801 + kind.hash()
	for y in range(64):
		for x in range(64):
			var shade = rand.randf_range(0.86,1.0)
			var row = floori(y/8.0)
			var shift = (row%2)*8
			match kind:
				"stone":
					var xx = (x+shift)%16
					if y%8==0 or xx==0: shade=0.48
					elif y%8==1 or xx==1: shade=1.0
					else: shade=0.74+float(abs((row*17+floori((x+shift)/16.0)*13)%6))*0.045
				"cobble":
					var xx = (x+(row%2)*5)%10
					if y%8==0 or xx==0 or (xx==1 and y%8==1): shade=0.45
					elif y%8==1 or xx==1: shade=0.97
					else: shade=0.68+float(abs((row*13+floori(x/10.0)*7)%7))*0.045
				"roof":
					var rr = floori(y/5.0)
					var xx = (x+(rr%2)*4)%8
					if y%5==0 or xx==0: shade=0.48
					elif y%5==1: shade=1.0
					else: shade=0.72+float(abs((rr*11+floori(x/8.0)*3)%6))*0.04
				"wood":
					if x%12==0: shade=0.46
					elif x%12==1: shade=0.96
					else: shade=0.76+float((x*7)%9)*0.023
				"cloth":
					shade=0.82+float((x+y*3)%5)*0.04
				"water":
					shade=0.69+0.3*float((floori(y/3.0)+floori(x/13.0))%3)/2.0
				"plaster":
					if rand.randf()<0.045: shade=0.66
					else: shade=rand.randf_range(0.88,1.0)
			img.set_pixel(x,y,Color(shade,shade,shade,1))
	var tex=ImageTexture.create_from_image(img)
	textures[kind]=tex
	return tex

func material(kind: String, tint: Color, scale: Vector3=Vector3.ONE) -> StandardMaterial3D:
	var key=kind+str(tint)+str(scale)
	if materials.has(key): return materials[key]
	var mat=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.albedo_texture=texture(kind)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness=0.95
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=scale
	materials[key]=mat
	return mat

func cube(parent: Node3D, pos: Vector3, dims: Vector3, col: Color, kind: String="wood") -> MeshInstance3D:
	var n=MeshInstance3D.new()
	var b=BoxMesh.new()
	b.size=dims
	n.mesh=b
	n.material_override=material(kind,col,Vector3(0.65,0.65,0.65))
	parent.add_child(n)
	n.position=pos
	return n

func cylinder(parent: Node3D,pos: Vector3, radius: float, height: float, col: Color, kind: String="wood", sides: int=8) -> MeshInstance3D:
	var n=MeshInstance3D.new()
	var mesh=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=sides
	mesh.rings=1
	n.mesh=mesh
	n.material_override=material(kind,col)
	parent.add_child(n)
	n.position=pos
	return n

func barrel(parent: Node3D,p: Vector3) -> void:
	cylinder(parent,p+Vector3(0,0.42,0),0.38,0.84,Color("#8d633e"))
	for y in [0.15,0.67]:
		cylinder(parent,p+Vector3(0,y,0),0.40,0.075,Color("#494b4b"),"stone")

func tree(parent: Node3D,p: Vector3) -> void:
	cylinder(parent,p+Vector3(0,1.0,0),0.18,2.0,Color("#66513b"))
	for offset in [Vector3(0,2.35,0),Vector3(-0.48,2,0.2),Vector3(0.48,2.2,-0.25),Vector3(0,2.85,0)]:
		var n=MeshInstance3D.new()
		var m=SphereMesh.new()
		m.radius=0.83
		m.height=1.4
		m.radial_segments=7
		m.rings=3
		n.mesh=m
		n.material_override=material("plaster",Color("#536a40"))
		parent.add_child(n)
		n.position=p+offset

func stall(parent: Node3D,p: Vector3,col: Color) -> void:
	for x in [-1,1]:
		for z in [-0.65,0.65]:
			cube(parent,p+Vector3(x,0.95,z),Vector3(0.11,1.9,0.11),Color("#65462f"))
	cube(parent,p+Vector3(0,0.83,0),Vector3(2.25,0.17,1.45),Color("#94683e"))
	for i in range(8):
		cube(parent,p+Vector3(-0.98+i*0.28,1.98,0),Vector3(0.28,0.12,1.7),col if i%2==0 else Color("#d8cbb0"),"cloth")
	for i in range(4):
		cube(parent,p+Vector3(-0.75+i*0.5,1.03,0),Vector3(0.36,0.25,0.42),[Color("#9c4638"),Color("#78894b"),Color("#d3a04d"),Color("#b0a17a")][i],"cloth")

func lamp(parent: Node3D,p: Vector3) -> void:
	cube(parent,p+Vector3(0,1.1,0),Vector3(0.12,2.2,0.12),Color("#55493b"))
	cube(parent,p+Vector3(0,2.2,0),Vector3(0.34,0.42,0.34),Color("#f0c67a"),"cloth")
	cube(parent,p+Vector3(0,2.46,0),Vector3(0.43,0.13,0.43),Color("#504b43"),"stone")

func chest(parent: Node3D,p: Vector3) -> void:
	cube(parent,p+Vector3(0,0.32,0),Vector3(0.95,0.64,0.58),Color("#956336"))
	for x in [-0.32,0.32]:
		cube(parent,p+Vector3(x,0.32,0.31),Vector3(0.08,0.62,0.06),Color("#b39457"),"stone")
	cube(parent,p+Vector3(0,0.4,0.32),Vector3(0.17,0.15,0.06),Color("#e3bd69"),"stone")

func decorate(parent: Node3D) -> void:
	for p in [Vector3(-22,0,-13),Vector3(-14,0,-10),Vector3(-20,0,-20)]:
		stall(parent,p,Color("#9c4d43") if p.x<-20 else Color("#557d78"))
	for p in [Vector3(18,0,25),Vector3(28,0,26),Vector3(30,0,18),Vector3(-10,0,29),Vector3(-25,0,-5)]:
		barrel(parent,p)
	for p in [Vector3(-30,0,22),Vector3(-21,0,28),Vector3(-29,0,30),Vector3(12,0,34),Vector3(-12,0,-24)]:
		tree(parent,p)
	for p in [Vector3(-4,0,30),Vector3(4,0,30),Vector3(-16,0,-6),Vector3(16,0,-6),Vector3(4,0,-27),Vector3(-4,0,-27),Vector3(20,0,17)]:
		lamp(parent,p)
	# Palace silhouette beyond the northern playable boundary.
	for x in [-10,10]:
		cube(parent,Vector3(x,4,-42),Vector3(4.5,8,5),Color("#a3a097"),"stone")
		for dx in [-1.6,0,1.6]:
			cube(parent,Vector3(x+dx,8.5,-40),Vector3(0.9,1,1),Color("#a3a097"),"stone")
	cube(parent,Vector3(0,3,-42),Vector3(17,6,5),Color("#92938a"),"stone")
	# Harbour water and moored boat just outside the collision boundary.
	cube(parent,Vector3(25,-0.25,44),Vector3(30,0.2,10),Color("#527982"),"water")
	cube(parent,Vector3(24,0.2,42),Vector3(2.5,0.7,6),Color("#765037"))
	cube(parent,Vector3(24,2.2,42),Vector3(0.14,4,0.14),Color("#77513b"))
	cube(parent,Vector3(24,2.75,42),Vector3(2.5,1.9,0.10),Color("#d6c4a0"),"cloth")
