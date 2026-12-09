extends Node3D

var town
var interior: Node3D
var indoor = false
var interior_kind = ""
var interior_origin = Vector3.ZERO
var entrance = Vector3.ZERO
var indoor_points: Array = []
var room_center = Vector3(110,0,0)
var robbed: Array = []
var pick_target = {}
var pick_time = 0.0
var picking = false
var pick_marker: Label
var hiding = false
var hidden_time = 0.0
var hide_node: Node3D
var bounty: Dictionary = {}
var bounty_taken = false
var bounty_ready = false
var caravan: Dictionary = {}
var influence = 0
var businesses: Array = []
var accomplice: Node3D
var income_timer = 0.0
var roof = {}
var leap_time = 0.0
var leap_from = Vector3.ZERO
var leap_to = Vector3.ZERO
var leap_roof = {}
var leap_duration = 0.35
var weather = "Clear"
var weather_timer = 38.0
var weather_clock = 0.0
var rain: Control
var weather_label: Label
var last_hit = 0.0
const RANKS = ["Petty Thief","Outlaw","Professional Criminal","Crime Lord","Enemy of the Crown","King of the Underworld"]
const THRESHOLDS = [0,3,8,15,25,40]
const ENTER_COST = 0
const BUSINESSES = [["Tavern share",240,12],["Dock warehouse",420,22],["Market fence",600,34]]

func setup(t) -> void:
	town=t
	town.add_child(self)
	for data in [
		[Vector3(-18,0,5),"The Crooked Crown","tavern"],
		[Vector3(-18,0,-19),"Silk merchant","shop"],
		[Vector3(-17,0,30),"Townhouse","house"],
		[Vector3(10,0,-27),"Royal hall","castle"]
	]:
		town.point_of_interest(data[0],data[1],Color("#c3a071"),"interior")
		town.objects.back()["room"]=data[2]
	for p in [Vector3(-10,0,8),Vector3(19,0,25),Vector3(-24,0,10),Vector3(5,0,-25)]:
		town.point_of_interest(p,"Hide in cart",Color("#657b66"),"hide")
		var o=town.objects.back()
		town.art.barrel(o.node,Vector3(0.6,0,0))
		town.art.cube(o.node,Vector3(0,0.38,0),Vector3(1.65,0.55,1.3),Color("#71583a"))
	town.point_of_interest(Vector3(0,0,37),"Criminal enterprises",Color("#b99a66"),"enterprise")
	town.point_of_interest(Vector3(-15,0,-8),"Bounty notice",Color("#a9a2a0"),"bounty")
	spawn_caravan()
	pick_marker=Label.new()
	pick_marker.position=Vector2(390,475)
	pick_marker.add_theme_font_size_override("font_size",20)
	pick_marker.add_theme_color_override("font_color",Color("#ffe0a0"))
	town.hud.get_parent().get_parent().get_parent().add_child(pick_marker)
	pick_marker.hide()
	weather_label=Label.new()
	weather_label.position=Vector2(850,104)
	weather_label.add_theme_color_override("font_color",Color("#c5c0ab"))
	town.hud.get_parent().get_parent().get_parent().add_child(weather_label)
	apply_accomplice()

func rank() -> String:
	var score=influence+town.infamy*2
	var idx=0
	for i in range(THRESHOLDS.size()):
		if score>=THRESHOLDS[i]: idx=i
	return RANKS[idx]

func earn_rep(amount: int) -> void:
	var before=rank()
	influence+=amount
	if rank()!=before: town.say("New criminal rank: "+rank(),6)

func save(cfg: ConfigFile) -> void:
	cfg.set_value("world","influence",influence)
	cfg.set_value("world","businesses",businesses)

func load_data(cfg: ConfigFile) -> void:
	influence=int(cfg.get_value("world","influence",0))
	businesses=cfg.get_value("world","businesses",[])

func spawn_caravan() -> void:
	var n=Node3D.new()
	add_child(n)
	n.position=Vector3(0,0,9)
	town.art.cube(n,Vector3(0,0.65,0),Vector3(1.5,0.85,2.2),Color("#8e6945"))
	for x in [-0.8,0.8]:
		for z in [-0.65,0.65]:
			var wheel=town.art.cylinder(n,Vector3(x,0.42,z),0.43,0.16,Color("#58412e"))
			wheel.rotation.z=PI/2
	town.art.chest(n,Vector3(0,1.05,0))
	caravan={"node":n,"goal":Vector3(0,0,-8),"path":[],"replan":0.0,"robbed":false,"respawn":0.0}

