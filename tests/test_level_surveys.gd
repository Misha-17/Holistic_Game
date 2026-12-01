extends SceneTree

# Run: godot --headless --path . -s tests/test_level_surveys.gd
var failures: Array[String] = []

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		printerr("FAIL: ", msg)

func _initialize() -> void:
	call_deferred("run")

func finish_shift(game, shift_idx: int) -> void:
	game._begin_shift(shift_idx)
	game.entry_popup = ""
	game.sim.elapsed = game.sim.duration
	game.sim.running = false
	game.sim.finished = true
	game.sim.won = true
	game.screen = "results"
	game.results_since = -1.0
	game._process(0.0)
	game.elapsed_ui += game.TLX_DELAY_S + 0.1
	game._process(0.0)

func run() -> void:
	var seen := {}
	for g in range(6):
		var seq := StudyCounterbalance.shift_sequence(g)
		check(seq.size() == 6 and seq[0] == 0 and seq[1] == 1 and seq[5] == 5, "Order %d keeps L1-2 first and L6 last" % g)
		var mid := [seq[2], seq[3], seq[4]]
		mid.sort()
		check(mid == [2, 3, 4], "Order %d permutes Levels 3-5" % g)
		seen[str(seq)] = true
	check(seen.size() == 6, "All 6 balanced orders of Levels 3-5 are covered")

	var wat = load("res://scripts/dlr_wat_form.gd").new()
	wat.build()
	check(wat.answered_count() == 0 and not wat.all_answered(), "DLR-WAT starts with no preset slider position")
	var temporal: Dictionary = wat.ITEMS[4]
	var effort: Dictionary = wat.ITEMS[5]
	check(temporal.en.left == "Underload" and temporal.en.mid == "Optimal" and temporal.en.right == "Overload", "EN temporal demand uses Underload/Optimal/Overload")
	check(temporal.de.left == "unterbeansprucht" and temporal.de.right == "überbeansprucht", "DE temporal demand uses unterbeansprucht/überbeansprucht")
	check(effort.de.left == "Zu wenig" and effort.de.right == "Zu viel", "DE effort uses Zu wenig/Zu viel")
	wat.free()

	var game = load("res://scripts/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.audio.set_music_enabled(false)
	game.audio.set_sfx_enabled(false)
	game.collection_choice_made = true
	game.voice_choice_made = true

	finish_shift(game, BeaconCampaign.PRACTICE_INDEX)
	check(game.screen == "results", "Practice Level 0 does not open questionnaires")

	finish_shift(game, 2) # Level 3
	check(game.screen == "dywa" and not game.dywa_form.has_valid_curve(), "Level 3 opens blank DYWA curve")
	game.dywa_form.set_synthetic_stroke([[0.0, 2.5, 0], [0.5, 4.2, 400], [1.0, 3.0, 800]])
	check(game.dywa_form.has_valid_curve(), "Full-width DYWA stroke resamples to 101 points")
	game._action("dywa_events")
	game.dywa_form.add_free_text_event(0.5, "up", "Two calls + bridge flood at once")
	check(game.dywa_form.annotations.size() == 1 and game.dywa_form.annotations[0].categories.is_empty(), "Pilot DYWA stores free-text-only annotation")
	game._action("dywa_done")
	check(game.screen == "wat" and not game.wat_form.all_answered(), "Advances to DLR-WAT with no preset answers")
	for it in game.wat_form.ITEMS: game.wat_form.set_answer(str(it.id), 120 if int(it.max) == 200 else 80)
	game._action("wat_submit")
	check(game.screen == "results", "Submitting Level 3 DLR-WAT returns to results")
	var session: String = game._tlx_session()
	var folder := "user://research/%s" % session
	var found_l3 := false
	for fn in DirAccess.get_files_at(folder):
		if fn.contains("_level-3_questionnaire"):
			var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(fn)))
			found_l3 = rec.schema == "beacon-bay-questionnaire-v1" and rec.dywa.curve.size() == 101 and rec.dlr_wat.items.temporal == 120
	check(found_l3, "Saved Level 3 DYWA + DLR-WAT JSON in session folder")

	finish_shift(game, 5) # Level 6
	game.dywa_form.set_synthetic_stroke([[0.0, 3.0, 0], [1.0, 4.5, 500]])
	game._action("dywa_events")
	game._action("dywa_done")
	for it in game.wat_form.ITEMS: game.wat_form.set_answer(str(it.id), 140 if int(it.max) == 200 else 70)
	game._action("wat_submit")
	check(game.screen == "tlx" and game.tlx_source == "after_last_level", "Level 6 chains DYWA -> DLR-WAT -> NASA-TLX")

	game._stop_capture()
	game.voice.shutdown()
	game.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS: DYWA, DLR-WAT, NASA-TLX chaining and 6-order counterbalancing")
	quit(0 if failures.is_empty() else 1)
