extends SceneTree

# Screenshots of the level survey (DYWA and DLR-WAT) into test_output/.
# Needs a display (not --headless), e.g.:
#   xvfb-run -s "-screen 0 1600x900x24" godot --path . -s tests/capture_level_survey.gd
var game: Node

func _initialize() -> void:
	call_deferred("run")

func snap(filename: String) -> void:
	game.toast_left = 0.0 # the level-start hint would cover the title
	game._process(0)
	game.hud.queue_redraw()
	game.dywa_form.queue_redraw()
	game.wat_form.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test_output/" + filename + ".png")

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://test_output")
	game = load("res://scripts/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.audio.set_music_enabled(false)
	game.audio.set_sfx_enabled(false)
	game.collection_choice_made = true
	game.voice_choice_made = true
	game.research_enabled = true
	game._begin_shift(3)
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
	game.elapsed_ui += game.TLX_DELAY_S + 0.1
	game._process(0.0)
	await snap("survey_1_dywa_empty")
	game.dywa_form.draw_points([[0.0, 2.6], [0.15, 3.0], [0.3, 3.9], [0.45, 4.4], [0.55, 3.6], [0.7, 3.2], [0.85, 4.6], [1.0, 3.8]])
	game._action("survey_moments")
	game.dywa_form.add_moment(0.3, "up", "Fire and flood calls at the same time")
	game.dywa_form.add_moment(0.55, "down", "Crews came back and the queue cleared")
	game.dywa_form._place_moment(game.dywa_form._to_xy(0.85, game.dywa_form._curve_at(0.85)))
	game.dywa_form.popup_text.text = "Storm hit the north bridge"
	await snap("survey_2_dywa_moments")
	game.dywa_form.close_popup()
	game._action("survey_wat")
	game.wat_form.set_answer("information_acquisition", 140)
	game.wat_form.set_answer("decision_making", 120)
	await snap("survey_3_wat_page1_partly")
	for id in ["knowledge_retrieval", "motor_physical", "temporal_demand", "effort"]: game.wat_form.set_answer(id, 110)
	game._action("survey_next_page")
	game.wat_form.set_answer("frustration", 130)
	await snap("survey_4_wat_page2")
	game._action("survey_back")
	game._action("survey_lang:de")
	await snap("survey_5_wat_page1_deutsch")
	quit(0)
