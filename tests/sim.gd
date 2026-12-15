extends SceneTree
## Headless gameplay checks. Prints ok / FAIL lines, then "SIM DONE, N failures"; exits 1 on any failure.
## Usage: ./Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tests/sim.gd

var fails := 0
var board: Node2D
var dude: CharacterBody2D


func check(ok: bool, what: String) -> void:
	if ok:
		print("ok   ", what)
	else:
		print("FAIL ", what)
		fails += 1


func _initialize() -> void:
	_run()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func hold(action: String, n: int) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
	await frames(2)


func count_in_root(script_path: String) -> int:
	var n := 0
	for c in root.get_children():
		var s: Script = c.get_script()
		if s and s.resource_path == script_path:
			n += 1
	return n


func spawn(path: String, at: Vector2) -> Node2D:
	var e: Node2D = load(path).instantiate()
	e.position = at
	if "target" in e:
		e.target = dude
	board.add_child(e)
	return e


func _run() -> void:
	board = load("res://level/gameboard.tscn").instantiate()
	root.add_child(board)
	board.get_node("Timer").stop()   # no random spawns getting in the way of the checks
	await frames(5)
	dude = board.get_node("MyDude")
	check(dude != null, "the gameboard loads with the player")

	await _movement()
	await _shooting()
	await _shooty_bot()
	await _boom_bot()
	await _health()
	await _death()

	print("SIM DONE, %d failures" % fails)
	quit(1 if fails > 0 else 0)


func _movement() -> void:
	var start := dude.position
	await hold("ui_right", 20)
	check(dude.position.x > start.x + 20.0, "moving right moves the player right")
	start = dude.position
	await hold("ui_up", 20)
	check(dude.position.y < start.y - 20.0, "moving up moves the player up")


func _shooting() -> void:
	var before := count_in_root("res://projectile/bullet.gd")
	dude.last_shot = 0.0
	Input.action_press("ui_shoot_right")
	await frames(3)
	check(dude.crosshair.visible, "the crosshair shows while aiming")
	Input.action_release("ui_shoot_right")
	await frames(2)
	check(not dude.crosshair.visible, "the crosshair hides when not aiming")
	check(count_in_root("res://projectile/bullet.gd") > before, "aiming fires a bullet")


func _shooty_bot() -> void:
	var bot := spawn("res://enemy/shooty_bot.tscn", dude.position + Vector2(400, 0))
	await frames(3)
	bot.handle_projectile({"damage": 25})
	check(is_instance_valid(bot) and bot.health == 25, "a hit takes 25 off a shooty bot")
	var pickups := count_in_root("res://pickups/health_pickup.gd")
	bot.handle_projectile({"damage": 25})
	await frames(2)
	check(not is_instance_valid(bot), "a second hit destroys it")
	check(count_in_root("res://pickups/health_pickup.gd") == pickups + 1, "it drops a health pickup")


func _boom_bot() -> void:
	dude.health = dude.max_health
	var bot := spawn("res://enemy/boom_bot.tscn", dude.position + Vector2(30, 0))
	await frames(5)
	var explode: Timer = bot.get_node("%ExplodeTimer")
	check(not explode.is_stopped(), "a boom bot next to the player starts its fuse")
	explode.timeout.emit()
	await frames(2)
	check(not is_instance_valid(bot), "it's gone once it explodes")
	check(dude.health < dude.max_health, "the explosion hurts the player")


func _health() -> void:
	dude.health = dude.max_health - 10
	dude.handle_projectile({"damage": -25})
	check(dude.health == dude.max_health, "a health pickup heals, capped at max health")


func _death() -> void:
	dude.handle_projectile({"damage": dude.health})
	check(paused, "the game pauses when the player dies")
	paused = false
