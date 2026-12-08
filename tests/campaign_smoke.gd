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
	var town=load("res://main.tscn").instantiate()
	root.add_child(town)
	town.set_physics_process(false)
	town.gold=0
	town.completed=0
	town.infamy=0
	town.upgrades=[0,0,0]
	town.unlocked=[true,false,false,false,false]
	if not check(town.guards.size()==16 and town.citizens.size()==32,"city NPC population"): return
	if not check(town.clear_at(Vector3(0,0,31)) and not town.clear_at(Vector3(-31,0,-29)),"walkable safehouse and solid buildings"): return
	if not check(not town.permitted(Vector3(0,0,-32)),"palace restricted to nobles"): return
	town.equip(4)
	if not check(town.permitted(Vector3(0,0,-32)),"noble disguise grants palace access"): return
	town.start_contract()
	if not check(town.contract_active and is_instance_valid(town.target),"accept first contract"): return
	town.player.position=town.target.position+Vector3(1,0,0)
	town.attack()
	town.attack_cd=0
	town.attack()
	if not check(town.target_down and town.heat>0,"target defeat triggers pursuit"): return
	town.heat=0
	town.run_loot=30
	town.cash_out()
	if not check(town.completed==1 and town.gold==150 and not town.contract_active,"cash out contract and stolen loot"): return
	town.buy(0)
	if not check(town.gold==50 and town.upgrades[0]==1,"purchase equipment upgrade"): return
	town.gold=0
	town.completed=0
	town.load_progress()
	if not check(town.gold==50 and town.completed==1 and town.upgrades[0]==1,"persistent campaign save"): return
	town.start_contract()
	if not check(town.target_name=="The Harbour Master","next campaign contract unlocks"): return
	print("ALL CAMPAIGN TESTS PASSED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(town.SAVE))
	quit(0)
