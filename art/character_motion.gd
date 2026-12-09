extends Node
# Local-space poses driven by actual displacement. No physics transforms are changed.
var actor: Node3D
var parts: Array = []
var rest: Array = []
var last_pos = Vector3.ZERO
var phase = 0.0
var speed = 0.0
var elapsed = 0.0
var clip = ""
var clip_time = 0.0
var clip_duration = 0.0
var variant = 0
var fallen = false
var body_parts = 0

func setup(n: Node3D) -> void:
	actor=n
	last_pos=n.position
	for child in n.get_children():
		if child is MeshInstance3D:
			parts.append(child)
			rest.append(child.transform)
	body_parts=parts.size()
	phase=float(n.get_instance_id()%100)*0.0628

func play(name: String, seconds: float, style: int=0) -> void:
	if fallen: return
	clip=name
	clip_duration=maxf(seconds,0.01)
	clip_time=clip_duration
	variant=style
	if name=="fall": fallen=true

func reset_motion() -> void:
	if fallen: return
	last_pos=actor.position
	speed=0
	clip=""
	clip_time=0

func _process(dt: float) -> void:
	if not is_instance_valid(actor): return
	var scene=get_tree().current_scene
	if is_instance_valid(scene) and scene.get("paused_menu")==true: return
	elapsed+=dt
	var delta=actor.position-last_pos
	last_pos=actor.position
	var measured=Vector2(delta.x,delta.z).length()/maxf(dt,0.001)
	if measured>18: measured=0
	speed=lerpf(speed,measured,minf(1,dt*12))
	phase+=dt*lerpf(2.2,12.0,clampf(speed/7.0,0,1))
	var moving=clampf(speed/2.0,0,1)
	var stride=sin(phase)*moving*lerpf(0.38,0.88,clampf(speed/7,0,1))
	var bob=(abs(sin(phase))*0.075*moving)+(sin(elapsed*2.7)*0.018*(1-moving))
	var lean=-0.18*clampf(speed/7,0,1)
	var arms=Vector2(-stride*0.74,stride*0.74)
	var legs=Vector2(stride,-stride)
	var tilt=0.0
	var twist=0.0
	var weapon_rot=Vector3.ZERO
	var weapon_offset=Vector3.ZERO
	var lift=0.0
	var cape_swing=-0.18-abs(stride)*0.5
	var t=1.0-clip_time/maxf(clip_duration,0.01)
	if clip_time>0 or fallen:
		t=clampf(t,0,1)
		var pulse=sin(t*PI)
		match clip:
			"swing":
				arms.y=-1.8*pulse
				twist=sin(t*TAU)*0.26
				if variant==0:
					weapon_rot=Vector3(-0.65*pulse,1.6*sin(t*TAU),-1.9*pulse)
				elif variant==1:
					weapon_rot=Vector3(-1.4*pulse,0,0.5*pulse)
					weapon_offset.z=0.46*pulse
				elif variant==2:
					weapon_rot=Vector3(-2.1*pulse,0,0.45*pulse)
					arms.x=-1.1*pulse
				else:
					weapon_rot=Vector3(-PI*0.48*pulse,0,0)
					weapon_offset.z=0.66*pulse
			"parry":
				arms=Vector2(-1.0*pulse,-1.4*pulse)
				weapon_rot=Vector3(-0.85*pulse,0,-1.25*pulse)
				lean=0.18*pulse
			"dodge":
				lean=-1.15*pulse
				bob-=0.36*pulse
				arms=Vector2(1.2*pulse,1.2*pulse)
				legs=Vector2(-1.0*pulse,-1.0*pulse)
				cape_swing=-1.1*pulse
			"climb":
				arms=Vector2(-2.2*pulse,-2.2*pulse)
				legs=Vector2(-0.8*pulse,0.8*pulse)
				lean=-0.28*pulse
			"jump":
				arms=Vector2(-1.25*pulse,-1.25*pulse)
				legs=Vector2(-0.85*pulse,0.65*pulse)
				cape_swing=-0.9*pulse
			"hit":
				lean=0.34*pulse
				tilt=0.23*pulse
				bob-=0.12*pulse
				arms=Vector2(0.55*pulse,0.55*pulse)
			"windup":
				arms.y=-1.95*sin(t*PI*0.5)
				weapon_rot=Vector3(-1.9*sin(t*PI*0.5),0,0)
				lean=0.17*t
			"guard_strike":
				arms.y=1.5*pulse
				weapon_rot=Vector3(1.7*pulse,0,-0.45*pulse)
				lean=-0.38*pulse
			"interact":
				arms.y=-1.25*pulse
				lean=-0.21*pulse
			"fall":
				var fall=smoothstep(0.0,1.0,t)
				lean=PI*0.49*fall
				bob=0
				lift=-0.27*fall
				legs=Vector2.ZERO
				arms=Vector2(0.35*fall,-0.35*fall)
				cape_swing=0
		clip_time=maxf(0,clip_time-dt)
		if clip_time<=0 and not fallen: clip=""
	var torso_basis=Basis.from_euler(Vector3(lean,twist,tilt))
	for i in range(body_parts):
		var part=parts[i]
		if not is_instance_valid(part): continue
		var tr: Transform3D=rest[i]
		var local=tr.origin
		var rotation=0.0
		var pivot=local
		match i:
			3:
				rotation=legs.x
				pivot.y=0.49
			5:
				rotation=legs.y
				pivot.y=0.49
			4:
				rotation=arms.x
				pivot.y=1.05
			6:
				rotation=arms.y
				pivot.y=1.05
		var limb=Basis(Vector3.RIGHT,rotation)
		local=pivot+limb*(local-pivot)
		var center=Vector3(0,0.5,0)
		local=center+torso_basis*(local-center)
		local.y+=bob+lift
		part.transform=Transform3D(torso_basis*limb*tr.basis,local)
		if actor.has_meta("cape") and part==actor.get_meta("cape"):
			part.rotation.x=lean+cape_swing
	var w=actor.get_node_or_null("Weapon")
	if is_instance_valid(w):
		w.position=Vector3(0.46,0.68+bob,0.12)+weapon_offset
		w.rotation=weapon_rot+Vector3(arms.y*0.6,twist,tilt)
	elif actor.has_meta("guard_weapon"):
		var blade=actor.get_meta("guard_weapon")
		if is_instance_valid(blade):
			blade.rotation=weapon_rot+Vector3(arms.y*0.6,0,0)
	if fallen and clip_time<=0:
		actor.queue_free()
		set_process(false)
