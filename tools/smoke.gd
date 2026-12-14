extends SceneTree
var game
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		push_error(reason)

func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e, true)

func click(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)

func advance(to: float) -> void:
	for i in 2000:
		if game.elapsed >= to or not game.running: return
		game.step(minf(.04, to - game.elapsed))

func run() -> void:
	root.size = Vector2i(960, 650)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	for variant in 2:
		check(game.seed_case == 31 + variant, "Mirrored case must change")
		click(Vector2(100,585))
		advance(4.24)
		check(not game.buttons.witness.disabled and game.line_of_evidence()[0].contains("Either crew"),"Cold start should expose a neutral anomaly and witness action")
		var before: float = game.charge
		click(Vector2(280,585))
		advance(6.2)
		press(KEY_SPACE)
		advance(8.4)
		check(is_equal_approx(game.elapsed,6.2) and is_equal_approx(game.charge,before),"Pause or witness charging cost broke")
		press(KEY_SPACE)
		advance(8.4)
		check(game.witnessed and game.line_of_evidence()[1].contains(game.BADGES[variant]), "Witness must report mirrored badge")
		click(Vector2(440 if variant == 0 else 580,585))
		advance(32.)
		check(game.outcome == "CONVOY THROUGH" and game.command == variant, "Evidence-led route must win")
		click(Vector2(860,625))
	press(KEY_SPACE)
	advance(4.2)
	press(KEY_C)
	press(KEY_A)
	advance(32.)
	check(game.command == 1 and game.outcome == "CONVOY STRANDED","Wrong accusation should stick and lose")
	press(KEY_R)
	check(game.charge==0. and game.elapsed==0. and game.command==-1 and game.outcome.is_empty(), "Restart should clear state")
	press(KEY_SPACE)
	advance(13.8)
	press(KEY_B)
	advance(32.)
	check(game.outcome=="CONVOY THROUGH" and game.bypass==0.,"Delayed manual recovery should win")
	press(KEY_R)
	press(KEY_SPACE)
	advance(32.)
	check(game.outcome=="CONVOY STRANDED","No-action timeout should lose")
	if errors==0: print("DIVIDED RELAY PASSED: cold-start input, both clues and wins, paused witness, wrong accusation, delayed manual recovery, timeout, restart")
	quit(1 if errors else 0)