func nearest_citizen() -> Dictionary:
	var best={}
	var dist=2.0
	for c in town.citizens:
		var d=town.player.position.distance_to(c.node.position)
		if d<dist and not c.get("picked",false):
			best=c
			dist=d
	return best

func start_pick() -> void:
	if indoor or town.jailed or town.paused_menu or not roof.is_empty(): return
	if picking:
		finish_pick()
		return
	pick_target=nearest_citizen()
	if pick_target.is_empty():
		town.say("Move near a citizen to pickpocket.",2)
		return
	picking=true
	town.animate_actor(town.player,"interact",0.45)
	pick_time=0
	pick_marker.show()
	town.say("Press P when the marker reaches the gold zone.",3)

func finish_pick() -> void:
	if not picking: return
	var phase=fmod(pick_time*1.5,1.0)
	var success=phase>=0.40 and phase<=0.62 and is_instance_valid(pick_target.node) and town.near(pick_target.node,2.5)
	if success:
		pick_target["picked"]=true
		town.run_loot+=town.rng.randi_range(12,30)
		earn_rep(1)
		town.say("Purse lifted. Bank your loot.",3)
	else:
		town.crime(30,"Pickpocketing detected!")
	picking=false
	pick_marker.hide()

func handle_object(o: Dictionary) -> bool:
	match o.type:
		"interior": enter_room(o.room,o.node.position,o.name)
		"hide":
			if town.heat>0 and town.search_time>5:
				town.say("Break line of sight before hiding.")
			else:
				hiding=true
				hidden_time=0
				hide_node=o.node
				town.player.hide()
				town.say("Hidden. Press E to emerge.",3)
		"enterprise": show_enterprise()
		"bounty": start_bounty()
		_: return false
	return true

func show_enterprise() -> void:
	town.paused_menu=true
	town.menu_mode="enterprise"
	town.menu.show()
	var lines="CRIMINAL ENTERPRISES\n"+rank()+"\n\n"
	for i in range(BUSINESSES.size()):
		lines+="%d  %s  %s\n" % [i+1,BUSINESSES[i][0],"Owned" if businesses.has(i) else str(BUSINESSES[i][1])+"g"]
	lines+="4  Recruit lookout (200g; rank Crime Lord)\n\n1–4 Purchase  |  Esc Close"
	town.menu_text.text=lines

func buy_enterprise(i: int) -> void:
	if i==3:
		if influence+town.infamy*2<15 or town.gold<200 or businesses.has(3): return
		town.gold-=200
		businesses.append(3)
		apply_accomplice()
	elif i>=0 and i<BUSINESSES.size():
		if influence+town.infamy*2<8 or town.gold<BUSINESSES[i][1] or businesses.has(i): 
			town.say("Requires Professional Criminal rank and enough gold.")
			return
		town.gold-=BUSINESSES[i][1]
		businesses.append(i)
	else: return
	town.save_progress()
	show_enterprise()

func apply_accomplice() -> void:
	if businesses.has(3) and not is_instance_valid(accomplice):
		accomplice=town.actor(Vector3(2,0,34),Color("#526c58"),"civilian")
		town.sign3(accomplice,"+",Vector3(0,2,0),Color("#87b89a"))

func start_bounty() -> void:
	if bounty_ready:
		town.gold+=160
		earn_rep(2)
		bounty_ready=false
		town.save_progress()
		town.say("Bounty paid: 160 gold.")
		return
	if bounty_taken:
		town.say("Find the marked rogue in Old Town.")
		return
	var n=town.actor(Vector3(-12,0,8),Color("#8f6853"),"target")
	var marker=town.sign3(n,"?",Vector3(0,2,0),Color("#d6ad65"))
	bounty={"node":n,"hp":100,"goal":Vector3(-12,0,-7),"path":[],"replan":0.0,"marker":marker,"windup":0.0,"cooldown":0.0,"angry":false}
	bounty_taken=true
	town.say("Bounty: defeat the rogue in western Old Town.")

