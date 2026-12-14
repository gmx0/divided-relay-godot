extends Node2D

const INK = Color("#111821")
const PANEL = Color("#192631")
const RULE = Color("#3b5364")
const WHITE = Color("#edf5e7")
const MUTE = Color("#adbfca")
const MINT = Color("#88e0ba")
const AMBER = Color("#ffc083")
const RED = Color("#f58b85")
const DEADLINE = 32.0
const NEED = 12.0
const NAMES = ["AMBER", "CYAN"]
const BADGES = ["triangle", "circle"]
const COLORS = [AMBER, Color("#86d9fb")]
var seed_case := 31
var turncoat := 0
var elapsed := 0.0
var charge := 0.0
var auditing := -1.0
var witnessed := false
var command := -1
var bypass := -1.0
var running := false
var outcome := ""
var buttons: Dictionary = {}
var report := ""
var font := ThemeDB.fallback_font

func _ready() -> void:
	make_button("run", "Deploy / resume", 44, 568, 155, toggle)
	make_button("witness", "Witness · 4s", 211, 568, 145, send_witness)
	make_button("amber", "Remove Amber", 368, 568, 145, remove_crew.bind(0))
	make_button("cyan", "Remove Cyan", 525, 568, 145, remove_crew.bind(1))
	make_button("bypass", "Hand crank", 682, 568, 105, hand_crank)
	make_button("retry", "Restart", 799, 568, 117, reset.bind(false))
	make_button("seed", "Swap case", 799, 607, 117, reset.bind(true))
	reset(false)

