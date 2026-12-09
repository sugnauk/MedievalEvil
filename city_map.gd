extends Control

var town
var expanded = false
const AREAS = [
	["PALACE",Vector2(0,-32),Color("#b0a284")],
	["MARKET",Vector2(-18,-14),Color("#a78b61")],
	["BARRACKS",Vector2(24,-17),Color("#889397")],
	["ABBEY",Vector2(-25,23),Color("#a096b3")],
	["DOCKS",Vector2(23,19),Color("#719aab")],
	["OLD TOWN",Vector2(0,30),Color("#829d80")]
]

func point(p: Vector2) -> Vector2:
	return (p+Vector2(40,40))/80.0*size

func _process(_dt: float) -> void:
	if is_instance_valid(town):
		visible=not town.jailed and not town.life.indoor
		expanded=town.map_open
		var mobile=is_instance_valid(town.mobile_controls) and town.mobile_controls.enabled
		visible=visible and (not mobile or expanded)
		var side=420.0 if expanded else 172.0
		size=Vector2(side,side)
		var screen=get_viewport_rect().size
		position=Vector2((screen.x-side)/2,(screen.y-side)/2) if mobile else Vector2(screen.x-side-16,screen.y-side-46)
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(town) or town.jailed or town.life.indoor: return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.06,0.09,0.10,0.91))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#927d57"),false,2)
	for a in AREAS:
		var p=point(a[1])
		draw_circle(p,size.x*0.087,a[2].darkened(0.38))
		if expanded:
			draw_string(ThemeDB.fallback_font,p+Vector2(-30,-12),a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#e4d6be"))
	for wall in town.walls:
		var p=point(wall.position)
		draw_rect(Rect2(p,wall.size/80.0*size),Color("#535750"))
	for o in town.objects:
		if o.used: continue
		var n: Node3D=o.node
		var p=point(Vector2(n.position.x,n.position.z))
		var color=Color("#d7b668")
		if o.type=="home": color=Color("#78d8a2")
		if o.type=="outfit": color=Color("#85c3c8")
		if o.type=="loot" and not expanded: continue
		draw_circle(p,3.0 if expanded else 2.0,color)
	if expanded or town.heat>15:
		for g in town.guards:
			var n: Node3D=g.node
			draw_circle(point(Vector2(n.position.x,n.position.z)),2.5,Color("#c46960"))
	if town.contract_active and not town.target_down and is_instance_valid(town.target):
		var p=town.target.position
		draw_arc(point(Vector2(p.x,p.z)),6,0,TAU,20,Color("#ffdd88"),2)
	if town.life.bounty_taken and is_instance_valid(town.life.bounty.get("node")):
		var b=town.life.bounty.node.position
		draw_circle(point(Vector2(b.x,b.z)),4,Color("#e2a575"))
	var pos=town.player.position
	draw_circle(point(Vector2(pos.x,pos.z)),4.5,Color("#b4ecff"))
	draw_string(ThemeDB.fallback_font,Vector2(8,16),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#e7d8b9"))