func hit_bounty(damage: float, reach: float) -> bool:
	if not bounty_taken or not is_instance_valid(bounty.get("node")) or not town.near(bounty.node,reach): return false
	if not town.in_attack_arc(bounty.node,reach): return false
	bounty.hp-=damage
	town.animate_actor(bounty.node,"hit",0.28)
	bounty.angry=true
	bounty.windup=0.0
	bounty.cooldown=0.5
	if bounty.hp<=0:
		town.fall_actor(bounty.node)
		bounty_taken=false
		bounty_ready=true
		town.say("Rogue defeated. Return to the bounty notice.")
	else: town.say("Rogue wounded.",2)
	return true

func rob_caravan() -> bool:
	if not caravan.robbed and town.near(caravan.node,2.8):
		caravan.robbed=true
		caravan.respawn=60
		town.run_loot+=65
		earn_rep(2)
		town.crime(45,"Merchant cart robbed.")
		return true
	return false

func enter_room(kind: String,p: Vector3,title: String) -> void:
	if indoor or not roof.is_empty(): return
	if kind=="castle" and town.outfit!=4:
		town.crime(25,"Trespassing in the royal hall.")
	indoor=true
	interior_kind=kind
	entrance=p
	interior_origin=town.player.position
	interior=Node3D.new()
	add_child(interior)
	indoor_points=[]
	town.box(interior,room_center+Vector3(0,-0.15,0),Vector3(12,0.3,10),Color("#84704d"),"wood")
	for x in [-6,6]:
		town.box(interior,room_center+Vector3(x,1.4,0),Vector3(0.3,2.8,10),Color("#a49b85"),"stone")
	town.box(interior,room_center+Vector3(0,1.4,-5),Vector3(12,2.8,0.3),Color("#a49b85"),"stone")
	town.art.lamp(interior,room_center+Vector3(-5,0,-4))
	town.art.lamp(interior,room_center+Vector3(5,0,-4))
	room_point("Leave",Vector3(0,0,4),"exit")
	match kind:
		"tavern":
			for p2 in [Vector3(-3,0,0),Vector3(3,0,0)]:
				town.box(interior,room_center+p2+Vector3(0,0.65,0),Vector3(2.2,0.25,1.5),Color("#795536"),"wood")
			room_point("Dice table",Vector3(-3,0,2),"dice")
			room_point("Innkeeper: rest (15g)",Vector3(3,0,-2),"rest")
		"shop":
			town.art.stall(interior,room_center+Vector3(0,0,-2),Color("#996546"))
			room_point("Rob merchant",Vector3(3,0,-2),"rob")
		"house":
			town.box(interior,room_center+Vector3(-3,0.4,-2),Vector3(2,0.8,1.3),Color("#a58a6b"),"cloth")
			room_point("Steal household chest",Vector3(3,0,-2),"burgle")
		"castle":
			town.box(interior,room_center+Vector3(0,0.4,-3),Vector3(3,0.8,2),Color("#88745a"),"stone")
			town.box(interior,room_center+Vector3(0,1.4,-3),Vector3(1.3,2.2,0.7),Color("#b38d48"),"wood")
			room_point("Royal valuables",Vector3(4,0,-2),"royal")
	town.player.position=room_center+Vector3(0,0,2.5)
	town.map_open=false
	town.say(title,3)
	town.update_camera()

func room_point(title: String,p: Vector3,kind: String) -> void:
	var n=Node3D.new()
	interior.add_child(n)
	n.position=room_center+p
	if kind in ["burgle","royal","rob"]: town.art.chest(n,Vector3.ZERO)
	else: town.box(n,Vector3(0,0.18,0),Vector3(1.1,0.36,1.1),Color("#a58b5c"),"wood")
	var l=town.sign3(n,"+",Vector3(0,1.5,0),Color("#e7c67a"))
	indoor_points.append({"node":n,"name":title,"kind":kind,"marker":l})

func room_nearest() -> Dictionary:
	for p in indoor_points:
		if town.near(p.node,2.3): return p
	return {}