func make_button(id: String, name_text: String, x: int, y: int, w: int, action: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.text = name_text
	b.position = Vector2(x, y)
	b.size = Vector2(w, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal":Color("#304653"), "hover":Color("#466c77"), "pressed":Color("#1f6357"), "disabled":Color("#202c38")}[state]
		sb.border_color = RULE if state != "hover" else MINT
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_disabled_color", Color("#80909e"))
	b.pressed.connect(action)
	add_child(b)
	buttons[id] = b

func reset(swap: bool) -> void:
	if swap: seed_case = 32 if seed_case == 31 else 31
	turncoat = seed_case - 31
	elapsed = 0.; charge = 0.; auditing = -1.; witnessed = false
	command = -1; bypass = -1.; running = false; outcome = ""; report = ""
	sync_ui()

func toggle() -> void:
	if outcome.is_empty(): running = not running
	sync_ui()

func incident() -> bool:
	return elapsed >= 4.

func send_witness() -> void:
	if incident() and auditing < 0. and not witnessed and command < 0 and bypass < 0. and outcome.is_empty():
		auditing = 4.
	sync_ui()

func remove_crew(crew: int) -> void:
	if incident() and command < 0 and bypass < 0. and outcome.is_empty():
		command = crew
		auditing = -1.
		report = ("Lock confirmed. The other crew is restoring full feed." if crew == turncoat
			else "The missing feed did not return. The remaining crew is still on the line.")
	sync_ui()

func hand_crank() -> void:
	if incident() and bypass < 0. and outcome.is_empty():
		charge = maxf(0., charge - 2.)
		bypass = 3.
		auditing = -1.
		report = "Both feeds closed. Hand crank is taking over."
	sync_ui()

func _process(delta: float) -> void:
	if running: step(delta)

func step(delta: float) -> void:
	if not running or not outcome.is_empty(): return
	var dt := minf(delta, DEADLINE - elapsed)
	elapsed += dt
	if auditing >= 0.:
		auditing -= dt
		if auditing <= 0.:
			auditing = -1.
			witnessed = true
	elif bypass > 0.:
		bypass = maxf(0., bypass - dt)
	else:
		var rate := .24
		if bypass == 0.: rate = .96
		elif command >= 0: rate = .95 if command == turncoat else .03
		charge = minf(NEED, charge + dt * rate)
	if elapsed >= DEADLINE:
		outcome = "CONVOY THROUGH" if charge >= NEED - .001 else "CONVOY STRANDED"
		running = false
	sync_ui()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_SPACE: toggle()
		KEY_W: send_witness()
		KEY_A: remove_crew(0)
		KEY_C: remove_crew(1)
		KEY_B: hand_crank()
		KEY_R: reset(false)
		KEY_TAB: reset(true)
		_: return
	get_viewport().set_input_as_handled()

func sync_ui() -> void:
	buttons.run.text = "Pause" if running else ("Deploy" if elapsed == 0. else "Resume")
	buttons.run.disabled = not outcome.is_empty()
	var can_act := incident() and outcome.is_empty()
	buttons.witness.disabled = not can_act or auditing >= 0. or witnessed or command >= 0 or bypass >= 0.
	buttons.amber.disabled = not can_act or command >= 0 or bypass >= 0.
	buttons.cyan.disabled = buttons.amber.disabled
	buttons.bypass.disabled = not can_act or bypass >= 0.
	queue_redraw()

func text_at(x: float, y: float, message: String, size: int, color: Color = WHITE) -> void:
	draw_string(font, Vector2(x, y), message, HORIZONTAL_ALIGNMENT_LEFT, -1., size, color)

func card(bounds: Rect2) -> void:
	draw_rect(bounds, PANEL)
	draw_rect(bounds, RULE, false)

func bar(origin: Vector2, width: float, ratio: float, tint: Color) -> void:
	draw_rect(Rect2(origin, Vector2(width, 6)), RULE)
	draw_rect(Rect2(origin, Vector2(width * clampf(ratio, 0., 1.), 6)), tint)

func line_of_evidence() -> Array[String]:
	if not incident(): return ["Both crews claim a clean connection.", "Deploy to start the clock. Charge the relay before the convoy arrives."]
	var out: Array[String] = ["Return flow at the junction. Either crew could be responsible."]
	if witnessed:
		out.append("Witness saw a %s badge at the diverter; badge reader confirms the same shape." % BADGES[turncoat])
		out.append("Compare the badge marks on the map, then remove one crew or use the crank.")
	elif auditing >= 0.:
		out.append("Witness crossing: %.1fs remaining. Charging is suspended." % auditing)
	else:
		out.append("Send a witness (4s with no charge), remove one crew now, or use the hand crank.")
	if not report.is_empty(): out.append(report)
	return out

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 650), INK)
	text_at(44, 38, "SIGNAL OFFICE   /   CASE %02d" % seed_case, 15, MINT)
	text_at(44, 86, "DIVIDED RELAY", 45)
	text_at(46, 115, "Two allied crews. One shared line. Keep it live for the convoy.", 19, MUTE)
	text_at(720, 55, "%04.1fs to arrival" % (DEADLINE - elapsed), 24, AMBER)
	bar(Vector2(720, 71), 195, (DEADLINE - elapsed) / DEADLINE, AMBER)
	for i in 2:
		var y := float(165 + 105 * i)
		var start := Vector2(303, y + 34)
		var mid := Vector2(469, y + 34)
		var junction := Vector2(562, 250)
		draw_polyline(PackedVector2Array([start, mid, junction]), RULE, 4., true)
		var live := bypass < 0. and command != i
		if live:
			var phase := fposmod(elapsed / 3. + float(i) * .5, 1.)
			if incident() and i == turncoat and command >= 0: phase = 1. - phase
			draw_circle(start.lerp(mid, phase) if phase < .92 else mid.lerp(junction, (phase - .92)/.08), 6., COLORS[i])
		card(Rect2(44, y, 260, 68))
		text_at(96, y + 26, NAMES[i] + " CREW", 20, COLORS[i])
		text_at(96, y + 50, "Badge: " + BADGES[i] if live else "FEED CLOSED", 15, MUTE)
		var mark := Vector2(69, y + 34)
		if i == 0:
			draw_colored_polygon(PackedVector2Array([mark + Vector2(0,-11),mark + Vector2(11,9),mark + Vector2(-11,9)]), COLORS[i])
		else: draw_circle(mark, 9., COLORS[i])
	draw_line(Vector2(569,250),Vector2(673,250),RULE,5.)
	draw_circle(Vector2(562,250), 25., AMBER if incident() and command < 0 and bypass < 0. else MINT, false, 4.)
	draw_circle(Vector2(562,250), 10., RULE)
	text_at(503, 294, "DIVERTER", 15, MUTE)
	card(Rect2(675, 201, 241, 99))
	text_at(693, 231, "CONVOY RELAY", 20)
	text_at(693, 261, "%.1f / %.0f units charged" % [charge, NEED], 17, MUTE)
	bar(Vector2(693,277), 203, charge / NEED, MINT)
	card(Rect2(44, 379, 872, 164))
	text_at(63, 405, ("ANOMALY · DIVERTER" if incident() else "FIELD LOG") if outcome.is_empty() else outcome, 22, AMBER if incident() else MINT)
	if not outcome.is_empty():
		text_at(63, 446, "The diverter operator wore the %s badge. %s crew controlled it." % [BADGES[turncoat], NAMES[turncoat]], 17)
		text_at(63, 473, "Restart this case or swap to the mirrored assignment.", 17, MUTE)
	else:
		var y := 439
		for line in line_of_evidence():
			text_at(63, y, line, 16, MUTE)
			y += 24
	text_at(44, 632, "SPACE pause   •   W witness   •   A/C remove   •   B crank   •   R restart", 14, MUTE)
