extends SceneTree

# Anja Gampe (19.11): to compare the game's load with the felt load level by
# level, the ratings must exist per level. After every level run (won, lost,
# every try) a player who agreed to the study gets the DYWA workload curve and
# the DLR-WAT, saved next to that run's files. Per her advice the DLR-WAT shows
# no mark until the player clicks, the DYWA has no band and a generic example,
# and moments are described in free text only. The NASA-TLX after Level 6
# still follows, after this survey. A co-op guest still answering is not
# pulled into the next level; its briefing waits until the survey is closed.
# Run: godot --headless --path . -s tests/test_level_survey.gd
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr("FAIL: ", message)

func _initialize() -> void:
	call_deferred("run")

func new_game(test_mode: bool = false):
	var game = load("res://scripts/main.gd").new()
	game.test_mode = test_mode
	root.add_child(game)
	game.set_process(false)
	game.audio.set_music_enabled(false)
	game.audio.set_sfx_enabled(false)
	game.collection_choice_made = true
	game.voice_choice_made = true
	game.research_enabled = true
	return game

func finish_level(game, index: int, won: bool) -> void:
	game._begin_shift(index)
	game._process_events()
	game.entry_popup = ""
	game.sim.elapsed = 330.0
	game.sim.running = false
	game.sim.finished = true
	game.sim.won = won
	game._sync_capture() # ends the level capture, as at the real level end
	show_results(game)

func show_results(game) -> void:
	game.screen = "results"
	game.results_since = -1.0
	game._process(0.0)
	game.elapsed_ui += game.TLX_DELAY_S + 0.1
	game._process(0.0)

func survey_files() -> Array[String]:
	var found: Array[String] = []
	var research := DirAccess.open("user://research")
	if research == null: return found
	for session: String in research.get_directories():
		for name: String in DirAccess.get_files_at("user://research/" + session):
			if name.ends_with("_survey.json"): found.append("user://research/%s/%s" % [session, name])
	return found