func room_action() -> void:
	var p=room_nearest()
	if p.is_empty(): return
	match p.kind:
		"exit": leave_room()
		"rest":
			if town.gold>=15 and town.heat<10:
				town.gold-=15
				town.health=100
				town.save_progress()
				town.say("Rested.")
		"dice":
			# Fictional in-game currency only; no purchases or real-money payouts.
			if town.gold<10:
				town.say("Dice requires 10 banked gold.")
			else:
				town.gold-=10
				var a=town.rng.randi_range(1,6)+town.rng.randi_range(1,6)
				var b=town.rng.randi_range(1,6)+town.rng.randi_range(1,6)
				if a>b: town.gold+=20
				elif a==b: town.gold+=10
				town.save_progress()
				town.say("Dice: %d vs %d. %s" % [a,b,"Win" if a>b else "Draw" if a==b else "Loss"])
		_:
			if robbed.has(interior_kind):
				town.say("Already emptied this visit.")
				return
			robbed.append(interior_kind)
			town.run_loot+=85 if p.kind=="royal" else 45
			earn_rep(2)
			town.crime(65 if p.kind=="royal" else 35,"Valuables taken. Return to the city.")

func leave_room() -> void:
	indoor=false
	interior.queue_free()
	town.player.position=interior_origin
	town.incident_time=2 if town.heat>0 else 0
	town.last_seen=town.player.position
	town.update_camera()

func room_tick(dt: float) -> void:
	town.message_timer=maxf(0,town.message_timer-dt)
	var x=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var y=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var f=-town.camera.global_transform.basis.z
	f.y=0
	var r=town.camera.global_transform.basis.x
	r.y=0
	var dir=(r.normalized()*x+f.normalized()*y).normalized()
	town.player.position.x=clampf(town.player.position.x+dir.x*4*dt,104.5,115.5)
	town.player.position.z=clampf(town.player.position.z+dir.z*4*dt,-4.5,4.5)
	if dir.length()>0.1: town.player.rotation.y=atan2(dir.x,dir.z)
	town.update_camera()
	var p=room_nearest()
	town.hud.text="%s | %dg (+%d)" % [interior_kind.capitalize(),town.gold,town.run_loot]
	town.objective_label.text="Explore the interior"
	town.action_label.text="[E] "+p.name if not p.is_empty() else ""
	town.toast.text=town.notice if town.message_timer>0 else ""
	town.compass.text=""
	town.heat_bar.value=town.heat
	town.health_bar.value=town.health
	town.stamina_bar.value=town.stamina

func traverse() -> void:
	if indoor or town.jailed or hiding or leap_time>0: return
	var pos=town.player.position
	if not roof.is_empty():
		var destination={}
		var distance=9.0
		for h in town.houses:
			if h==roof: continue
			var d=Vector2(pos.x-h.node.position.x,pos.z-h.node.position.z).length()
			if d<distance and town.player.transform.basis.z.dot((h.node.position-Vector3(pos.x,0,pos.z)).normalized())>0.15:
				distance=d
				destination=h
		if not destination.is_empty():
			begin_leap(Vector3(destination.node.position.x,destination.roof_y,destination.node.position.z),destination,0.6)
		else:
			var base=Vector3(pos.x,0,pos.z)
			var cell=town.closest_cell(base)
			var p=Vector3(cell.x,0,cell.y)
			if not town.clear_at(p): p=town.random_clear(base,9)
			if town.clear_at(p): begin_leap(p,{},0.45)
		return
	var nearest={}
	var best=2.8
	for h in town.houses:
		var r: Rect2=h.bounds
		var p2=Vector2(pos.x,pos.z)
		var closest=Vector2(clampf(p2.x,r.position.x,r.end.x),clampf(p2.y,r.position.y,r.end.y))
		var d=p2.distance_to(closest)
		if d<best:
			best=d
			nearest=h
	if not nearest.is_empty():
		begin_leap(Vector3(nearest.node.position.x,nearest.roof_y,nearest.node.position.z),nearest,0.55)
	else:
		var p=pos+town.player.transform.basis.z*2.5
		if town.clear_at(p): begin_leap(p,{},0.28)

func begin_leap(dest: Vector3,next_roof: Dictionary,duration: float) -> void:
	if town.stamina<15: return
	town.stamina-=15
	leap_from=town.player.position
	leap_to=dest
	leap_roof=next_roof
	leap_duration=duration
	leap_time=duration
	town.animate_actor(town.player,"climb" if dest.y>leap_from.y+1.0 else "jump",duration)

func move_override(v: Vector3,dt: float) -> bool:
	if hiding: return true
	if leap_time>0:
		leap_time=maxf(0,leap_time-dt)
		var t=1-leap_time/leap_duration
		town.player.position=leap_from.lerp(leap_to,t)+Vector3(0,sin(t*PI)*0.65,0)
		if leap_time<=0:
			roof=leap_roof
			town.player.position=leap_to
		return true
	if roof.is_empty(): return false
	var r: Rect2=roof.bounds
	town.player.position.x=clampf(town.player.position.x+v.x,r.position.x+0.4,r.end.x-0.4)
	town.player.position.z=clampf(town.player.position.z+v.z,r.position.y+0.4,r.end.y-0.4)
	if v.length()>0.01: town.player.rotation.y=atan2(v.x,v.z)
	return true

