extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		push_error("TEST FAILURE: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true

func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://medieval_evil.cfg"))
	var town=load("res://main.tscn").instantiate()
	root.add_child(town)
	town.set_physics_process(false)
	if not check(town.guards.size()==16 and town.citizens.size()==32,"city NPC population"): return
	if not check(town.clear_at(Vector3(0,0,31)) and not town.clear_at(Vector3(-31,0,-29)),"walkable HQ and solid buildings"): return
	if not check(town.available_jobs()==[0,1,2],"three starting career branches"): return
	if not check(not town.permitted(Vector3(0,0,-32)),"palace restricted to nobles"): return
	town.equip(4)
	if not check(town.permitted(Vector3(0,0,-32)),"noble disguise grants palace access"): return
	town.start_contract(0)
	town.player.position=town.target.position+Vector3(1,0,0)
	town.attack()
	town.attack_cd=0
	town.attack()
	if not check(town.target_down and town.heat>0,"assassin job triggers pursuit"): return
	town.heat=0
	town.run_loot=30
	town.cash_out()
	if not check(town.jobs_done==[0] and town.gold==150 and town.available_jobs().has(3),"assassin branch unlock and payout"): return
	town.start_contract(1)
	town.player.position=town.target.position
	town.interact()
	if not check(town.target_down,"thief objective interaction"): return
	town.heat=0
	town.cash_out()
	town.start_contract(2)
	town.player.position=town.target.position
	town.interact()
	if not check(town.cargo_picked and not town.target_down,"smuggling pickup stage"): return
	town.player.position=town.target.position
	town.interact()
	if not check(town.target_down,"smuggling delivery stage"): return
	town.heat=0
	town.cash_out()
	town.buy(1)
	if not check(town.weapons_owned.has(1) and town.weapon==1,"dagger purchase and equip"): return
	town.heat=30
	town.special()
	if not check(town.smoke_time>0 and town.heat==5,"dagger vanish ability"): return
	town.heat=0
	town.buy_hq(0)
	if not check(town.hq_owned.has(0),"infirmary construction"): return
	town.load_progress()
	if not check(town.jobs_done==[0,1,2] and town.weapon==1 and town.hq_owned.has(0),"career, weapons and HQ persist"): return
	town.enter_jail(true)
	if not check(town.jailed and town.player.position.x==60,"capture enters playable jail"): return
	town.load_progress()
	if not check(town.jailed,"capture persists on reload"): return
	town.player.position=town.jail_key.position
	town.jail_interact()
	if not check(town.jail_stage==1,"prison gate unlock"): return
	town.player.position=Vector3(60,0,5.3)
	town.jail_interact()
	if not check(not town.jailed and town.heat==30,"prison escape returns to city"): return
	town.jobs_done=[0,3,6,1,4,7]
	if not check(town.available_jobs().has(9),"two mastered branches unlock Crown job"): return
	town.heat=0
	var life=town.life
	town.player.position=Vector3(-18,0,5)
	life.enter_room("tavern",town.player.position,"The Crooked Crown")
	if not check(life.indoor and town.player.position.x==110,"enterable tavern"): return
	life.leave_room()
	if not check(not life.indoor and town.player.position==Vector3(-18,0,5),"interior return"): return
	var old_loot=town.run_loot
	town.player.position=life.caravan.node.position
	if not check(life.rob_caravan() and town.run_loot==old_loot+65,"moving caravan robbery"): return
	town.heat=0
	town.player.position=town.citizens[0].node.position
	life.start_pick()
	life.pick_time=0.33
	life.finish_pick()
	if not check(not life.picking and town.run_loot>old_loot+65,"timed pickpocket reward"): return
	town.stamina=100
	town.player.position=Vector3(-31,0,-24)
	life.traverse()
	if not check(life.leap_time>0,"roof climb begins"): return
	life.move_override(Vector3.ZERO,1.0)
	if not check(not life.roof.is_empty() and town.player.position.y>2,"roof elevation"): return
	life.reset_attempt()
	town.player.position=Vector3(0,0,31)
	town.gold=1000
	life.influence=20
	life.buy_enterprise(0)
	if not check(life.businesses.has(0) and town.gold==760,"rank gated criminal business"): return
	town.load_progress()
	if not check(life.businesses.has(0) and life.influence==20,"business and influence persist"): return
	town.paused_menu=false
	var animator=town.player.get_node_or_null("Motion")
	if not check(is_instance_valid(animator),"player animation controller exists"): return
	var guard_anim=town.guards[0].node.get_node_or_null("Motion")
	if not check(is_instance_valid(guard_anim),"guard animation controller exists"): return
	var civilian_anim=town.citizens[0].node.get_node_or_null("Motion")
	if not check(is_instance_valid(civilian_anim),"civilian animation controller exists"): return
	town.animate_actor(town.player,"swing",0.4,0)
	if not check(animator.clip=="swing" and animator.clip_time>0,"swing animation starts"): return
	animator._process(0.15)
	animator._process(0.04)
	if not check(abs(town.player.get_node("Weapon").rotation.z)>0.1,"swing changes weapon pose"): return
	town.animate_actor(town.player,"dodge",0.3)
	if not check(animator.clip=="dodge","dodge animation interrupts swing"): return
	var mobile=town.mobile_controls
	if not check(is_instance_valid(mobile),"mobile controls initialized"): return
	mobile.enabled=true
	mobile.update_stick(mobile.joystick_center+Vector2(mobile.radius,0))
	if not check(town.movement_input().x>0.9,"mobile joystick feeds movement"): return
	mobile.joystick_id=10
	mobile.release(10)
	if not check(town.movement_input()==Vector2.ZERO,"joystick release stops movement"): return
	mobile.reset()
	print("ALL CAMPAIGN TESTS PASSED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(town.SAVE))
	quit(0)