func new_files(before: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for path in survey_files():
		if not before.has(path): result.append(path)
	return result

func ints(values: Array) -> Array:
	return values.map(func(v): return int(v))

func read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func click(control: Control, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	control._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at
	control._gui_input(release)

func run() -> void:
	var game = new_game()
	var before := survey_files()

	# ---- Level 1, first try: the survey opens on the results screen
	finish_level(game, 0, true)
	var run_id: String = game.shared_level_run_id
	check(game.screen == "level_survey" and game.survey_step == "dywa", "The level survey opens after Level 1 (screen %s)" % game.screen)
	check(game.dywa_form.visible and not game.wat_form.visible, "Part 1 shows the workload curve")
	game._action("survey_moments")
	check(game.survey_step == "dywa", "No next step before a line is drawn")

	# DYWA: a line must cover the level; drawn with the mouse.
	game.dywa_form.draw_points([[0.1, 2.0], [0.5, 3.0]])
	check(not game.dywa_form.has_curve() and game.dywa_form.status != "", "A line over half the level is not accepted")
	var plot: Rect2 = game.dywa_form.PLOT
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(plot.position.x, plot.get_center().y)
	game.dywa_form._gui_input(press)
	for i in range(1, 41):
		var move := InputEventMouseMotion.new()
		move.position = Vector2(plot.position.x + plot.size.x * i / 40.0, plot.get_center().y - plot.size.y * 0.5 * i / 40.0)
		game.dywa_form._gui_input(move)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(plot.end.x, plot.position.y)
	game.dywa_form._gui_input(release)
	var curve: Array = game.dywa_form.curve
	check(curve.size() == 101 and is_equal_approx(float(curve[0]), 3.0) and is_equal_approx(float(curve[100]), 5.0), "A mouse line from optimal to very high is resampled to 101 points (%s .. %s)" % [curve[0] if not curve.is_empty() else "-", curve[-1] if not curve.is_empty() else "-"])

	# Moments: free text only, required.
	game._action("survey_moments")
	check(game.survey_step == "moments", "Next: mark moments")
	check(not game.dywa_form.add_moment(0.3, "up", "   "), "A moment needs words")
	check(game.dywa_form.add_moment(0.8, "down", "Calls cleared"), "A moment is added")
	check(game.dywa_form.add_moment(0.3, "up", "Two fires at once"), "A second moment is added")
	check(game.dywa_form.moments.size() == 2 and float(game.dywa_form.moments[0].progress) < float(game.dywa_form.moments[1].progress), "Moments sorted along the level")

	# DLR-WAT: nothing preset, no next page until all six are answered.
	game._action("survey_wat")
	check(game.survey_step == "wat1" and game.wat_form.visible and not game.dywa_form.visible, "Part 2 shows the DLR-WAT")
	check(game.wat_form.answered_count(0) == 0 and not game.wat_form.answered_any(), "No scale has a preset mark")
	game._action("survey_next_page")
	check(game.survey_step == "wat1", "No next page before all six are answered")
	click(game.wat_form, Vector2(310, 196)) # middle of the first line = the optimum
	check(int(game.wat_form._values.get("information_acquisition", -1)) == 100, "A click in the middle is the optimum (100)")
	click(game.wat_form, Vector2(24, 196 + 2 * 162)) # left end of the third line
	check(int(game.wat_form._values.get("decision_making", -1)) == 0, "Left end is extreme underload (0)")
	for id in ["knowledge_retrieval", "motor_physical", "temporal_demand", "effort"]: game.wat_form.set_answer(id, 130)
	game._action("survey_lang:de")
	check(game.wat_form.language == "de" and game.wat_form._questions[0].text.contains("Informationsaufnahme"), "German wording on request")
	game._action("survey_next_page")
	check(game.survey_step == "wat2", "Page 2 after all six")
	click(game.wat_form, Vector2(30, 196)) # left of the frustration half line -> its lower end
	check(int(game.wat_form._values.get("frustration", -1)) == 100, "Frustration starts at not frustrated (100)")
	game._action("survey_submit")
	check(game.screen == "level_survey", "No submit before performance is answered")
	click(game.wat_form, Vector2(1200, 196 + 162)) # right of the performance half line -> very good
	check(int(game.wat_form._values.get("performance", -1)) == 100, "Performance up to very good (100)")
	game.wat_form.set_answer("frustration", 150)
	game._action("survey_submit")
	var saved := new_files(before)
	check(saved.size() == 1, "One survey file saved (%d)" % saved.size())
	if saved.size() == 1:
		var record := read(saved[0])
		var expected: String = StudyFiles.level_base(game._my_player_name(), 1, 1) + "_survey.json"
		check(saved[0].ends_with("/" + expected), "Named after the level files (%s)" % saved[0].get_file())
		check(record.get("schema") == "beacon-bay-level-survey-v1" and record.get("level_run_id") == run_id and int(record.get("level_number", 0)) == 1 and int(record.get("level_attempt", 0)) == 1, "Schema, run id, level and try saved")
		check(record.get("skipped") == false and record.get("level_won") == true, "Not skipped, level won")
		var dywa: Dictionary = record.get("dywa", {})
		check((dywa.get("curve", []) as Array).size() == 101 and dywa.get("label_condition") == "text_only" and dywa.get("x_axis") == "start and end of the level only", "DYWA curve and setup saved")
		var moments: Array = dywa.get("moments", [])
		check(moments.size() == 2 and is_equal_approx(float(moments[0].time_s), 99.0) and moments[0].text == "Two fires at once" and moments[0].direction == "up", "Moments saved with level time (%s)" % [moments])
		var scales: Dictionary = record.get("dlr_wat", {}).get("scales", {})
		check(int(scales.information_acquisition.value) == 100 and int(scales.information_acquisition.deviation_from_optimum) == 0, "Optimum saved with deviation 0")
		check(int(scales.decision_making.deviation_from_optimum) == -100 and int(scales.effort.deviation_from_optimum) == 30, "Under- and overload as signed deviation")
		check(int(scales.frustration.value) == 150 and int(scales.frustration.deviation_from_optimum) == 50 and int(scales.performance.deviation_from_optimum) == 0, "One-direction scales saved")
		check(record.get("dlr_wat", {}).get("language") == "de" and record.get("dlr_wat", {}).get("complete") == true, "Language and completeness saved")
		check(int(record.get("level_order", {}).get("order", 0)) == 1 and ints(record.get("level_order", {}).get("level_numbers", [])) == [1, 2, 3, 4, 5, 6], "The level order is saved with the survey (%s)" % [record.get("level_order")])
	check(game.screen == "results", "Back to the results after submitting")
	game._process(0.0)
	game.elapsed_ui += game.TLX_DELAY_S + 0.1
	game._process(0.0)
	check(game.screen == "results", "The same run is not asked twice, and Level 1 gets no NASA-TLX")

	# ---- Level 1, second try: own file; skipping still leaves a record
	before = survey_files()
	finish_level(game, 0, false)
	check(game.screen == "level_survey", "Every try gets the survey")
	game._action("survey_skip")
	saved = new_files(before)
	check(saved.size() == 1 and saved[0].get_file() == StudyFiles.level_base(game._my_player_name(), 1, 2) + "_survey.json", "Second try saved as try-2 (%s)" % [saved])
	if saved.size() == 1:
		var skipped := read(saved[0])
		check(skipped.get("skipped") == true and skipped.get("skipped_at_step") == "dywa" and skipped.get("dywa") == null and skipped.get("dlr_wat") == null, "A skipped survey is marked as skipped")
	check(game.screen == "results", "Skipping returns to the results")

	# ---- Clicking NEXT SHIFT before the survey opened brings the survey first
	before = survey_files()
	game._begin_shift(1)
	game._process_events()
	game.entry_popup = ""
	game.sim.elapsed = 330.0
	game.sim.running = false
	game.sim.finished = true
	game.sim.won = true
	game._sync_capture()
	game.screen = "results"
	game.results_since = -1.0
	game._process(0.0)
	game._action("results_continue")
	check(game.screen == "level_survey" and game.sim.shift_index == 1, "NEXT SHIFT within 2.5 s opens the survey instead of the next level")
	game._action("survey_skip")
	check(game.screen == "results", "Then back to the results")
	game._action("results_continue")
	check(game.screen != "level_survey" and game.sim.shift_index == 2, "The second click goes on to the next level")

	# ---- Level order 6 (L5, L4, L3): after Level 2 comes Level 5, after Level 3 comes Level 6
	game.level_order = 5
	finish_level(game, 1, true)
	game._action("survey_skip")
	game._action("results_continue")
	game._process_events()
	check(game.sim.shift_index == 4, "Order 6 plays Level 5 after Level 2 (index %d)" % game.sim.shift_index)
	var started := {}
	for line: String in FileAccess.get_file_as_string(game.research.get_level_context().log_path).split("\n", false):
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary and str(row.get("event", row.get("type", ""))) == "level_started": started = row
	var metadata: Dictionary = started.get("data", started).get("metadata", {})
	check(int(metadata.get("level_order", {}).get("order", 0)) == 6 and ints(metadata.get("level_order", {}).get("level_numbers", [])) == [1, 2, 5, 4, 3, 6], "The level order is in the level file (%s)" % [metadata.get("level_order")])
	finish_level(game, 2, true)
	game._action("survey_skip")
	game._action("results_continue")
	check(game.sim.shift_index == 5, "Order 6 plays Level 6 after Level 3")
	game.level_order = 0

	# ---- Level 6: the level survey first, then the NASA-TLX
	finish_level(game, 5, true)
	check(game.screen == "level_survey", "Level 6 opens the level survey first")
	game._action("survey_skip")
	game._process(0.0)
	game.elapsed_ui += game.TLX_DELAY_S + 0.1
	game._process(0.0)
	check(game.screen == "tlx", "The NASA-TLX follows after Level 6 (screen %s)" % game.screen)
	game._action("tlx_later")

	# ---- No survey for the practice level or without study consent
	before = survey_files()
	finish_level(game, BeaconCampaign.PRACTICE_INDEX, true)
	check(game.screen == "results", "The practice level has no survey")
	game.research_enabled = false
	finish_level(game, 1, true)
	check(game.screen == "results" and new_files(before).is_empty(), "No survey without study consent")
	game.queue_free()

	# ---- Co-op guest: the host starts the next level during the survey
	var guest = new_game(false)
	guest.network.active = true
	guest.network.hosting = false
	guest.network.dedicated = true
	guest.network.roster = {1: 0}
	var level2 := RescueSimulation.new()
	level2.start_shift(1)
	level2.elapsed = 20.0
	guest._receive_snapshot({"screen": "game", "level_run_id": "level2_run", "simulation": level2.net_snapshot(), "waiting_for_briefings": false, "orders": {}, "speed": 1.0})
	check(guest.capture_run_id == "level2_run", "Guest records Level 2")
	guest.sim.elapsed = 330.0
	guest.sim.running = false
	guest.sim.finished = true
	guest.sim.won = true
	guest._end_level_capture("completed")
	show_results(guest)
	check(guest.screen == "level_survey", "The guest gets the level survey")
	var level3 := RescueSimulation.new()
	level3.start_shift(2)
	var next := {"screen": "game", "level_run_id": "level3_run", "simulation": level3.net_snapshot(), "waiting_for_briefings": true, "orders": {}, "speed": 1.0}
	guest._receive_snapshot(next)
	check(guest.screen == "level_survey" and guest._survey_next_screen == "game", "The next level does not pull the guest out of the survey")
	check(guest.entry_popup == "briefing", "The next level's briefing waits")
	guest.entry_popup = ""
	guest._receive_snapshot(next)
	check(guest.entry_popup == "", "The briefing is set up only once while the survey is open")
	guest.entry_popup = "briefing"
	before = survey_files()
	guest._action("survey_skip")
	check(guest.screen == "game" and guest.entry_popup == "briefing", "After the survey the guest goes to the next level's briefing")
	saved = new_files(before)
	check(saved.size() == 1 and int(read(saved[0]).get("level_number", 0)) == 2 and read(saved[0]).get("level_run_id") == "level2_run", "The guest's survey belongs to Level 2")
	guest.queue_free()

	if failures.is_empty():
		print("PASS: level survey (DYWA + DLR-WAT) after every level run, saved next to the level files; NASA-TLX after Level 6 unchanged; co-op guests finish it before the next level")
		quit(0)
	else:
		print("FAILED: %d" % failures.size())
		quit(1)