func concealment() -> bool:
	return hiding or not roof.is_empty() or leap_time>0 or indoor

func emerge() -> void:
	hiding=false
	town.player.show()
	town.say("Left hiding place.",2)

func reset_attempt() -> void:
	if hiding: emerge()
	if indoor: leave_room()
	roof={}
	leap_time=0
	picking=false
	if is_instance_valid(pick_marker): pick_marker.hide()

func bank() -> void:
	robbed.clear()
	for c in town.citizens: c["picked"]=false
	earn_rep(1)

func tick(dt: float) -> void:
	weather_clock+=dt
	weather_timer-=dt
	if weather_timer<=0:
		weather_timer=65
		weather=["Clear","Rain","Mist"][town.rng.randi_range(0,2)]
	town.ambient.fog_enabled=weather!="Clear"
	town.ambient.fog_light_color=Color("#89948e")
	town.ambient.fog_density=0.012 if weather=="Rain" else 0.025 if weather=="Mist" else 0.0
	weather_label.text=weather+" | "+rank()
	if picking:
		pick_time+=dt
		var phase=fmod(pick_time*1.5,1.0)
		var bar=""
		for i in range(20):
			bar+="|" if i==mini(19,int(phase*20)) else "=" if i>=8 and i<=12 else "-"
		pick_marker.text="PICKPOCKET  ["+bar+"]   P"
		if pick_time>5 or not town.near(pick_target.node,2.5): finish_pick()
	if hiding:
		hidden_time+=dt
		town.heat=maxf(0,town.heat-dt*14)
		if hidden_time>20: emerge()
	if caravan.robbed:
		caravan.respawn-=dt
		if caravan.respawn<=0: caravan.robbed=false
	if town.near(caravan.node,2.8) and not caravan.robbed: town.action_label.text="[E] Rob merchant cart"
	var n: Node3D=caravan.node
	if n.position.distance_to(caravan.goal)<1: caravan.goal=Vector3(0,0,-8) if caravan.goal.z>0 else Vector3(0,0,9)
	town.navigate(caravan,caravan.goal,1.15,dt)
	if bounty_taken and is_instance_valid(bounty.node):
		bounty.marker.visible=town.near(bounty.node,9)
		var dist=bounty.node.position.distance_to(town.player.position)
		bounty.cooldown=maxf(0,bounty.cooldown-dt)
		if bounty.angry and not concealment():
			bounty.marker.text="!"
			if bounty.windup>0:
				bounty.windup=maxf(0,bounty.windup-dt)
				bounty.marker.text="!!"
				if bounty.windup<=0:
					bounty.cooldown=1.0
					town.animate_actor(bounty.node,"guard_strike",0.28)
					if dist<2.0 and town.evade_time<=0:
						if town.block_time>0:
							town.block_time=0
							bounty.cooldown=1.8
							town.say("Rogue parried.",2)
						else:
							town.health=maxf(0,town.health-16)
							town.guard_hit_flash=0.18
							town.animate_actor(town.player,"hit",0.28)
			elif dist<1.6 and bounty.cooldown<=0:
				bounty.windup=0.45
				town.animate_actor(bounty.node,"windup",0.45)
			elif dist>1.6:
				town.navigate(bounty,town.player.position,3.2,dt)
		else:
			bounty.marker.text="?"
			if bounty.node.position.distance_to(bounty.goal)<1: bounty.goal=Vector3(-12,0,-7) if bounty.goal.z>0 else Vector3(-12,0,8)
			town.navigate(bounty,bounty.goal,1.8,dt)
	income_timer+=dt
	if income_timer>=90:
		income_timer=0
		var earned=0
		for i in businesses:
			if i<3: earned+=BUSINESSES[i][2]
		if earned>0:
			town.gold+=earned
			town.save_progress()
			town.say("Enterprise income: +%dg" % earned)
	if is_instance_valid(accomplice) and town.heat>20 and town.near(accomplice,9): town.heat=maxf(0,town.heat-dt*3)
