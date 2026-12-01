extends Node2D


const INK := Color("102832")
const PANEL := Color("193944")
const PANEL_LIGHT := Color("214956")
const CREAM := Color("f4e9d2")
const MUTED := Color("90afb2")
const TEAL := Color("70d2ba")
const CORAL := Color("f28b71")
const GOLD := Color("efc66e")
const BLUE := Color("83c4e6")
const VIOLET := Color("a3aef5")
const DEPARTMENTS: Array[String] = ["fire","medic","engineer","police"]
const SAVE_PATH := "user://beacon_bay_save.json"
# The game canvas is 1600x900 (16:9, scales exactly to 1920x1080). The layout below is
# 1440 wide, so the whole scene is shifted right to sit in the middle.
const UI_OFFSET_X := 80.0
const KIND_COLOR := {"fire": CORAL, "medic": TEAL, "engineer": GOLD, "police": VIOLET, "medical": TEAL, "flood": BLUE, "power": GOLD}
const KIND_NAME := {"fire": "FIRE CREW", "medic": "MEDIC CREW", "engineer": "ENGINEERS", "police": "POLICE"}
const KIND_SHORT := {"fire":"FIRE","medic":"MED","engineer":"ENG","police":"POL"}

var cv: CanvasItem
var hud: Node2D
var fx = null # JuiceFx (scripts/juice_fx.gd)
var rescued_anchor := Vector2(560, 42)
var results_since := -1.0
var results_stars_played := 0
var sim: RescueSimulation
var town: TownView
var map_clip: Control
var audio: AudioDirector
var research: ResearchLogger
const PLAYER_KEY_PATH := "user://player_key.txt"
var network: NetworkSession
var voice: Node
var capture_run_id := ""
var capture_shift := -1
var capture_session_id := ""
var collection_choice_made := false
# Asked once per play session (until disconnect, leaving to the title or exit),
# not before every level (mid-term report, Table A4).
var voice_choice_made := false
var entry_popup := ""
var briefing_role := "fire"
var shared_level_run_id := ""
var _level_ready_peers: Dictionary = {}
var _waiting_for_briefings := false
var _pending_level_events: Array[Dictionary] = []
var _completed_remote_runs: Dictionary = {}
var _pending_results_snapshot: Dictionary = {}
var _announced_remote_runs: Dictionary = {}
var _pending_transition_snapshot: Dictionary = {}
var map_zoom := 1.5
var minimap_hidden := false
var map_pan := Vector2.ZERO
var map_dragging := false
var _map_press_pending := false
var _map_press_position := Vector2.ZERO
var _map_last_position := Vector2.ZERO
var _map_press_target: Dictionary = {}
var _map_middle_drag := false
var _minimap_drag := false
var _overview_return_zoom := 1.5
var _overview_return_center := Vector2(0.5, 0.5)
var font: Font
var hero: Texture2D
var title_art: Sprite2D
var screen := "title"
var previous_screen := "game"
var settings_tab := "sounds"
var sound_settings: Control
var device_pickers: Control # Settings → Devices dropdowns (22.11)
# NASA-TLX (Andrei, 30.10): asked once after the last level of a play session
# (level 6, won or lost) and available from the title screen, for sessions that
# end early. One survey per session, not per level.
const TLX_LAST_LEVEL_INDEX := 5
const TLX_DELAY_S := 2.5 # let the stars and totals appear first
var tlx_form: Control
var tlx_source := ""
var _tlx_started_ms := 0
var _tlx_offered_key := ""
## 4.11 (Andrei): leaving to the main menu from the results screen first asks
## whether to fill in the NASA-TLX, so a session that ends before Level 6 still
## gets a survey. leave_prompt shows the question; _leaving_after_tlx is set
## while the survey is open on the way out (the player then ignores the next
## level a co-op host starts, and leaves once the survey is done or skipped).
var leave_prompt := false
## Study consent (4.11): asked on the first screen at launch. The answer holds
## until the game is closed (it replaces the old per-session question at the
## first level). study_info_mode: "launch" (must answer) or "view" (re-read).
var study_consent_answered := false
var study_consent_agreed := false
var study_info_mode := "launch"
var _study_return := "title"
var _consent_logged_session := ""
## Withdrawal after playing (4.11): WITHDRAW MY DATA on the results screen and
## in Settings > Research deletes this player's recordings of the session.
var withdraw_prompt := false
var _withdrawn_session := ""
## 9.11: a player who drops out of a co-op room and rejoins it continues the
## same session folder (within RESUME_SECONDS) instead of starting a new one.
const RESUME_SECONDS := 15 * 60
var _resume_session := {}
var _capture_room := "" # the joined room's address while a co-op session is recorded
var _session_had_collection := false
var _leaving_after_tlx := false
var _tlx_submitted_session := ""
## Level survey (1.12, after Anja Gampe's feedback of 19.11): DYWA and DLR-WAT
## after every level, so the felt workload can be compared with the game's
## load level by level. Asked after every non-practice level run (won, lost and
## every try) when the player agreed to the study; skippable. The NASA-TLX
## after the last level stays as it is and comes after this survey.
const LEVEL_SURVEY_ENABLED := true
var dywa_form: Control
var wat_form: Control
var survey_step := "" # "dywa", "moments", "wat1", "wat2"
var survey_language := "en"
var _survey: Dictionary = {} # the level run being rated
var _survey_offered_run := ""
var _survey_started_ms := 0
var _survey_wat_started_ms := 0
## Co-op guest: the screen the host moved on to while this player filled in the
## survey ("game" when the next level's briefing began). Applied on closing.
var _survey_next_screen := ""
## Level order (Anja Gampe, 19.11): Levels 3-5 in one of their 6 orders, fully
## balanced (each order once in every 6 groups); Levels 1-2 first, Level 6 last.
## Set by whoever starts the levels (solo player, host or session leader) in
## the lobby or in Settings > Research. Kept between launches and written into
## every level's study files and level survey (teammates' files carry null).
var level_order := 0
var last_capture_session_id := ""
var selected := -1
var selected_unit := -1
var role_filter := ""
var focused_unit := -1
var focused_unit_left := 0.0
var tactical_map: Node2D
var action_feedback := ""
var action_feedback_left := 0.0
var buttons: Array[Dictionary] = []
var elapsed_ui := 0.0
var refresh := 0.0
var net_timer := 0.0
var _route_cache: Array = []
var _route_cache_target := -1
var _route_cache_until := 0
var _route_cache_sim: RefCounted
var save_timer := 0.0
var unlocked := 0
var best_scores: Dictionary = {}
var total_rescued := 0
var toast_text := ""
var toast_left := 0.0
var ticker := "All stations ready. Let's look after each other."
var music_enabled := true
var sfx_enabled := true
var reduced_motion := false
var research_enabled := false

var show_help := false
var result_saved := false
var hovered_button := ""
var ip_input: LineEdit
var name_input: LineEdit
var rating := 5

var orders: Dictionary = {}
var particles: Array[Dictionary] = []
var test_mode := false
var result_rating_sent := false
var event_actor := 0 # 0 denotes the simulation; player commands supply their actual peer ID.
var has_resume := false
var guest_progress: Dictionary = {}
var field_focus: Node2D
var map_overlay: Node2D
var focus_open := false
var focus_hold_id := -1
var focus_hold_left := 0.0
var urgency_cooldown := 0.0
var _tick_left := 0.0
# Networking smoothness (guests only): dispatches shown before the host confirms them.
var predicted_dispatches: Array[Dictionary] = []
var host_speed := 1.0
# Newest pointer target under the local mouse, for the 60 Hz sample stream.
var _last_pointer_target: Dictionary = {}
var dedicated_server := false
var _dedicated_shift_started := false
var show_perf := false
# Co-op: the level the host (or the first player on a dedicated server) picked in the lobby.
var lobby_level := 6 # Level 0 practice; campaign indices stay compatible with saved games.
var _snapshot_gap_ms := 0.0
var _last_snapshot_ms := -1
var pressure_display := 0.0
var tutorial_active := false
var tutorial_completed := false
var tutorial_seen := false
var tutorial: TutorialDirector
var tutorial_overlay: TutorialOverlay
var _tutorial_campaign_sim: RescueSimulation
var _tutorial_saved_ui: Dictionary = {}
var _tutorial_auto_start := false
var _tutorial_last_stage := -1
# Game screen layout (main.gd local coordinates; the visible window spans x -80..1520).
const VIEW := Rect2(-80, 0, 1600, 900)
const MAP_SCALE := 1.5
const MAP_ORIGIN := Vector2.ZERO
const MAP_PIXELS := BeaconCampaign.MAP_SIZE * MAP_SCALE
# The map fills the whole screen; the top bar and crew cards float over it
# (playtest 15.10). Markers are kept out from under them by the occlusions.
const MAP_VIEW := Rect2(-80, 0, 1600, 900)
# Smaller minimap, only in the drag view (the whole-town view needs none).
const MINIMAP_RECT := Rect2(1328, 692, 182, 102)
const MINIMAP_PANEL := Rect2(1322, 670, 194, 130)
const MINIMAP_HIDE := Rect2(1452, 673, 58, 18)
const MINIMAP_SHOW := Rect2(1408, 794, 104, 30)
const DRAG_THRESHOLD := 6.0
const CREW_BAR := Rect2(-72, 836, 1584, 58)
const UNIT_CONTROL_RECT := Rect2(440, 758, 620, 68)
const FOCUS_RECT := Rect2(-64, 612, 464, 210)
const SURGE_RECT := Rect2(598, 158, 478, 51)

# Everything main.gd draws (HUD, menus, toasts) goes on this layer, above the map.
class HudLayer extends Node2D:
	var game: Node2D
	func _draw() -> void:
		game._draw_all(self)

class MapOverlay extends Node2D:
	var game: Node2D
	func _draw() -> void:
		game._draw_map_overlay(self)

func _session_screen() -> bool:
	return screen in ["game", "pause", "help"] or (screen == "settings" and previous_screen in ["game", "pause", "help"])

func _simulation_active() -> bool:
	if _waiting_for_briefings or not entry_popup.is_empty(): return false
	return screen == "game" or (network != null and network.active and _session_screen() and sim.running)

func _map_rect() -> Rect2:
	return Rect2(MAP_ORIGIN + map_pan, TownView.MAP_SIZE * map_zoom)

func _fit_map_zoom() -> float:
	return minf(MAP_VIEW.size.x / TownView.MAP_SIZE.x, MAP_VIEW.size.y / TownView.MAP_SIZE.y)

func _is_map_overview() -> bool:
	return absf(map_zoom - _fit_map_zoom()) < .01

func _explore_min_zoom() -> float:
	# Exploration always has room to move along both axes. Whole-map fit is
	# selected explicitly with the overview button or wheel down.
	return maxf(1.0, maxf(MAP_VIEW.size.x / TownView.MAP_SIZE.x, MAP_VIEW.size.y / TownView.MAP_SIZE.y) * 1.15)

func _map_world_at(point: Vector2) -> Vector2:
	return ((point - _map_rect().position) / _map_rect().size).clamp(Vector2.ZERO, Vector2.ONE)

# Two views only (playtest 15.10): the whole town, and one drag-around view at
# this zoom (the old "most zoomed out" level). Zooming in further showed no
# extra detail and players got lost, so +/- buttons and free zoom are gone.
func _drag_zoom() -> float:
	# 5% closer than the old most-zoomed-out level (playtest 15.10).
	return _explore_min_zoom() * 1.05

# 4.11 (Andrei): only the whole-town view is left. There is no zoom (wheel,
# button) and no panning; these stay as no-ops for old callers and saves.
func _explore_map_at(_normalized: Vector2, _anchor: Vector2 = MAP_VIEW.get_center()) -> void:
	_show_whole_town()

func _show_whole_town() -> void:
	_reset_map_gesture()
	map_zoom = _fit_map_zoom()
	_center_map(Vector2(.5, .5))

func _reset_exploration_camera() -> void:
	_reset_map_gesture()
	map_zoom = _drag_zoom()
	_overview_return_zoom = _drag_zoom()
	# Begin around the main stations so the first view contains useful crews,
	# even when the world expands with new districts beyond the town center.
	var stations: Dictionary = {}
	var center := Vector2.ZERO
	for unit: Dictionary in sim.units:
		if not stations.has(unit.kind):
			stations[unit.kind] = true
			center += Vector2(unit.home)
	_overview_return_center = center / stations.size() if not stations.is_empty() else Vector2(.5, .5)
	# The whole town, the only view (4.11). A card left open is closed.
	selected = -1
	focus_hold_left = 0
	_show_whole_town()

func _map_center() -> Vector2:
	return (MAP_VIEW.get_center() - _map_rect().position) / _map_rect().size

func _center_map(normalized: Vector2) -> void:
	map_pan = MAP_VIEW.get_center() - normalized.clamp(Vector2.ZERO, Vector2.ONE) * TownView.MAP_SIZE * map_zoom - MAP_ORIGIN
	_apply_map_layout()

func _apply_map_layout() -> void:
	map_zoom = _fit_map_zoom() # whole town only (4.11); a smaller map is centred, so panning has no effect
	var size := TownView.MAP_SIZE * map_zoom
	var origin := MAP_ORIGIN + map_pan
	for axis in range(2):
		if size[axis] <= MAP_VIEW.size[axis]:
			origin[axis] = MAP_VIEW.position[axis] + (MAP_VIEW.size[axis] - size[axis]) * 0.5
		else:
			origin[axis] = clampf(origin[axis], MAP_VIEW.end[axis] - size[axis], MAP_VIEW.position[axis])
	map_pan = (origin - MAP_ORIGIN).round()
	town.position = origin.round() - map_clip.position
	town.scale = Vector2.ONE * map_zoom
	tactical_map.map_rect = _map_rect()
	tactical_map.clear_hover()

# The wheel switches between the two views: up = into the drag view at the
# cursor, down = back to the whole town.
# The wheel no longer zooms (4.11): only the whole-town view exists.
func _zoom_map(_direction: float, _around: Vector2) -> void:
	pass

func _toggle_overview() -> void:
	_show_whole_town()

func _reset_map_gesture() -> void:
	# Only a drag changes the cursor. _update_visibility() calls this every frame
	# on menu screens, so forcing ARROW here made the button hand cursor flicker
	# back to an arrow after every mouse move (Andrei, 30.10).
	var was_dragging: bool = map_dragging or _map_middle_drag or _minimap_drag
	_map_press_pending = false
	_map_middle_drag = false
	_minimap_drag = false
	map_dragging = false
	_map_press_target.clear()
	if was_dragging or Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _map_input_blocked(point: Vector2) -> bool:
	return not MAP_VIEW.has_point(point) or _hud_rect().has_point(point) or CREW_BAR.has_point(point) or _map_occluded(point)

func _handle_map_pointer(event: InputEventMouse, over_button: bool) -> bool:
	var point: Vector2 = event.position - global_position
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed:
				var consumed: bool = _map_press_pending or _minimap_drag
				var activate: bool = _map_press_pending and not map_dragging and point.distance_to(_map_press_position) < DRAG_THRESHOLD and not over_button and not _map_input_blocked(point)
				var target := _map_press_target.duplicate()
				_reset_map_gesture()
				if activate:
					# Inspecting or dispatching never changes the player's view.
					tactical_map.activate_target(target)
				return consumed
			if MINIMAP_RECT.has_point(point) and _minimap_shown():
				_reset_map_gesture()
				_minimap_drag = true
				var destination := (point - MINIMAP_RECT.position) / MINIMAP_RECT.size
				_center_map(destination)
				return true
			if not over_button and not _map_input_blocked(point):
				_map_press_pending = true
				map_dragging = false
				_map_press_position = point
				_map_last_position = point
				_map_press_target = tactical_map.pointer_target(event.position)
				# Crews and stations are picked on press (playtest 15.10): if the
				# mouse moves and it turns into a drag, the crew is still selected.
				if str(_map_press_target.get("type", "")) in ["unit", "base"]:
					tactical_map.activate_target(_map_press_target)
					_map_press_target.clear()
				return true
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			if not event.pressed:
				var consumed: bool = _map_middle_drag
				_reset_map_gesture()
				return consumed
			# No middle-button panning and no wheel zoom any more (4.11).
	elif event is InputEventMouseMotion:
		if _minimap_drag:
			_center_map((point - MINIMAP_RECT.position) / MINIMAP_RECT.size)
			return true
		if _map_press_pending or _map_middle_drag:
			if not map_dragging and point.distance_to(_map_press_position) >= DRAG_THRESHOLD:
				map_dragging = true
				tactical_map.clear_hover()
			# Moving the mouse while pressed still cancels the click (so sweeping
			# across a crew never dispatches it), but the map does not move (4.11).
			_map_last_position = point
			return true
	return false

func _draw_map_tools() -> void:
	_draw_minimap()

func _minimap_shown() -> bool:
	return screen == "game" and not minimap_hidden and not _is_map_overview()

func _draw_minimap() -> void:
	if _is_map_overview(): return
	if minimap_hidden:
		_button("minimap_toggle", "MINIMAP  M", MINIMAP_SHOW, Color(INK, .8), CREAM, 11)
		return
	_panel(MINIMAP_PANEL, Color(INK, .9), Color(CREAM, .24))
	_text("BEACON BAY", MINIMAP_PANEL.position + Vector2(8, 16), 10, CREAM)
	_button("minimap_toggle", "HIDE  M", MINIMAP_HIDE, Color(PANEL, .9), MUTED, 9)
	cv.draw_rect(MINIMAP_RECT, Color("315553"))
	for x: float in RescueSimulation.ROAD_X:
		cv.draw_line(MINIMAP_RECT.position + Vector2(x * MINIMAP_RECT.size.x, 0), MINIMAP_RECT.position + Vector2(x * MINIMAP_RECT.size.x, MINIMAP_RECT.size.y), Color("7a9290"), 1)
	for y: float in RescueSimulation.ROAD_Y:
		cv.draw_line(MINIMAP_RECT.position + Vector2(0, y * MINIMAP_RECT.size.y), MINIMAP_RECT.position + Vector2(MINIMAP_RECT.size.x, y * MINIMAP_RECT.size.y), Color("7a9290"), 1)
	for site: Dictionary in BeaconCampaign.locations():
		cv.draw_rect(Rect2(MINIMAP_RECT.position + site.pos * MINIMAP_RECT.size - Vector2(1, 1), Vector2(3, 3)), Color("a5b29a"))
	var level_layout: Dictionary = BeaconCampaign.layout(sim.shift_index)
	for water: Rect2 in level_layout.get("water", []):
		cv.draw_rect(Rect2(MINIMAP_RECT.position + water.position / BeaconCampaign.MAP_SIZE * MINIMAP_RECT.size, water.size / BeaconCampaign.MAP_SIZE * MINIMAP_RECT.size), Color("4f8f98"))
	for piece: Array in level_layout.get("blocked", []):
		var a := Vector2(RescueSimulation.ROAD_X[int(piece[1])], RescueSimulation.ROAD_Y[int(piece[2])])
		var b: Vector2 = Vector2(RescueSimulation.ROAD_X[int(piece[1]) + 1], a.y) if bool(piece[0]) else Vector2(a.x, RescueSimulation.ROAD_Y[int(piece[2]) + 1])
		cv.draw_line(MINIMAP_RECT.position + a.lerp(b, 0.15) * MINIMAP_RECT.size, MINIMAP_RECT.position + a.lerp(b, 0.85) * MINIMAP_RECT.size, Color("d9b878"), 4)
	# Blackouts and storms: tinted districts; upcoming ones blink.
	for event: Dictionary in sim.active_road_events():
		if not bool(event.get("hazard", false)): continue
		var zone := Rect2(MINIMAP_RECT.position + Vector2(event.position) * MINIMAP_RECT.size, Vector2(event.size) * MINIMAP_RECT.size)
		cv.draw_rect(zone, Color(0.02, 0.03, 0.12, 0.55) if str(event.type) == "blackout" else Color(HAZARD_TINT.get(str(event.type), GOLD), 0.35))
		if str(event.type) == "blackout" and event.has("target"):
			cv.draw_rect(Rect2(MINIMAP_RECT.position + Vector2(event.target) * MINIMAP_RECT.size - Vector2(3, 3), Vector2(6, 6)), GOLD)
	if int(elapsed_ui * 4.0) % 2 == 0 or reduced_motion:
		for item: Dictionary in sim.upcoming_hazards():
			var zone := Rect2(MINIMAP_RECT.position + Vector2(item.position) * MINIMAP_RECT.size, Vector2(item.size) * MINIMAP_RECT.size)
			cv.draw_rect(zone.grow(1), HAZARD_TINT.get(str(item.type), GOLD), false, 2)
	if level_layout.has("river"):
		var river: Rect2 = level_layout.river
		for column: int in level_layout.bridges:
			var bx: float = MINIMAP_RECT.position.x + RescueSimulation.ROAD_X[column] * MINIMAP_RECT.size.x
			cv.draw_rect(Rect2(bx - 1.5, MINIMAP_RECT.position.y + river.position.y / BeaconCampaign.MAP_SIZE.y * MINIMAP_RECT.size.y, 3, river.size.y / BeaconCampaign.MAP_SIZE.y * MINIMAP_RECT.size.y), Color("c9d2c8"))
		for flood: Dictionary in sim.flooded_bridges():
			cv.draw_rect(Rect2(MINIMAP_RECT.position + Vector2(flood.position) * MINIMAP_RECT.size, Vector2(flood.size) * MINIMAP_RECT.size).grow(1.5), Color("9fd3ff"))
	# Closed roads show as red bars so they're findable when off screen.
	for road: Dictionary in sim.active_road_events():
		if bool(road.get("hazard", false)): continue
		var area := Rect2(MINIMAP_RECT.position + Vector2(road.position) * MINIMAP_RECT.size, Vector2(road.size) * MINIMAP_RECT.size)
		cv.draw_rect(area.grow(1.5), Color("ff6b57"))
		cv.draw_rect(Rect2(area.get_center() - Vector2(2, 2), Vector2(4, 4)), KIND_COLOR.get(road.clear_kind, CREAM))
	for unit: Dictionary in sim.units:
		cv.draw_rect(Rect2(MINIMAP_RECT.position + unit.pos * MINIMAP_RECT.size - Vector2(2, 2), Vector2(4, 4)), KIND_COLOR.get(unit.kind, CREAM))
	for call: Dictionary in sim.incidents:
		if call.get("status", "") not in ["active", "working"]: continue
		var point: Vector2 = MINIMAP_RECT.position + call.pos * MINIMAP_RECT.size
		cv.draw_circle(point, 4, INK)
		cv.draw_circle(point, 3, GOLD if int(call.id) == selected else CORAL)
	var visible_world := Rect2((MAP_VIEW.position - _map_rect().position) / _map_rect().size, MAP_VIEW.size / _map_rect().size).intersection(Rect2(Vector2.ZERO, Vector2.ONE))
	var frame := Rect2(MINIMAP_RECT.position + visible_world.position * MINIMAP_RECT.size, visible_world.size * MINIMAP_RECT.size)
	cv.draw_rect(frame, Color(CREAM, .08))
	cv.draw_rect(frame, CREAM, false, 2)

func _draw_capture_status() -> void:
	if voice == null: return
	var rows: Array[String] = []
	rows.append("Voice chat enabled" if voice.mic_enabled else "Voice chat disabled")
	if voice.recording_active: rows.append("● VOICE REC")
	if research.enabled: rows.append("● MOUSE REC")
	if network.has_method("voice_recording_peers"):
		var peers: Array = network.voice_recording_peers()
		if not peers.is_empty(): rows.append("TEAM REC")
	if rows.is_empty():
		_button("game_settings", "AUDIO", Rect2(1415, 18, 84, 34), PANEL, MUTED, 12)
	else:
		_button("game_settings", "", Rect2(1350, 14, 150, rows.size() * 22 + 16), PANEL, TEAL)
		for i in range(rows.size()):
			_text(rows[i], Vector2(1364, 36 + i * 22), 12, CORAL if "REC" in rows[i] else TEAL)

func _sync_capture() -> void:
	if dedicated_server or voice == null: return
	# A guest's predicted clock can finish before the authoritative terminal
	# events arrive. Keep its log open until those reliable events are received.
	var guest_level_open := network.active and not network.hosting and not capture_run_id.is_empty()
	var active := not tutorial_active and _session_screen() and ((sim.running and not sim.finished) or guest_level_open)
	if not active:
		if capture_run_id != "": _end_level_capture("completed" if sim.finished else "left_level")
		return
	if capture_run_id == "" or capture_shift != sim.shift_index:
		_end_level_capture("changed_level")
		capture_shift = sim.shift_index
		capture_run_id = shared_level_run_id if not shared_level_run_id.is_empty() else _new_capture_id("level%d" % BeaconCampaign.level_number(sim.shift_index))
	if capture_session_id.is_empty():
		# 9.11: a readable folder per session, "2026-11-07_19-30_Andrei".
		var file_label := StudyFiles.label(_my_player_name())
		capture_session_id = _resumable_session(file_label)
		if capture_session_id.is_empty(): capture_session_id = StudyFiles.new_session_name(file_label)
		_resume_session = {}
		_capture_room = network._join_address if network.active and not network.hosting else ""
		research.file_label = file_label
		voice.file_label = file_label
		_session_had_collection = false
		_remember_session(capture_session_id)
	var context := _capture_context()
	voice.set_research_context(context)
	voice.set_capture_active(entry_popup.is_empty() and not _waiting_for_briefings)
	voice.set_session_time(sim.elapsed)
	voice.start(capture_session_id)
	if research_enabled and not research.enabled:
		research.set_clock(sim.elapsed, sim.shift_index)
		research.begin_session(capture_session_id, {"peer_id": multiplayer.get_unique_id(), "departments": network.departments_for(), "build": "0.9.4", "map_pixels": TownView.MAP_SIZE,
				"player_key": _my_player_key(), "co_op": network.active})
		research.begin_level(sim.shift_index, context, capture_run_id)
		research.observe_state(sim.net_snapshot())
		if sim.has_method("chaos_context"): research.log_event("chaos_state_at_capture_start", sim.chaos_context())
	research.set_clock(sim.elapsed, sim.shift_index)
	if research.enabled or voice.recording_active: _session_had_collection = true
	if research.enabled and study_consent_answered and _consent_logged_session != capture_session_id:
		_consent_logged_session = capture_session_id
		research.log_event("study_consent", {"agreed": study_consent_agreed, "source": "launch_screen",
			"text_version": StudyInfo.TEXT_VERSION, "placeholder_text": StudyInfo.IS_PLACEHOLDER})
	if research.enabled:
		research.begin_level(sim.shift_index, context, capture_run_id)
		research.update_context({"screen": screen, "selected_incident_id": selected, "selected_unit_id": selected_unit, "departments": network.departments_for()})

# Window and screen facts for research "display" rows and the study PC check.
func _display_info() -> Dictionary:
	var root_window: Window = get_tree().root
	var mode := DisplayServer.window_get_mode()
	var screen := DisplayServer.window_get_current_screen()
	return {"window_size": DisplayServer.window_get_size(), "viewport_size": get_viewport().get_visible_rect().size,
		"design_size": Vector2(1600, 900), "content_scale_factor": root_window.content_scale_factor,
		"stretch_mode": root_window.content_scale_mode, "stretch_aspect": root_window.content_scale_aspect,
		"window_mode": {DisplayServer.WINDOW_MODE_WINDOWED: "windowed", DisplayServer.WINDOW_MODE_MINIMIZED: "minimized", DisplayServer.WINDOW_MODE_MAXIMIZED: "maximized", DisplayServer.WINDOW_MODE_FULLSCREEN: "fullscreen", DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN: "exclusive_fullscreen"}.get(mode, str(mode)),
		"screen_size": DisplayServer.screen_get_size(screen), "screen_scale": DisplayServer.screen_get_scale(screen),
		"screen_dpi": DisplayServer.screen_get_dpi(screen), "refresh_rate_hz": DisplayServer.screen_get_refresh_rate(screen),
		"vsync_mode": DisplayServer.window_get_vsync_mode(), "fps_engine": Engine.get_frames_per_second(),
		"max_fps": Engine.max_fps, "embedded_in_editor": Engine.is_embedded_in_editor(),
		"os": OS.get_name(), "renderer": RenderingServer.get_video_adapter_name()}

# Newest game state for the 60 Hz sample stream (research_sampler.gd). Runs
# once per frame while a level is recorded; the sampler thread repeats it in
# every sample until the next frame publishes a newer one.
func _sample_state() -> Dictionary:
	var guest := network.active and not network.hosting
	var hover_type := str(_last_pointer_target.get("type", ""))
	var hover_id := int(_last_pointer_target.get("id", -1))
	var ui_button := str(_last_pointer_target.get("ui_button", ""))
	if hover_type.is_empty() and not ui_button.is_empty():
		var parts := ui_button.split(":", true, 1)
		hover_type = "ui:" + parts[0]
		hover_id = parts[1].to_int() if parts.size() > 1 and parts[1].is_valid_int() else -1
	return {"level_elapsed_s": sim.elapsed,
		"clock_running": _simulation_active() and sim.running and not sim.finished and not tutorial_active,
		"clock_rate": host_speed if guest else 1.0,
		"screen": screen if entry_popup.is_empty() and not _waiting_for_briefings else "entry",
		"selected_incident_id": selected, "selected_unit_id": selected_unit,
		"hover_type": hover_type, "hover_id": hover_id,
		"task_load": BeaconTaskLoad.compute(sim, network.departments_for())}

# ---------------------------------------------------------------- STUDY PC CHECK
# Settings > Research > CHECK THIS STUDY PC (Andrei, 30.10: "validate the
# frame-rate and viewport corrections on every study PC"). Measures the frame
# rate for PC_CHECK_SECONDS, reads the window and scaling, and listens to the
# microphone, then saves research/pc_checks/pc_check_<unix_ms>.json.
const PC_CHECK_SECONDS := 5.0
const PC_CHECK_MIN_WINDOW := Vector2i(1280, 720)
var pc_check: Dictionary = {}
var _pc_check_started_ms := 0
var _pc_check_active := false
var _pc_check_start_frame := 0
var _pc_check_frame_max_ms := 0.0
var _pc_check_mic := false

func _start_pc_check() -> void:
	settings_tab = "pc_check"
	pc_check = {}
	_pc_check_started_ms = Time.get_ticks_msec()
	_pc_check_active = true
	_pc_check_start_frame = Engine.get_process_frames()
	_pc_check_frame_max_ms = 0.0
	_pc_check_mic = voice.mic_enabled
	if _pc_check_mic: voice.begin_mic_check()
	_update_visibility()

func _pc_check_running() -> bool:
	return _pc_check_active and pc_check.is_empty()

func _tick_pc_check(delta: float) -> void:
	var on_page := screen == "settings" and settings_tab == "pc_check"
	if not on_page:
		_pc_check_active = false
		if _pc_check_mic:
			_pc_check_mic = false
			voice.end_mic_check()
		return
	if not _pc_check_running(): return
	_pc_check_frame_max_ms = maxf(_pc_check_frame_max_ms, delta * 1000.0)
	var seconds := (Time.get_ticks_msec() - _pc_check_started_ms) / 1000.0
	if seconds >= PC_CHECK_SECONDS: _finish_pc_check(seconds)

func _finish_pc_check(seconds: float) -> void:
	_pc_check_active = false
	var info := _display_info()
	var frames := Engine.get_process_frames() - _pc_check_start_frame
	var fps := frames / maxf(0.001, seconds)
	var refresh := float(info.refresh_rate_hz)
	if is_nan(refresh) or refresh < 1.0: refresh = 0.0 # unknown (some drivers, remote desktop)
	# Target: 55 fps, or the screen's refresh rate if that is lower (vsync caps it).
	var target := minf(55.0, refresh * 0.92) if refresh > 0.0 else 55.0
	var window: Vector2i = info.window_size
	var viewport: Vector2 = info.viewport_size
	var mic: Dictionary = voice.mic_check_result() if _pc_check_mic else {"verdict": "microphone_off"}
	var lines: Array = []
	lines.append(_pc_line("window", "Game window", "%d x %d  %s" % [window.x, window.y, str(info.window_mode)],
		"fail" if bool(info.embedded_in_editor) else ("pass" if window.x >= PC_CHECK_MIN_WINDOW.x and window.y >= PC_CHECK_MIN_WINDOW.y else "warn"),
		"Running inside the Godot editor's Game tab: use the exported game." if bool(info.embedded_in_editor) else ("" if window.x >= PC_CHECK_MIN_WINDOW.x else "Window is small: press F11 for fullscreen.")))
	var scaled_ok: bool = int(info.stretch_mode) != Window.CONTENT_SCALE_MODE_DISABLED and absf(viewport.x / viewport.y - 16.0 / 9.0) < 0.15
	lines.append(_pc_line("scaling", "Scaling", "%d x %d game area  (screen %s, scale %.2f)" % [roundi(viewport.x), roundi(viewport.y), _size_text(info.screen_size), float(info.screen_scale)],
		"pass" if scaled_ok else "warn", "" if scaled_ok else "The game area is not 16:9; parts of the map may be cut off."))
	lines.append(_pc_line("frame_rate", "Frame rate", "%.0f fps  (slowest frame %.0f ms, screen %s)" % [fps, _pc_check_frame_max_ms, ("%.0f Hz" % refresh) if refresh > 0.0 else "? Hz"],
		"pass" if fps >= target else ("warn" if fps >= 30.0 else "fail"), "" if fps >= target else "Close other programs or plug in the laptop, then run the check again."))
	var verdict := str(mic.get("verdict", "microphone_off"))
	var mic_text: String = {"good": "Speech level good (%.0f dB)" % float(mic.get("speech_level_db", 0)), "too_quiet": "Too quiet (%.0f dB)" % float(mic.get("speech_level_db", 0)),
		"too_loud": "Clipping: too loud", "no_signal": "No sound from the microphone", "waiting": "Not enough speech heard", "microphone_off": "Voice chat is off"}.get(verdict, verdict)
	var mic_fix: String = {"too_quiet": "Raise the microphone level in Windows sound settings or move it closer.", "too_loud": "Lower the microphone level in Windows sound settings.",
		"no_signal": "Check the headset is plugged in and selected as the Windows input.", "waiting": "Speak a full sentence during the check.", "microphone_off": "Turn on Voice chat (Sounds) to test the microphone."}.get(verdict, "")
	lines.append(_pc_line("microphone", "Microphone", mic_text, "pass" if verdict == "good" else ("fail" if verdict in ["no_signal", "too_loud"] else "warn"), mic_fix))
	lines.append(_pc_line("recording", "Gameplay recording", "On" if research_enabled else "Off", "pass" if research_enabled else "warn", "" if research_enabled else "Turn on Record gameplay & mouse in Research."))
	var overall := "pass"
	for line: Dictionary in lines:
		if line.status == "fail": overall = "fail"
		elif line.status == "warn" and overall == "pass": overall = "warn"
	pc_check = {"schema": "beacon-bay-pc-check-v1", "overall": overall, "lines": lines, "fps_measured": snappedf(fps, 0.1),
		"frame_time_ms_max": snappedf(_pc_check_frame_max_ms, 0.1), "seconds": snappedf(seconds, 0.01), "display": _json_safe(info), "microphone": mic,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "")), "player_key": network.local_player_key if network != null else "",
		"utc": Time.get_datetime_string_from_system(true), "unix_ms": int(Time.get_unix_time_from_system() * 1000.0)}
	if research != null: research.log_event("pc_check", {"overall": overall, "fps_measured": pc_check.fps_measured, "microphone": verdict})
	if get_tree().get_script() == null: _save_pc_check() # tests call _save_pc_check() with cleanup

func _pc_line(id: String, title: String, value: String, status: String, fix: String) -> Dictionary:
	return {"id": id, "title": title, "value": value, "status": status, "fix": fix}

func _size_text(value: Variant) -> String:
	var v: Vector2 = Vector2(value)
	return "%d x %d" % [roundi(v.x), roundi(v.y)]

func _json_safe(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value: out[str(key)] = _json_safe(value[key])
		return out
	if value is Vector2 or value is Vector2i: return [value.x, value.y]
	return value

func _save_pc_check() -> String:
	var folder := "user://research/pc_checks"
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("pc_check_%d.json" % int(pc_check.unix_ms))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return ""
	file.store_string(JSON.stringify(pc_check, "\t"))
	file.close()
	pc_check["saved_path"] = path
	return path

func _draw_pc_check() -> void:
	var y: float = SETTINGS_TOP
	_settings_heading("STUDY PC CHECK", 0, y)
	var panel := Rect2(Vector2(SETTINGS_COL[0], y), Vector2(SETTINGS_CARD.x, 560))
	_panel(panel, PANEL)
	if _pc_check_running():
		var seconds := (Time.get_ticks_msec() - _pc_check_started_ms) / 1000.0
		_text("Checking this computer…", panel.position + Vector2(24, 44), 24, CREAM)
		_wrap("Keep the game in front. If Voice chat is on, say a sentence at normal speaking volume now.", panel.position + Vector2(24, 84), panel.size.x - 48, 16, MUTED, 24)
		var bar := Rect2(panel.position + Vector2(24, 150), Vector2(panel.size.x - 48, 10))
		cv.draw_rect(bar, PANEL_LIGHT)
		cv.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(seconds / PC_CHECK_SECONDS, 0, 1), bar.size.y)), TEAL)
	elif pc_check.is_empty():
		_text("Not run yet.", panel.position + Vector2(24, 44), 22, MUTED)
	else:
		var overall := str(pc_check.overall)
		var head: String = {"pass": "This PC is ready for the study", "warn": "Ready, with notes below", "fail": "Fix the red items before playing"}.get(overall, overall)
		_text(head, panel.position + Vector2(24, 44), 24, _pc_color(overall))
		var row_y := panel.position.y + 80
		for line: Dictionary in pc_check.lines:
			var color := _pc_color(str(line.status))
			var badge := Rect2(Vector2(panel.position.x + 24, row_y), Vector2(64, 26))
			_panel(badge, Color(color, .18))
			_text({"pass": "OK", "warn": "CHECK", "fail": "FIX"}.get(str(line.status), "?"), badge.position + Vector2(badge.size.x * .5 - (10 if str(line.status) == "pass" else 22), 19), 13, color)
			_text(str(line.title), Vector2(panel.position.x + 104, row_y + 19), 17, CREAM)
			_text(_short(str(line.value), 46), Vector2(panel.position.x + 290, row_y + 19), 14, MUTED)
			var next := row_y + 40
			if str(line.fix) != "": next = _wrap(str(line.fix), Vector2(panel.position.x + 104, row_y + 44), panel.size.x - 128, 13, color, 18) + 14
			row_y = next + 6
		if pc_check.has("saved_path"):
			_text("Saved: research/pc_checks/" + str(pc_check.saved_path).get_file(), Vector2(panel.position.x + 24, panel.end.y - 18), 12, MUTED)
	_settings_heading("MICROPHONE", 1, y)
	var mic_panel := Rect2(Vector2(SETTINGS_COL[1], y), Vector2(SETTINGS_CARD.x, 200))
	_panel(mic_panel, Color(PANEL, 0.55))
	if voice.mic_enabled:
		_wrap("When you speak, the bar should pass the white line without turning red.", mic_panel.position + Vector2(20, 36), mic_panel.size.x - 40, 15, CREAM, 22)
		_draw_mic_meter(Rect2(mic_panel.position + Vector2(20, 96), Vector2(mic_panel.size.x - 40, 18)))
	else:
		_wrap("Voice chat is off, so the microphone is not tested. Turn it on in Sounds, then run the check again.", mic_panel.position + Vector2(20, 36), mic_panel.size.x - 40, 15, MUTED, 22)
	_settings_note([["Run this once on every study PC before the session, in the exported game, at the size players will use.", 15, CREAM], ["During play the game also logs frame rate and window size every 10 s.", 14, MUTED]], 1, y + 230, 200)
	_button("pc_check_run", "RUN AGAIN" if not pc_check.is_empty() else "RUN CHECK", Rect2(SETTINGS_COL[1], y + 450, 300, 52), TEAL, INK, 16)
	_button("settings_tab:research", "<  RESEARCH", Rect2(SETTINGS_COL[1] + 320, y + 450, 300, 52), PANEL_LIGHT, CREAM, 16)

func _pc_color(status: String) -> Color:
	return {"pass": TEAL, "warn": GOLD, "fail": CORAL}.get(status, MUTED)

# ---------------------------------------------------------------- STUDY CONSENT
# 4.11 (Andrei): consent and transparency at game entry, and withdrawal after
# playing. The wording is placeholder text in scripts/study_info.gd.
func _open_study_info(mode: String) -> void:
	study_info_mode = mode
	if mode == "view" and screen != "study_info": _study_return = screen
	screen = "study_info"
	_update_visibility()

func _answer_study_consent(agreed: bool) -> void:
	study_consent_answered = true
	study_consent_agreed = agreed
	collection_choice_made = true
	research_enabled = agreed
	if not agreed: research.set_enabled(false)
	voice.set_recording_consent(agreed)
	voice.set_recording_enabled(agreed)
	screen = "title"
	_save_progress(false)
	_update_visibility()

func _draw_study_info() -> void:
	_draw_page_header("", "STUDY INFORMATION AND CONSENT")
	_text(StudyInfo.TITLE, Vector2(80, 140), 34, CREAM)
	var y := _wrap(StudyInfo.INTRO, Vector2(80, 186), 1280, 18, CREAM, 26) + 22
	for i in range(StudyInfo.SECTIONS.size()):
		var section: Array = StudyInfo.SECTIONS[i]
		var column := i % 2
		var top: float = y + (i / 2) * 210.0
		var x := 80.0 + column * 660.0
		_text(str(section[0]), Vector2(x, top + 20), 13, TEAL)
		_wrap(str(section[1]), Vector2(x, top + 50), 620, 16, MUTED, 24)
	if study_info_mode == "launch":
		_button("study_decline", StudyInfo.DECLINE, Rect2(80, 790, 420, 52), PANEL_LIGHT, CREAM, 15)
		_button("study_agree", StudyInfo.AGREE, Rect2(940, 790, 420, 52), TEAL, INK, 16)
	else:
		_button("study_back", "<  BACK", Rect2(80, 790, 220, 52), PANEL_LIGHT, CREAM, 15)
		var state := ("You agreed to take part." if study_consent_agreed else "You chose to play without data collection.") if study_consent_answered else ""
		_text(state + "  Change it with Record gameplay & mouse in Settings > Research.", Vector2(330, 823), 14, MUTED)

## A WITHDRAW MY DATA button is offered for the session just played, if
## anything was recorded and it was not withdrawn yet.
func _can_withdraw() -> bool:
	var session := _tlx_session()
	return not dedicated_server and not session.is_empty() and session != _withdrawn_session and _session_had_collection

func _draw_withdraw_prompt() -> void:
	buttons.clear()
	_overlay()
	var panel := Rect2(380, 250, 680, 400)
	_panel(panel, INK, CORAL)
	_text("STUDY WITHDRAWAL", panel.position + Vector2(40, 52), 13, CORAL)
	_text(StudyInfo.WITHDRAW_TITLE, panel.position + Vector2(40, 100), 30, CREAM)
	var y := _wrap(StudyInfo.WITHDRAW_TEXT, panel.position + Vector2(40, 140), panel.size.x - 80, 17, CREAM, 25) + 40
	_wrap(StudyInfo.WITHDRAW_LATER, Vector2(panel.position.x + 40, y), panel.size.x - 80, 15, MUTED, 22)
	_button("withdraw_cancel", "CANCEL", Rect2(panel.position + Vector2(40, 322), Vector2(285, 50)), PANEL_LIGHT, CREAM, 15)
	_button("withdraw_confirm", "WITHDRAW AND DELETE", Rect2(panel.position + Vector2(355, 322), Vector2(285, 50)), CORAL, INK, 15)

## Delete this player's study files of the last session from this computer
## (events, 60 Hz samples, survey answers, voice) and stop recording them.
## 9.11: every player stores only their own data, so this is the same in solo
## and co-op. Files already sent to the researcher are deleted by them.
func _withdraw_my_data() -> void:
	withdraw_prompt = false
	var session := _tlx_session()
	if session.is_empty(): return
	_withdrawn_session = session
	research_enabled = false
	study_consent_agreed = false
	research.set_enabled(false)
	voice.set_recording_consent(false)
	voice.set_recording_enabled(false)
	var deleted: Array = []
	deleted.append_array(voice.delete_session_folders(session))
	deleted.append_array(_delete_tree("user://research/%s" % session.validate_filename()))
	_note_withdrawal(session, _my_player_key(), deleted)
	_toast("Your data from this session was deleted from this computer.")
	_update_visibility()

func _delete_tree(folder: String) -> Array:
	var removed: Array = []
	if not DirAccess.dir_exists_absolute(folder): return removed
	for child in DirAccess.get_directories_at(folder): removed.append_array(_delete_tree(folder.path_join(child)))
	for name in DirAccess.get_files_at(folder):
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(name))) == OK: removed.append(folder.path_join(name).trim_prefix("user://research/"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	return removed

## research/withdrawals.jsonl on this computer: that a withdrawal
## happened and what was deleted, with no recorded data.
func _note_withdrawal(session: String, key: String, deleted: Array) -> void:
	DirAccess.make_dir_recursive_absolute("user://research")
	var path := "user://research/withdrawals.jsonl"
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null: return
	file.seek_end()
	file.store_line(JSON.stringify({"utc": Time.get_datetime_string_from_system(true), "unix_ms": int(Time.get_unix_time_from_system() * 1000.0),
		"session_id": session, "player_key": key, "text_version": StudyInfo.TEXT_VERSION, "deleted": deleted}))
	file.close()

# ---------------------------------------------------------------- NASA-TLX
func _maybe_offer_tlx() -> void:
	if dedicated_server or tutorial_active or sim.shift_index != TLX_LAST_LEVEL_INDEX: return
	var key := "%s|%d|%d|%d" % [last_capture_session_id, sim.shift_index, roundi(sim.elapsed * 1000.0), sim.rescued]
	if key == _tlx_offered_key: return
	_tlx_offered_key = key
	_open_tlx("after_last_level")

func _open_tlx(source: String) -> void:
	if screen != "tlx": previous_screen = screen
	tlx_source = source
	_tlx_started_ms = Time.get_ticks_msec()
	tlx_form.reset()
	screen = "tlx"
	_update_visibility()

func _close_tlx() -> void:
	if _leaving_after_tlx:
		_leave_to_title()
		return
	screen = previous_screen if previous_screen in ["title", "results"] else "title"
	_update_visibility()

func _tlx_session() -> String:
	return capture_session_id if not capture_session_id.is_empty() else last_capture_session_id

## Ask before leaving only if this session has no survey yet.
func _should_ask_tlx_on_leave() -> bool:
	if dedicated_server or tutorial_active: return false
	var session := _tlx_session()
	return not session.is_empty() and session != _tlx_submitted_session

## MAIN MENU on the results screen (or in settings opened from it).
func _request_leave_to_title() -> void:
	if screen == "settings": screen = "results"
	if _should_ask_tlx_on_leave():
		leave_prompt = true
		_update_visibility()
		return
	_leave_to_title()

func _leave_to_title() -> void:
	leave_prompt = false
	_submit_rating()
	screen = "title"
	_update_visibility()
	_leaving_after_tlx = false
	if network.active: _leave_network()

func _draw_leave_prompt() -> void:
	buttons.clear()
	_overlay()
	var panel := Rect2(400, 290, 640, 300)
	_panel(panel, INK, TEAL)
	_text("BEFORE YOU GO", panel.position + Vector2(40, 52), 13, TEAL)
	_text("Fill in the NASA-TLX survey?", panel.position + Vector2(40, 100), 30, CREAM)
	_wrap("Six quick sliders about this play session. Please answer them if you are finishing for today.", panel.position + Vector2(40, 140), panel.size.x - 80, 17, MUTED, 25)
	_button("leave_tlx_no", "NO, GO TO MAIN MENU", Rect2(panel.position + Vector2(40, 222), Vector2(270, 50)), PANEL_LIGHT, CREAM, 15)
	_button("leave_tlx_yes", "YES, FILL IT IN", Rect2(panel.position + Vector2(330, 222), Vector2(270, 50)), TEAL, INK, 16)

func _draw_tlx() -> void:
	_draw_page_header("", "STUDY QUESTIONNAIRE · NASA-TLX")
	_text("How was this play session?", Vector2(80, 150), 34, CREAM)
	_wrap("Think about all the levels you played in this session. Move each slider to the point that matches your experience. There are no right or wrong answers.", Vector2(80, 196), 1260, 17, CREAM, 25)
	_text("Your answers are saved on this computer with this session's study files.", Vector2(80, 262), 14, MUTED)
	var done: int = tlx_form.answered_count()
	var ready: bool = tlx_form.all_answered()
	var later_label := "SKIP, GO TO MAIN MENU" if _leaving_after_tlx else ("NOT NOW" if tlx_source == "after_last_level" else "<  BACK")
	_button("tlx_later", later_label, Rect2(80, 790, 300, 48), PANEL_LIGHT, CREAM, 15)
	if ready:
		_button("tlx_submit", "SUBMIT AND LEAVE" if _leaving_after_tlx else "SUBMIT ANSWERS", Rect2(1060, 790, 300, 48), TEAL, INK, 16)
	else:
		_panel(Rect2(1060, 790, 300, 48), Color(PANEL, 0.6))
		_text("Answer all six (%d / 6)" % done, Vector2(1104, 821), 15, MUTED)

func _submit_tlx() -> void:
	if not tlx_form.all_answered(): return
	var answers: Dictionary = tlx_form.answers()
	var session := _tlx_session()
	_tlx_submitted_session = session
	var record := {"schema": "beacon-bay-nasa-tlx-v1", "instrument": "NASA-TLX raw (unweighted), 0-100 in steps of 5",
		"capture_session_id": session if not session.is_empty() else null, "source": tlx_source,
		"player_name": _my_player_name(), "player_key": _my_player_key(),
		"peer_id": multiplayer.get_unique_id() if network.active else 1, "departments": network.departments_for(),
		"co_op": network.active, "last_level_number": BeaconCampaign.level_number(sim.shift_index),
		"last_level_won": sim.won if sim.finished else null, "answers": answers,
		"seconds_to_complete": snappedf((Time.get_ticks_msec() - _tlx_started_ms) / 1000.0, 0.1),
		"utc": Time.get_datetime_string_from_system(true), "unix_ms": int(Time.get_unix_time_from_system() * 1000.0)}
	# 9.11: next to the session's other files, "<name>_nasa-tlx.json".
	var folder := "user://research/%s" % (session.validate_filename() if not session.is_empty() else "no_session")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join(StudyFiles.free_name(folder, StudyFiles.label(_my_player_name()) + "_nasa-tlx", "json"))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_toast("Could not save the survey answers on this computer.")
		return
	file.store_string(JSON.stringify(record, "\t"))
	file.close()
	_toast("Thank you. Your answers are saved.")
	_close_tlx()

## The level the results screen moves on to: Level 1 after the practice level,
## the next level in the level order after a won level, the same level after a
## lost one; -1 after Level 6 was won.
func _next_level_after_results() -> int:
	if BeaconCampaign.is_practice(sim.shift_index): return 0
	if not sim.won: return sim.shift_index
	return StudyCounterbalance.next_shift(sim.shift_index, level_order)

# ------------------------------------------------------------ level survey
## Opens the DYWA + DLR-WAT survey once per level run, on the results screen.
## Returns true when it opened (then the NASA-TLX waits until it is closed).
func _maybe_offer_level_survey() -> bool:
	if not LEVEL_SURVEY_ENABLED or dedicated_server or tutorial_active or not research_enabled: return false
	if BeaconCampaign.is_practice(sim.shift_index) or not sim.finished: return false
	var run := shared_level_run_id
	if run.is_empty() or run == _survey_offered_run: return false
	_survey_offered_run = run
	_open_level_survey(run)
	return true

func _open_level_survey(run: String) -> void:
	var record: Dictionary = research.level_record(run)
	_survey = {"level_run_id": run, "capture_session_id": _tlx_session(),
		"level_number": int(record.get("level_number", BeaconCampaign.level_number(sim.shift_index))),
		"level_attempt": int(record.get("level_attempt", 1)), "level_won": sim.won,
		"level_duration_s": snappedf(sim.elapsed, 0.1), "opened_utc": Time.get_datetime_string_from_system(true)}
	_survey_next_screen = ""
	_survey_started_ms = Time.get_ticks_msec()
	_survey_wat_started_ms = 0
	dywa_form.clear()
	wat_form.reset()
	wat_form.set_language(survey_language)
	screen = "level_survey"
	_go_survey_step("dywa")

func _go_survey_step(step: String) -> void:
	survey_step = step
	if step == "moments": dywa_form.begin_moments()
	if step in ["wat1", "wat2"]:
		if _survey_wat_started_ms == 0: _survey_wat_started_ms = Time.get_ticks_msec()
		wat_form.set_page(0 if step == "wat1" else 1)
	_update_visibility()

func _draw_level_survey() -> void:
	var on_curve := survey_step in ["dywa", "moments"]
	var level := "LEVEL %d" % int(_survey.get("level_number", 0))
	if int(_survey.get("level_attempt", 1)) > 1: level += ", TRY %d" % int(_survey.get("level_attempt", 1))
	_draw_page_header("", "STUDY QUESTIONNAIRE AFTER %s · PART %d OF 2" % [level, 1 if on_curve else 2])
	_button("survey_skip", "SKIP THE SURVEY", Rect2(80, 800, 240, 46), PANEL_LIGHT, MUTED, 14)
	var right := Rect2(1060, 800, 300, 46)
	if on_curve:
		_text("How did your workload change during the level?", Vector2(80, 128), 30, CREAM)
		var says := "Draw one line from left to right that shows your mental workload over the whole level. Left is the start of the level, right is the end. The dashed line is your optimal workload. There are no right or wrong answers; draw what you experienced."
		if survey_step == "moments": says = "Now click on your line where your workload went up or down, and say in your own words what happened. Add as many moments as you remember, or none. Then go on to part 2."
		_wrap(says, Vector2(80, 172), 1280, 17, CREAM, 25)
		if dywa_form.has_curve() or not dywa_form.raw.is_empty():
			_button("survey_clear", "CLEAR AND REDRAW", Rect2(340, 800, 240, 46), PANEL_LIGHT, CREAM, 14)
		if survey_step == "moments": _button("survey_wat", "NEXT: PART 2  >", right, TEAL, INK, 16)
		elif dywa_form.has_curve(): _button("survey_moments", "NEXT: MARK MOMENTS  >", right, TEAL, INK, 16)
		else:
			_panel(right, Color(PANEL, 0.6))
			_text("Draw your line first", right.position + Vector2(64, 30), 15, MUTED)
		return
	_text("Workload Assessment Technique (DLR-WAT)", Vector2(80, 128), 30, CREAM)
	_text("Page %d of 2. Click on each line where your answer is; you can drag the mark." % (1 if survey_step == "wat1" else 2), Vector2(80, 166), 15, MUTED)
	_button("survey_lang:en", "ENGLISH", Rect2(1060, 140, 145, 36), TEAL if survey_language == "en" else PANEL_LIGHT, INK if survey_language == "en" else CREAM, 13)
	_button("survey_lang:de", "DEUTSCH", Rect2(1215, 140, 145, 36), TEAL if survey_language == "de" else PANEL_LIGHT, INK if survey_language == "de" else CREAM, 13)
	_button("survey_back", "<  BACK", Rect2(340, 800, 200, 46), PANEL_LIGHT, CREAM, 14)
	var page := 0 if survey_step == "wat1" else 1
	if wat_form.page_complete(page):
		if page == 0: _button("survey_next_page", "NEXT PAGE  >", right, TEAL, INK, 16)
		else: _button("survey_submit", "SUBMIT ANSWERS", right, TEAL, INK, 16)
	else:
		_panel(right, Color(PANEL, 0.6))
		var total: int = wat_form.page_items(page).size()
		_text("Answer all (%d / %d)" % [wat_form.answered_count(page), total], right.position + Vector2(76, 30), 15, MUTED)

func _finish_level_survey(skipped: bool) -> void:
	if _survey.is_empty(): return
	var now := Time.get_ticks_msec()
	var dywa: Dictionary = dywa_form.result(float(_survey.get("level_duration_s", 0.0)))
	var wat: Dictionary = wat_form.result() if wat_form.answered_any() else {}
	var wat_from := _survey_wat_started_ms if _survey_wat_started_ms > 0 else now
	var record := {"schema": "beacon-bay-level-survey-v1",
		"capture_session_id": _survey.capture_session_id if not str(_survey.capture_session_id).is_empty() else null,
		"level_run_id": _survey.level_run_id, "level_number": _survey.level_number, "level_attempt": _survey.level_attempt,
		"level_won": _survey.level_won, "level_duration_s": _survey.level_duration_s,
		"player_name": _my_player_name(), "player_key": _my_player_key(),
		"peer_id": multiplayer.get_unique_id() if network.active else 1, "departments": network.departments_for(),
		"co_op": network.active, "level_order": _my_level_order(),
		"skipped": skipped, "skipped_at_step": survey_step if skipped else null,
		"dywa": dywa if not dywa.is_empty() else null, "dlr_wat": wat if not wat.is_empty() else null,
		"seconds": {"dywa": snappedf((wat_from - _survey_started_ms) / 1000.0, 0.1),
			"dlr_wat": snappedf((now - wat_from) / 1000.0, 0.1) if _survey_wat_started_ms > 0 else 0.0,
			"total": snappedf((now - _survey_started_ms) / 1000.0, 0.1)},
		"opened_utc": _survey.opened_utc, "utc": Time.get_datetime_string_from_system(true),
		"unix_ms": int(Time.get_unix_time_from_system() * 1000.0)}
	# Next to the run's other files: "<name>_level-4_try-2_survey.json".
	var session := str(_survey.capture_session_id)
	var folder := "user://research/%s" % (session.validate_filename() if not session.is_empty() else "no_session")
	DirAccess.make_dir_recursive_absolute(folder)
	var stem := StudyFiles.level_base(_my_player_name(), int(_survey.level_number), int(_survey.level_attempt)) + "_survey"
	var file := FileAccess.open(folder.path_join(StudyFiles.free_name(folder, stem, "json")), FileAccess.WRITE)
	if file == null:
		_toast("Could not save the survey answers on this computer.")
	else:
		file.store_string(JSON.stringify(record, "\t"))
		file.close()
		_toast("Survey skipped." if skipped else "Thank you. Your answers are saved.")
	_close_level_survey()

func _close_level_survey() -> void:
	dywa_form.close_popup()
	survey_step = ""
	_survey = {}
	screen = _survey_next_screen if not _survey_next_screen.is_empty() else "results"
	_survey_next_screen = ""
	_update_visibility()

# ------------------------------------------------------------ study data storage
# Playtest 07.11 (Andrei): every player stores their own study files on their
# own computer and sends the session folder to the researcher. (2.11-4.11 only
# the session leader stored files; teammates' data was relayed to it and arrived
# too slowly. The Azure upload was removed on 2.11.)
func _study_footer() -> String:
	return "Progress saved locally" if not network.active else "Your study files are saved on this computer"

## The session folder to continue after rejoining the same room soon after
## dropping out (same name, not withdrawn), or "".
func _resumable_session(file_label: String) -> String:
	if _resume_session.is_empty() or not network.active or network.hosting: return ""
	var id := str(_resume_session.id)
	if id == _withdrawn_session or str(_resume_session.label) != file_label or str(_resume_session.room) != network._join_address: return ""
	if Time.get_unix_time_from_system() - float(_resume_session.at) > RESUME_SECONDS: return ""
	return id if DirAccess.dir_exists_absolute("user://research/" + id) else ""

## The name in this player's file names: the lobby name, else "Player 2" (seat)
## in co-op, else "Player".
func _my_player_name() -> String:
	if not network.local_player_name.is_empty(): return network.local_player_name
	if network.active: return network.player_label(multiplayer.get_unique_id())
	return "Player"

func _my_player_key() -> String:
	return network.player_key(multiplayer.get_unique_id()) if network.active and network.player_keys.has(multiplayer.get_unique_id()) else network.local_player_key

## A random id for this computer's player, kept between launches (2.11). The
## host recognises a reconnecting player by it.
func _load_player_key() -> String:
	var key := FileAccess.get_file_as_string(PLAYER_KEY_PATH).strip_edges() if FileAccess.file_exists(PLAYER_KEY_PATH) else ""
	if key.length() >= 8 and key.is_valid_hex_number(): return key.to_lower()
	key = Crypto.new().generate_random_bytes(8).hex_encode()
	if get_tree().get_script() == null: # never overwrite a real key from a test run
		var file := FileAccess.open(PLAYER_KEY_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(key)
			file.close()
	return key

func _remember_session(session_id: String) -> void:
	last_capture_session_id = session_id
	DirAccess.make_dir_recursive_absolute("user://research")
	var file := FileAccess.open("user://research/last_session.json", FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify({"capture_session_id": session_id, "utc": Time.get_datetime_string_from_system(true)}))
	file.close()

func _read_last_session_id() -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://research/last_session.json")) if FileAccess.file_exists("user://research/last_session.json") else null
	return str(data.get("capture_session_id", "")) if data is Dictionary else ""

func _new_capture_id(prefix: String) -> String:
	return "%s_%d_%s" % [prefix, int(Time.get_unix_time_from_system()), Crypto.new().generate_random_bytes(6).hex_encode()]

func _capture_context() -> Dictionary:
	return {"capture_session_id": capture_session_id, "level_run_id": capture_run_id,
		"level_index": sim.shift_index, "level_number": BeaconCampaign.level_number(sim.shift_index),
		"level_name": BeaconCampaign.shift_title(sim.shift_index),
		"level_elapsed_s": sim.elapsed, "elapsed": sim.elapsed, "practice": BeaconCampaign.is_practice(sim.shift_index),
		"departments": network.departments_for(), "peer_id": multiplayer.get_unique_id(),
		"level_order": _my_level_order()}

## The level order this computer uses to pick the next level, or null when a
## teammate (host or session leader) picks it.
func _my_level_order() -> Variant:
	if network.active and not network.hosting and not network.can_start_session(): return null
	return {"order": level_order + 1, "level_numbers": StudyCounterbalance.level_numbers(level_order)}

func _end_level_capture(reason: String = "completed") -> void:
	if capture_run_id.is_empty(): return
	var summary: Dictionary = sim.shift_summary()
	var final_state: Dictionary = sim.net_snapshot()
	var final_elapsed := sim.elapsed
	if _completed_remote_runs.get(capture_run_id) is Dictionary:
		# A new-level snapshot can overtake the old results snapshot; the
		# reliable completion record still supplies the exact totals and clock.
		summary = _completed_remote_runs[capture_run_id].duplicate(true)
		final_elapsed = float(summary.get("at", summary.get("duration", sim.elapsed)))
		final_state.merge({"elapsed": final_elapsed, "finished": true, "running": false,
			"won": summary.get("won", sim.won), "score": summary.get("score", sim.score),
			"rescued": summary.get("rescued", sim.rescued), "resolved_count": summary.get("resolved", sim.resolved_count),
			"failed_count": summary.get("missed", sim.failed_count)}, true)
	if research != null:
		research.set_clock(final_elapsed, sim.shift_index)
		research.end_level(reason, summary, final_state)
		research.set_enabled(false)
	if voice != null:
		voice.set_session_time(final_elapsed)
		voice.set_capture_active(false)
	capture_run_id = ""
	capture_shift = -1

func _stop_capture() -> void:
	_end_level_capture("disconnected_or_exit")
	if not capture_session_id.is_empty() and not _capture_room.is_empty():
		_resume_session = {"id": capture_session_id, "room": _capture_room,
			"label": StudyFiles.label(_my_player_name()), "at": Time.get_unix_time_from_system()}
	_capture_room = ""
	# A new session (possibly a new participant) is asked again.
	collection_choice_made = study_consent_answered # 4.11: the launch answer holds until the game closes
	voice_choice_made = false
	if voice != null: voice.stop()
	capture_session_id = ""
	entry_popup = ""
	_waiting_for_briefings = false
	_pending_level_events.clear()
	_completed_remote_runs.clear()
	_pending_results_snapshot.clear()
	_announced_remote_runs.clear()
	_pending_transition_snapshot.clear()

func _voice_recording_changed(active: bool, path: String) -> void:
	if research != null: research.log_event("voice_recording", {"active": active, "path": path, "shift_elapsed_s": sim.elapsed})

const ROLE_BRIEFINGS := {
	"fire": ["Pick a red Fire crew, then click a confirmed call that needs FIRE.", "Send Fire to burning roads to reopen them for the whole team.", "Calls with several badges need teammates too; ask for the missing crews.", "Scout ? calls first (Q). Click a call to see its crews; WITHDRAW sends one back."],
	"medic": ["Pick a green Medical crew, then click a confirmed call that needs MED.", "Send Medical to road accidents to treat people and reopen the street.", "Coordinate with Fire, Engineering and Police on calls with several badges.", "Scout ? calls first (Q). Supply a crew on scene with E."],
	"engineer": ["Pick a yellow Engineering crew, then click a call that needs ENG.", "Send Engineering to debris or a blackout's yellow substation badge.", "Clearing debris and restoring power helps every department reach calls.", "Scout ? calls first (Q). Flooded bridges and storms clear on their own."],
	"police": ["Pick a purple Police crew, then click a confirmed call that needs POL.", "Send Police to a traffic jam's badge to reopen the street for everyone.", "Watch the other badges on a call and ask teammates for missing crews.", "Scout ? calls first (Q). Press R on a selected call to request help."]
}

func _begin_level_entry() -> void:
	if dedicated_server or test_mode: return
	var mine: Array = network.departments_for()
	briefing_role = str(mine[0]) if not mine.is_empty() else "fire"
	entry_popup = "briefing" if collection_choice_made and voice_choice_made else ("voice" if collection_choice_made else "consent")
	_reset_map_gesture()
	_update_visibility()

func _choose_collection(enabled: bool) -> void:
	collection_choice_made = true
	research_enabled = enabled
	if not enabled: research.set_enabled(false)
	voice.set_recording_consent(enabled)
	voice.set_recording_enabled(enabled)
	entry_popup = "voice"
	_sync_capture()
	research.log_event("collection_choice", {"enabled": enabled, "voice_requires_voice_chat": true})

func _complete_briefing() -> void:
	entry_popup = ""
	if network.active: network.send_command("level_ready", {"level_run_id": shared_level_run_id})
	else: _level_ready_peers[1] = true
	_sync_capture()
	research.log_event("briefing_completed", {"departments": network.departments_for()})
	_update_visibility()

func _entry_owner(peer_id: int = -1) -> bool:
	if not network.active: return true
	var actor := multiplayer.get_unique_id() if peer_id < 0 else peer_id
	return network.can_start_session(actor) if network.dedicated else actor == 1

func _all_entry_ready() -> bool:
	if not network.active: return bool(_level_ready_peers.get(1, false))
	if network.roster.is_empty(): return false
	for peer_id in network.roster:
		if not bool(_level_ready_peers.get(peer_id, false)): return false
	return true

func _check_level_ready() -> void:
	# Readiness never starts the clock; only the owner's explicit command does.
	pass

func _choose_voice(enabled: bool) -> void:
	voice.set_mic_enabled(enabled)
	if enabled and voice.mic_enabled:
		# Stay on this step: the microphone check runs until CONTINUE.
		entry_popup = "voice"
		voice.begin_mic_check()
	else:
		_finish_voice_step()
	_update_visibility()

func _finish_voice_step() -> void:
	voice_choice_made = true
	if voice.mic_enabled:
		var result: Dictionary = voice.end_mic_check()
		research.log_event("microphone_check", result)
	else:
		research.log_event("microphone_check", {"verdict": "microphone_off"})
	entry_popup = "briefing"
	_update_visibility()

func _draw_mic_meter(rect: Rect2) -> void:
	cv.draw_rect(rect, Color("0b242e"))
	var db: float = voice.input_level_db if voice.mic_enabled else -120.0
	var span := 60.0
	var fill := clampf((db + span) / span, 0.0, 1.0)
	var color: Color = CORAL if db >= voice.MIC_CLIP_DB else (TEAL if db >= voice.MIC_GOOD_DB else GOLD)
	cv.draw_rect(Rect2(rect.position, Vector2(rect.size.x * fill, rect.size.y)), color)
	var peak := clampf((voice.input_peak_db() + span) / span, 0.0, 1.0)
	cv.draw_rect(Rect2(rect.position + Vector2(rect.size.x * peak - 1, 0), Vector2(2, rect.size.y)), Color(CREAM, .6))
	var target_x: float = rect.position.x + rect.size.x * (voice.MIC_GOOD_DB + span) / span
	cv.draw_line(Vector2(target_x, rect.position.y - 5), Vector2(target_x, rect.end.y + 5), CREAM, 2)

func _request_entry_action(action: String) -> void:
	var payload := {"level_run_id": shared_level_run_id}
	if network.active: network.send_command(action, payload)
	else: _execute_command(action, payload, 1)

func _draw_entry_popup() -> void:
	buttons.clear()
	_overlay()
	var panel := Rect2(350, 230, 740, 436)
	_panel(panel, INK, TEAL)
	if entry_popup == "consent":
		_text("OPTIONAL DATA COLLECTION", Vector2(382, 276), 14, TEAL)
		_text("Save this play session?", Vector2(382, 320), 29, CREAM)
		_wrap("Save your mouse movements, clicks and game events by level, and your own in-game voice, on this computer.", Vector2(382, 365), 670, 18, CREAM, 27)
		_wrap("Every player keeps their own files and sends them to the researcher after playing. Teammates' voices are not saved on your computer.", Vector2(382, 450), 670, 16, MUTED, 24)
		_wrap("The next step lets you choose voice chat. Change any choice in Settings > Research. Both choices let you play.", Vector2(382, 530), 670, 15, MUTED, 23)
		_button("collection_no", "PLAY WITHOUT COLLECTION", Rect2(382, 600, 326, 44), PANEL_LIGHT, CREAM, 14)
		_button("collection_yes", "ENABLE COLLECTION", Rect2(724, 600, 326, 44), TEAL, INK, 14)
	elif entry_popup == "voice" and voice.mic_enabled:
		# Microphone check (mid-term report, Table A4: one microphone was very quiet).
		_text("MICROPHONE CHECK", Vector2(382, 276), 14, TEAL)
		_text("Say a sentence at your normal volume", Vector2(382, 320), 27, CREAM)
		_wrap("For example: \"Fire crew ready on the east side.\" The bar should pass the white line while you speak.", Vector2(382, 364), 670, 17, MUTED, 25)
		_draw_mic_meter(Rect2(382, 424, 668, 22))
		var check: Dictionary = voice.mic_check_result()
		var verdict := str(check.verdict)
		var level_text := "%d dB" % roundi(float(check.speech_level_db))
		var lines := {
			"waiting": ["Listening… keep talking for a few seconds.", MUTED],
			"good": ["Good level (%s). Your team will hear you clearly." % level_text, TEAL],
			"too_quiet": ["Too quiet (%s). Move the microphone closer, or raise its level in Windows: Settings > System > Sound > Input." % level_text, CORAL],
			"too_loud": ["Too loud: your voice is clipping. Lower the input level in Windows sound settings.", CORAL],
			"no_signal": ["No sound from the microphone. Pick another microphone in Settings > Devices, and check that apps may use the microphone.", CORAL],
			"microphone_off": ["The microphone is off.", MUTED]}
		var line: Array = lines.get(verdict, lines.waiting)
		_wrap(str(line[0]), Vector2(382, 488), 670, 17, line[1], 25)
		_wrap("Use headphones so teammates don't hear themselves. Voice stays on until you switch it off in Settings > Sounds.", Vector2(382, 560), 670, 15, MUTED, 22)
		_button("entry_voice_settings", "CHOOSE MICROPHONE", Rect2(382, 600, 326, 44), PANEL_LIGHT, CREAM, 14)
		_button("entry_voice_done", "CONTINUE" if verdict == "good" else "CONTINUE ANYWAY", Rect2(724, 600, 326, 44), TEAL if verdict == "good" else PANEL_LIGHT, INK if verdict == "good" else CREAM, 14)
	elif entry_popup == "voice":
		_text("TEAM VOICE CHECK", Vector2(382, 276), 14, TEAL)
		_text("Talk with your team", Vector2(382, 320), 29, CREAM)
		_wrap("Enable voice chat for hands-free communication. The next step checks that your microphone is loud enough, then say hello to make sure everyone can hear each other.", Vector2(382, 375), 670, 20, CREAM, 30)
		_wrap("Use headphones and adjust teammate volumes in Settings > Sounds. Voice stays on until you switch it off. This choice is separate from recording permission.", Vector2(382, 480), 670, 17, MUTED, 26)
		_button("entry_voice_no", "CONTINUE WITH VOICE OFF", Rect2(382, 600, 326, 44), PANEL_LIGHT, CREAM, 14)
		_button("entry_voice_yes", "ENABLE MICROPHONE", Rect2(724, 600, 326, 44), TEAL, INK, 14)
	elif entry_popup == "briefing":
		_text("LEVEL %d  /  YOUR ROLE" % BeaconCampaign.level_number(sim.shift_index), Vector2(382, 270), 13, TEAL)
		_text("Ready, %s?" % str(KIND_NAME[briefing_role]).capitalize(), Vector2(382, 311), 28, CREAM)
		var mine: Array = network.departments_for()
		for i in range(mine.size()):
			var kind := str(mine[i])
			_button("briefing_role:" + kind, KIND_SHORT[kind], Rect2(382 + i * 170, 330, 158, 32), KIND_COLOR[kind] if kind == briefing_role else PANEL, INK if kind == briefing_role else CREAM, 13)
		var y := 392.0
		for line: String in ROLE_BRIEFINGS[briefing_role]:
			_text("•", Vector2(386, y), 19, KIND_COLOR[briefing_role])
			_wrap(line, Vector2(408, y), 630, 17, CREAM, 23)
			y += 52
		var hint := "Practice is 2½ minutes: take your time; there is no failure." if BeaconCampaign.is_practice(sim.shift_index) else "When everyone is ready, the room owner clicks Start."
		if network.active and not _waiting_for_briefings and sim.elapsed > 0.5: hint = "Your team is already playing. Continue when you are ready."
		_text(hint, Vector2(382, 586), 15, MUTED)
		_button("briefing_done", "READY TO PLAY", Rect2(382, 607, 668, 38), TEAL, INK, 15)
	else:
		_text("Ready to start", Vector2(382, 320), 30, CREAM)
		if _entry_owner():
			if _all_entry_ready():
				_button("entry_start", "START GAME", Rect2(382, 600, 668, 44), TEAL, INK, 15)
			else:
				_text("Waiting for everyone to finish their reminders...", Vector2(382, 560), 18, MUTED)
	if _waiting_for_briefings and _entry_owner():
		_button("entry_cancel", "X", Rect2(1044, 240, 34, 32), PANEL_LIGHT, CREAM, 18)

func _ready() -> void:
	dedicated_server = "--server" in OS.get_cmdline_args() or "--server" in OS.get_cmdline_user_args()
	if dedicated_server:
		_start_dedicated_server()
		return
	get_window().title = "Beacon Bay " + str(ProjectSettings.get_setting("application/config/version", ""))
	DeviceSettings.load_and_apply() # Settings → Devices (22.11)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	get_tree().auto_accept_quit = false
	Input.use_accumulated_input = false
	position = Vector2(UI_OFFSET_X, 0)
	font = ThemeDB.fallback_font
	hero = preload("res://assets/art/title_coast.png")
	title_art = Sprite2D.new()
	title_art.texture = hero
	title_art.centered = false
	title_art.position = Vector2(-UI_OFFSET_X, -60)
	title_art.scale = Vector2(1600, 1067) / hero.get_size()
	title_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title_art.z_index = 9
	add_child(title_art)
	sim = RescueSimulation.new()
	town = TownView.new()
	map_clip = Control.new()
	map_clip.position = MAP_VIEW.position
	map_clip.size = MAP_VIEW.size
	map_clip.clip_contents = true
	map_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map_clip)
	town.position = MAP_ORIGIN - MAP_VIEW.position
	town.scale = Vector2(MAP_SCALE, MAP_SCALE)
	town.sim = sim
	map_clip.add_child(town)
	town.incident_clicked.connect(_select_incident)
	tactical_map = preload("res://scripts/tactical_map_overlay.gd").new()
	tactical_map.sim = sim
	tactical_map.options_provider = _cached_dispatch_options
	tactical_map.z_index = 2
	tactical_map.map_rect = Rect2(MAP_ORIGIN, MAP_PIXELS)
	tactical_map.view_rect = MAP_VIEW
	add_child(tactical_map)
	tactical_map.incident_selected.connect(_select_incident)
	tactical_map.unit_selected.connect(_select_unit)
	tactical_map.dispatch_requested.connect(_dispatch_selected)
	tactical_map.close_requested.connect(func():
		_close_call_card(true) # the CLOSE button keeps a selected crew
		audio.play_cue("click"))
	tactical_map.scout_requested.connect(func(id: int):
		if screen != "game": return
		selected = id
		_action("scout"))
	tactical_map.road_event_selected.connect(_select_road_event)
	tactical_map.withdraw_requested.connect(func(id: int):
		if screen != "game" or tutorial_active: return
		_action("withdraw:%d" % id))
	_center_map(Vector2(.5, .5))
	field_focus = preload("res://scripts/incident_focus.gd").new()
	field_focus.position = FOCUS_RECT.position
	field_focus.sim = sim
	field_focus.z_index = 3
	add_child(field_focus)
	map_overlay = MapOverlay.new()
	map_overlay.game = self
	map_overlay.z_index = 4
	add_child(map_overlay)
	hud = HudLayer.new()
	hud.game = self
	hud.z_index = 10
	add_child(hud)
	fx = preload("res://scripts/juice_fx.gd").new()
	fx.game = self
	fx.view_rect = VIEW
	add_child(fx)
	tutorial_overlay = TutorialOverlay.new()
	add_child(tutorial_overlay)
	tutorial_overlay.position = Vector2(-64, CREW_BAR.position.y - tutorial_overlay.panel_size.y - 10)
	tutorial_overlay.advance_requested.connect(_tutorial_next)
	tutorial_overlay.skip_requested.connect(func(): _end_tutorial(false))
	audio = AudioDirector.new()
	add_child(audio)
	research = ResearchLogger.new()
	add_child(research)
	_initialize_network()
	network.local_player_key = _load_player_key()
	voice = preload("res://scripts/team_voice.gd").new()
	add_child(voice)
	voice.configure(network, false)
	audio.sound_level_changed.connect(func(_key: String, _value: int): _refresh_voice_mix())
	network.roster_changed.connect(_refresh_voice_mix)
	_refresh_voice_mix()
	sound_settings = preload("res://scripts/sound_settings.gd").new()
	add_child(sound_settings)
	sound_settings.build(audio, network)
	sound_settings.visible = false
	device_pickers = preload("res://scripts/device_pickers.gd").new()
	add_child(device_pickers)
	device_pickers.build(_device_rows())
	device_pickers.device_chosen.connect(_on_device_chosen)
	device_pickers.visible = false
	tlx_form = preload("res://scripts/nasa_tlx_form.gd").new()
	add_child(tlx_form)
	tlx_form.build()
	tlx_form.visible = false
	dywa_form = preload("res://scripts/dywa_form.gd").new()
	add_child(dywa_form)
	dywa_form.build()
	dywa_form.visible = false
	wat_form = preload("res://scripts/dlr_wat_form.gd").new()
	add_child(wat_form)
	wat_form.build()
	wat_form.visible = false
	last_capture_session_id = _read_last_session_id()
	voice.voice_error.connect(_toast)
	voice.recording_changed.connect(_voice_recording_changed)
	research.log_error.connect(func(message: String): research_enabled=false; _toast(message))
	research.display_provider = _display_info
	research.sample_provider = _sample_state
	ip_input = LineEdit.new()
	ip_input.position = Vector2(452, 379)
	ip_input.size = Vector2(536, 52)
	ip_input.placeholder_text = "Host's local IP address, e.g. 192.168.1.10"
	ip_input.text = "127.0.0.1"
	ip_input.add_theme_font_size_override("font_size", 20)
	ip_input.select_all_on_focus = true
	# Must sit above the HUD layer (z 10), which draws the lobby panel.
	ip_input.z_index = 20
	add_child(ip_input)
	name_input = LineEdit.new()
	name_input.position = Vector2(452, 463)
	name_input.size = Vector2(536, 52)
	name_input.placeholder_text = "Enter your name"
	name_input.tooltip_text = "Up to 20 characters: A-Z, numbers, spaces, hyphens and apostrophes. Leave blank to use Player 1, Player 2, etc."
	name_input.max_length = NetworkSession.MAX_PLAYER_NAME_LENGTH
	name_input.add_theme_font_size_override("font_size", 20)
	name_input.z_index = 20
	add_child(name_input)
	_load_save()
	audio.set_music_enabled(music_enabled)
	audio.set_sfx_enabled(sfx_enabled)
	audio.start_music()
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo":
			test_mode = true
			_begin_shift(0)
		if arg == "--tutorial-demo":
			test_mode = true
			_begin_tutorial(false)
		if arg.begins_with("--capture="):
			_capture_later(arg.trim_prefix("--capture="))
	# 4.11: the first screen is the study information and consent. Test scripts
	# and --demo runs skip it (they then get the old first-level question).
	if not test_mode and get_tree().get_script() == null: _open_study_info("launch")
	_apply_playtest_args()
	_update_visibility()

# Local multiplayer testing (Godot: Debug > Customize Run Instances > launch arguments per instance):
#   --host            open a room straight away
#   --join=127.0.0.1  join that address straight away
#   --tile=0..3       shrink the window to a quarter of the screen in that corner; tiles 1-3 also mute the music
func _apply_playtest_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg in args:
		if arg.begins_with("--tile="):
			var tile: int = clampi(arg.trim_prefix("--tile=").to_int(), 0, 3)
			var area: Rect2i = DisplayServer.screen_get_usable_rect()
			var size := Vector2i(area.size.x / 2, area.size.y / 2)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(area.position + Vector2i((tile % 2) * size.x, (tile / 2) * size.y))
			if tile > 0:
				music_enabled = false
				audio.set_music_enabled(false)
		elif arg == "--host":
			screen = "lobby"
			network.host()
			_toast(network.status)
		elif arg.begins_with("--join="):
			screen = "lobby"
			ip_input.text = arg.trim_prefix("--join=")
			# Give the host a moment to open its room first.
			get_tree().create_timer(1.5).timeout.connect(func():
				guest_progress = sim.snapshot()
				network.join(ip_input.text)
				_toast(network.status))

func _initialize_network() -> void:
	network = NetworkSession.new()
	add_child(network)
	network.command_received.connect(_execute_command)
	network.event_received.connect(_on_remote_event)
	network.snapshot_received.connect(_receive_snapshot)
	network.message_received.connect(_toast)
	network.disconnected.connect(_network_ended)

func _start_dedicated_server() -> void:
	sim = RescueSimulation.new()
	research = ResearchLogger.new()
	add_child(research)
	_initialize_network()
	var err := network.host(true)
	if err != OK:
		printerr("Dedicated ENet startup failed: ", error_string(err))
		get_tree().quit(1)
		return
	screen = "lobby"
	print("Beacon Bay dedicated server: UDP ", network.port, "; waiting for a player to start (1-4 players).")
	print("Study files are saved on each player's own computer, not on this server.")

func _process(delta: float) -> void:
	elapsed_ui += delta
	_check_level_ready()
	if fx != null:
		fx.reduced_motion = reduced_motion
		position = Vector2(UI_OFFSET_X, 0) + fx.shake_offset()
		if screen == "results" and results_since < 0.0:
			results_since = elapsed_ui
			results_stars_played = 0
		elif screen != "results":
			results_since = -1.0
		if screen == "results" and results_since >= 0.0 and elapsed_ui - results_since >= TLX_DELAY_S:
			# The level survey first; the NASA-TLX after Level 6 follows once it is closed.
			if not _maybe_offer_level_survey(): _maybe_offer_tlx()
	toast_left = maxf(0, toast_left - delta)
	_tick_pc_check(delta)
	if network.active and network.hosting: network.set_roles_locked(screen != "lobby")
	action_feedback_left = maxf(0, action_feedback_left - delta)
	focused_unit_left = maxf(0, focused_unit_left - delta)
	if focused_unit_left<=0: focused_unit=-1
	focus_hold_left = maxf(0, focus_hold_left - delta)
	urgency_cooldown = maxf(0, urgency_cooldown - delta)
	if _simulation_active() and (not network.active or network.hosting):
		if tutorial_active:
			tutorial.tick(delta)
			_sync_tutorial()
		else:
			sim.tick(delta)
		_process_events()
		if sim.finished and not tutorial_active:
			_finish_shift()
	elif _simulation_active() and network.active and not network.hosting:
		# Guests run the same simulation between host updates so crews glide and
		# timers count down every frame; each snapshot from the host corrects it.
		sim.tick(delta * host_speed)
		sim.drain_events()
	if network.active and network.hosting:
		net_timer += delta
		if net_timer > 0.12:
			net_timer = 0
			var shared_screen := "game" if network.active and _session_screen() and sim.running else ("results" if screen == "level_survey" else screen)
			network.broadcast({"simulation": sim.net_snapshot(), "screen": shared_screen, "orders": orders, "speed": 1.0, "level_run_id": shared_level_run_id, "waiting_for_briefings": _waiting_for_briefings, "level_ready_peers": _level_ready_peers})
	if dedicated_server: return
	_sync_capture()
	if screen == "game":
		pressure_display = lerpf(pressure_display, _pressure(), 1.0-exp(-delta*3.0))
		refresh += delta
		if refresh >= 1.0 and not tutorial_active:
			refresh = 0.0
			var active_calls := _active_incidents()
			var urgent_count := 0
			for call in active_calls:
				if call.deadline < 20: urgent_count += 1
			research.update_context({"shift":sim.shift_index,"role":network.role,"active_incidents":active_calls.size(),"urgent_incidents":urgent_count,"reputation":sim.reputation})
			# Task load from this player's point of view, once a second (client feedback 01.11).
			if research.enabled and sim.running:
				var departments: Array = network.departments_for()
				research.log_event("task_state", {"departments": departments, "counts": BeaconTaskLoad.compute(sim, departments),
					"calls": BeaconTaskLoad.incidents(sim, departments), "at": sim.elapsed})
		var about_to_fail := false
		for call in _active_incidents():
			if float(call.deadline) < 10.0 and _missing_crews(call) > 0:
				about_to_fail = true
				break
		audio.set_ticking(about_to_fail and sim.running and not BeaconCampaign.is_practice(sim.shift_index) and entry_popup.is_empty())
		if not tutorial_active: save_timer += delta
		if save_timer > 15 and not network.active and not tutorial_active:
			save_timer = 0
			_save_progress(true)
		if selected >= 0 and not tutorial_active:
			var incident := _incident(selected)
			if incident.is_empty() or incident.get("status", "") not in ["active", "working"]:
				selected = -1
				selected_unit = -1
				role_filter = ""
	else:
		audio.set_ticking(false)
	# Personal multiplayer menus keep the shared gameplay pressure. Solo menus
	# hold qualification timers rather than feeding an artificial zero pressure.
	var music_shift_active := sim.running and _session_screen()
	audio.set_intensity(pressure_display if screen == "game" else _pressure())
	audio.update_music_context(delta, music_shift_active, _simulation_active() and not tutorial_active)
	for p in particles:
		p.life -= delta
		p.pos += p.velocity * delta
	particles = particles.filter(func(p): return p.life > 0)
	town.selected_id = selected
	town.tactical_mode = true
	if selected_unit >= 0:
		var chosen: Dictionary = sim.get_unit(selected_unit)
		if chosen.is_empty() or not network.owns(str(chosen.kind)) or chosen.state == "rest":
			selected_unit = -1
			role_filter = ""
	tactical_map.sim = sim
	tactical_map.selected_id = selected
	tactical_map.selected_unit_id = selected_unit
	tactical_map.role_filter = role_filter
	tactical_map.focused_unit_id = focused_unit
	var planned: Dictionary = sim.get_unit(selected_unit)
	tactical_map.withdraw_enabled = not tutorial_active and screen == "game"
	tactical_map.dispatch_enabled = not planned.is_empty() and network.owns(str(planned.kind)) and sim._unit_available(planned)
	tactical_map.owned_kinds = network.departments_for()
	var owners: Dictionary = {}
	if network.active:
		for kind in DEPARTMENTS:
			if not network.owns(kind):
				var owner: int = network.owner_of(kind)
				owners[kind] = _short(network.player_label(owner), 10) if owner > 0 else "?"
	tactical_map.owner_labels = owners
	if tutorial_active:
		var planned_crew: Dictionary=sim.get_unit(selected_unit)
		tactical_map.dispatch_enabled = not planned_crew.is_empty() and tutorial.can_action("dispatch",{"incident_id":selected,"kind":planned_crew.get("kind",""),"unit_id":selected_unit})
	tactical_map.tutorial_active = tutorial_active
	tactical_map.reduced_motion = reduced_motion
	var blocked: Array[Rect2] = []
	if screen=="game":
		if _minimap_shown(): blocked.append(MINIMAP_PANEL)
		elif minimap_hidden and not _is_map_overview(): blocked.append(MINIMAP_SHOW)
		blocked.append(Rect2(-70, 10, 122, 50))
		blocked.append(_hud_rect())
		blocked.append(Rect2(VIEW.position.x, CREW_BAR.position.y - 4, VIEW.size.x, VIEW.end.y - CREW_BAR.position.y + 4))
		if _withdraw_control_visible(): blocked.append(UNIT_CONTROL_RECT)
	if field_focus.visible: blocked.append(Rect2(field_focus.position, FOCUS_RECT.size))
	if tutorial_overlay.visible: blocked.append(Rect2(tutorial_overlay.position,tutorial_overlay.panel_size))
	if not entry_popup.is_empty() or _waiting_for_briefings: blocked.append(VIEW)
	tactical_map.occlusions = blocked
	town.reduced_motion = reduced_motion
	town.interpolate_units = network.active and not network.hosting
	field_focus.selected_id = focus_hold_id if focus_hold_left>0 else selected
	field_focus.reduced_motion = reduced_motion
	tutorial_overlay.reduced_motion = reduced_motion
	_update_visibility()
	map_overlay.queue_redraw()
	hud.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_map_gesture()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if tutorial_active: _end_tutorial(false,false)
		if sim != null:
			_save_progress(screen in ["game","pause","help"] or (screen=="settings" and previous_screen=="pause"))
		_stop_capture()
		_quit_game()

## Close the microphone, then quit two frames later. Quitting in the same frame
## let Windows' audio driver (WASAPI) query a capture buffer that was already
## gone: "WASAPI: GetBufferSize error" in the console (4.11). Harmless either way:
## voice files are finalised by voice.shutdown() before this.
var _quitting := false
func _quit_game() -> void:
	if _quitting: return
	_quitting = true
	if voice != null: voice.shutdown()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func _update_visibility() -> void:
	if dedicated_server: return
	if screen != "game": _reset_map_gesture()
	title_art.visible = screen == "title"
	map_clip.visible = screen == "game"
	town.process_mode = Node.PROCESS_MODE_ALWAYS if screen == "game" else Node.PROCESS_MODE_DISABLED
	field_focus.visible = screen=="game" and focus_open and (selected>=0 or focus_hold_left>0)
	if tutorial_active:
		field_focus.visible = screen=="game" and bool(tutorial.current().get("show_focus",false))
	field_focus.process_mode = Node.PROCESS_MODE_ALWAYS if field_focus.visible else Node.PROCESS_MODE_DISABLED
	map_overlay.visible = screen=="game"
	if tactical_map.visible and screen!="game": tactical_map.clear_hover()
	tactical_map.visible = screen=="game" and entry_popup.is_empty() and not _waiting_for_briefings
	tutorial_overlay.visible = tutorial_active and screen=="game"
	ip_input.visible = screen == "lobby" and not network.active
	name_input.visible = ip_input.visible
	sound_settings.visible = screen == "settings" and settings_tab == "sounds"
	var show_devices: bool = screen == "settings" and settings_tab == "devices"
	if show_devices and not device_pickers.visible: device_pickers.refresh() # new headset plugged in meanwhile
	device_pickers.visible = show_devices
	if tlx_form != null: tlx_form.visible = screen == "tlx"
	if dywa_form != null: dywa_form.visible = screen == "level_survey" and survey_step in ["dywa", "moments"]
	if wat_form != null: wat_form.visible = screen == "level_survey" and survey_step in ["wat1", "wat2"]

func _draw_all(canvas: CanvasItem) -> void:
	cv = canvas
	buttons.clear()
	if screen not in ["game", "title"]: cv.draw_rect(Rect2(-UI_OFFSET_X, 0, 1600, 900), INK)
	match screen:
		"title": _draw_title()
		"campaign": _draw_campaign()
		"lobby": _draw_lobby()
		"settings": _draw_settings()
		"tlx": _draw_tlx()
		"level_survey": _draw_level_survey()
		"study_info": _draw_study_info()
		"game", "pause", "results", "help":
			_draw_game()
			if screen != "game": buttons.clear()
			if screen == "pause": _draw_pause()
			if screen == "results": _draw_results()
			if screen == "help": _draw_help()
	if withdraw_prompt and screen in ["title", "settings", "results"]: _draw_withdraw_prompt()
	elif withdraw_prompt: withdraw_prompt = false
	if leave_prompt and screen == "results": _draw_leave_prompt()
	elif leave_prompt: leave_prompt = false # the screen changed underneath (e.g. the host started a level)
	if toast_left > 0 and screen != "title":
		var width: float = minf(1040, font.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56)
		_panel(Rect2((1440-width)/2, 104, width, 40), Color(INK, 0.8), TEAL)
		_text(toast_text, Vector2((1440-width)/2 + 28, 130), 16, CREAM)
	for p in particles:
		cv.draw_rect(Rect2(p.pos, Vector2(5,5)), Color(p.color, clampf(p.life, 0, 1)))
	if show_perf:
		var line: String = "%d FPS" % Engine.get_frames_per_second()
		if network.active and not network.hosting:
			line += "   ping %d ms   host updates every %d ms" % [network.round_trip_ms(), roundi(_snapshot_gap_ms)]
		elif network.active:
			line += "   hosting"
		_panel(Rect2(-64, 70, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24, 30), Color(INK, 0.8), TEAL)
		_text(line, Vector2(-52, 91), 15, CREAM)
	if screen == "game" and (not entry_popup.is_empty() or _waiting_for_briefings): _draw_entry_popup()

func _draw_title() -> void:
	for i in range(72):
		var opacity := 0.84 * pow(1.0 - float(i)/72.0, 1.1)
		cv.draw_rect(Rect2(VIEW.position.x + i * 15, 0, 15, 900), Color(0.035,0.13,0.17,opacity))
	_text("A LITTLE TOWN. A BIG RESPONSIBILITY.", Vector2(74, 178), 16, GOLD)
	_text("BEACON", Vector2(65, 277), 88, CREAM)
	_text("BAY", Vector2(65, 361), 88, CREAM)
	cv.draw_rect(Rect2(74, 395, 72, 4), CORAL)
	_text("Keep the light on.", Vector2(74, 441), 28, CREAM)
	_button("play", "CONTINUE" if unlocked > 0 or has_resume else "PLAY SOLO", Rect2(74, 497, 280, 64), TEAL, INK)
	_button("co_op", "PLAY WITH FRIENDS", Rect2(74, 575, 280, 54), Color(0.08,0.20,0.25,0.94), CREAM)
	_button("tutorial", "MEET THE CREW · TUTORIAL", Rect2(74, 643, 280, 48), Color(0.08,0.20,0.25,0.94), GOLD, 14)
	_button("tlx_title", "SURVEY · NASA-TLX", Rect2(74, 705, 280, 44), Color(0.08,0.20,0.25,0.94), GOLD, 14)
	# 4.11 (Andrei): WITHDRAW MY DATA lives on the main menu, shown while the
	# last session can be withdrawn; SETTINGS / QUIT move down one row.
	var bottom := 763
	if _can_withdraw():
		_button("withdraw_open", "WITHDRAW MY DATA", Rect2(74, 763, 280, 44), Color(0.08,0.20,0.25,0.94), CORAL, 14)
		bottom = 821
	_button("settings", "SETTINGS", Rect2(74, bottom, 133, 44), Color(0.08,0.20,0.25,0.86), CREAM, 15)
	_button("quit", "QUIT", Rect2(221, bottom, 133, 44), Color(0.08,0.20,0.25,0.86), CREAM, 15)
	if bottom == 763: _text("SOLO / 2–4 PLAYER CO-OP", Vector2(74, 835), 13, CREAM)
	
	if not reduced_motion:
		for i in range(22):
			var px := fmod(i * 97.0 + elapsed_ui * 5.0, 1400.0)
			var py := 690 + sin(i * 17.0 + elapsed_ui * 0.2) * 150
			cv.draw_rect(Rect2(px, py, 3, 2), Color(1,0.91,0.64,0.2 + sin(elapsed_ui+i)*0.12))

func _hud_rect() -> Rect2:
	var width: float = 970.0 if network.active else 830.0 # +110 for the scout counter (playtest 19.10)
	return Rect2(VIEW.position.x + (VIEW.size.x - width) / 2.0, 8, width, 52)

func _draw_game() -> void:
	if screen != "game":
		cv.draw_rect(VIEW, INK)
	var bar: Rect2 = _hud_rect()
	_panel(bar, Color(INK, 0.62), Color(CREAM, 0.12))
	var x: float = bar.position.x + 18
	if network.active:
		var mine: Array = network.departments_for()
		_text("YOU", Vector2(x, 24), 10, MUTED)
		var bx: float = x
		for kind in mine:
			_symbol(kind, Vector2(bx + 8, 42), KIND_COLOR[kind], 0.5)
			bx += 22
		if mine.size() >= DEPARTMENTS.size(): _text("ALL", Vector2(x, 48), 16, CREAM)
		x += 130
	_text("RESCUED", Vector2(x, 26), 10, MUTED)
	# The counter counts up and jumps when rescue icons land on it.
	var shown_rescued: int = roundi(fx.displayed_rescued) if fx != null else sim.rescued
	var punch: float = fx.counter_punch if fx != null and not reduced_motion else 0.0
	rescued_anchor = Vector2(x + 28, 42)
	_text("%d / %d" % [shown_rescued, sim.target] if not tutorial_active and not BeaconCampaign.is_practice(sim.shift_index) else str(shown_rescued), Vector2(x, 50 + punch * 3), 22 + int(punch * 8), GOLD.lerp(CREAM if sim.rescued < sim.target else TEAL, 1.0 - punch))
	x += 120
	_text("COMMUNITY", Vector2(x, 26), 10, MUTED)
	_bar(Rect2(x, 36, 140, 10), sim.reputation / 100.0, TEAL if sim.reputation > sim.minimum_confidence + 10 else CORAL)
	cv.draw_rect(Rect2(x + 140 * sim.minimum_confidence / 100.0 - 1, 32, 2, 18), CREAM)
	_text("%d%%" % sim.reputation, Vector2(x + 148, 47), 16, CREAM)
	x += 210
	_text("TIME", Vector2(x, 26), 10, MUTED)
	_text("PRACTICE" if BeaconCampaign.is_practice(sim.shift_index) else ("--:--" if tutorial_active else _time(sim.duration - sim.elapsed)), Vector2(x, 50), 17 if BeaconCampaign.is_practice(sim.shift_index) else 22, GOLD)
	x += 90
	var boost := Rect2(x, 14, 136, 40)
	var boost_ready: bool = sim.special_cooldown <= 0
	_button("special", "", boost, Color(PANEL_LIGHT, 0.85) if boost_ready else Color(PANEL, 0.6), GOLD)
	var label: String = "SPEED BOOST"
	var lw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_text(label, boost.position + Vector2((boost.size.x - lw) / 2, 19), 14, GOLD if boost_ready else MUTED)
	var sub: String = "SPACE" if boost_ready else "ready in %ds" % ceili(sim.special_cooldown)
	var sw: float = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_text(sub, boost.position + Vector2((boost.size.x - sw) / 2, 34), 10, MUTED)
	_draw_scout_counter(Rect2(boost.end.x + 10, 14, 100, 40))
	_button("help", "?", Rect2(bar.end.x - 102, 16, 40, 36), Color(PANEL_LIGHT, 0.85), CREAM, 18)
	_button("pause", "II", Rect2(bar.end.x - 54, 16, 40, 36), Color(PANEL_LIGHT, 0.85), CREAM, 16)
	_draw_hazard_strip(bar)
	_draw_map_tools()
	_draw_capture_status()
	_draw_crew_cards()
	_draw_unit_control()

# Shared field team (Q / SCOUT on a ? call): shows how long until the next
# scout is possible, so players don't have to try and read a denial toast.
func _draw_scout_counter(rect: Rect2) -> void:
	var left: float = maxf(0.0, float(sim.scout_cooldown))
	var ready: bool = left <= 0.0
	_panel(rect, Color(PANEL_LIGHT, 0.85) if ready else Color(PANEL, 0.6))
	var label := "SCOUT"
	var lw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_text(label, rect.position + Vector2((rect.size.x - lw) / 2, 19), 14, GOLD if ready else MUTED)
	var sub: String = "Q · READY" if ready else "ready in %ds" % ceili(left)
	var sw: float = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_text(sub, rect.position + Vector2((rect.size.x - sw) / 2, 32), 10, TEAL if ready else MUTED)
	if not ready:
		_bar(Rect2(rect.position + Vector2(8, rect.size.y - 5), Vector2(rect.size.x - 16, 2)), 1.0 - left / maxf(0.1, sim.scout_cooldown_total()), GOLD)

const HAZARD_TINT := {"blackout": Color("bda6ff"), "sandstorm": Color("f0b36b"), "squall": Color("9fc4e0"), "flood": Color("9fd3ff")}

# Level hazards at a glance, right under the top bar: what is happening now and
# what is coming next (playtest 14.10: the bridge floods were easy to miss).
func _draw_hazard_strip(bar: Rect2) -> void:
	if tutorial_active or not sim.has_method("current_hazards"): return
	var lines: Array[Dictionary] = []
	for item: Dictionary in sim.upcoming_hazards():
		lines.append({"text": "⚠ %s IN %ds" % [str(item.title).to_upper(), ceili(float(item["in"]))], "type": item.type, "soon": true})
	for item: Dictionary in sim.current_hazards():
		lines.append({"text": "%s · %ds" % [str(item.title).to_upper(), ceili(float(item.remaining))], "type": item.type, "soon": false})
	if lines.is_empty(): return
	# One line under the bar (a second row would hide behind the toast): the
	# most urgent item first, then up to two more in smaller type.
	var parts: Array[Dictionary] = []
	var total: float = 30.0
	for index: int in range(mini(3, lines.size())):
		var line: Dictionary = lines[index]
		var size: int = 15 if index == 0 else 12
		var text: String = str(line.text)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		parts.append({"text": text, "size": size, "w": w, "type": line.type, "soon": line.soon})
		total += w + (24.0 if index > 0 else 0.0)
	var rect := Rect2(bar.get_center().x - total * 0.5, bar.end.y + 6, total, 26)
	var first: Dictionary = parts[0]
	var pulse: float = 0.0 if reduced_motion or not bool(first.soon) else (sin(elapsed_ui * 8.0) + 1.0) * 0.5
	_panel(rect, Color(INK, 0.9), Color(HAZARD_TINT.get(str(first.type), GOLD), 0.55 + 0.45 * pulse))
	var x: float = rect.position.x + 15.0
	for index: int in range(parts.size()):
		var part: Dictionary = parts[index]
		if index > 0:
			cv.draw_rect(Rect2(x + 9, rect.position.y + 7, 2, 12), Color(CREAM, 0.3))
			x += 24.0
		var tint: Color = HAZARD_TINT.get(str(part.type), GOLD)
		_text(str(part.text), Vector2(x, rect.position.y + (18 if index == 0 else 17)), int(part.size), tint if bool(part.soon) or index == 0 else CREAM)
		x += float(part.w)

func _pill(rect: Rect2, text: String, color: Color) -> void:
	var pulse: float = 0.0 if reduced_motion else (sin(elapsed_ui * 6.0) + 1.0) * 0.5
	_panel(rect, Color(INK, 0.7), Color(color, 0.6 + 0.4 * pulse))
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	_text(text, rect.position + Vector2((rect.size.x - width) / 2, 23), 15, color)

func _need_chips(call: Dictionary, origin: Vector2, size: float = 18.0) -> void:
	var x: float = origin.x
	for kind in DEPARTMENTS:
		var needed: int = int(call.needs.get(kind,0))
		if needed<=0: continue
		var covered: bool = _assigned_count(call,kind)>=needed
		var chip := Rect2(Vector2(x, origin.y), Vector2(size, size))
		cv.draw_rect(chip, KIND_COLOR[kind] if covered else INK)
		cv.draw_rect(chip, KIND_COLOR[kind], false, 1)
		_symbol(kind, chip.get_center(), INK if covered else KIND_COLOR[kind], size / 34.0)
		x += size + 4



func _pressure() -> float:
	if sim.has_method("pressure_level"):
		return float(sim.call("pressure_level"))
	return clampf(float(_active_incidents().size())/6.0,0,1)

func _draw_pressure_meter() -> void:
	var level: String = "STEADY" if pressure_display<.34 else ("BUSY" if pressure_display<.65 else "CRITICAL")
	var color: Color = TEAL if pressure_display<.34 else (GOLD if pressure_display<.65 else CORAL)
	_text("TOWN PRESSURE",Vector2(805,109),10,MUTED)
	_text(level,Vector2(994,109),10,color)
	for i in range(20):
		cv.draw_rect(Rect2(805+i*13,117,10,7),color if float(i)/20.0<pressure_display else PANEL_LIGHT)

func _draw_map_overlay(canvas: Node2D) -> void:
	if screen!="game": return
	if tutorial_active:
		_draw_tutorial_highlight(canvas)

func _focus_button_rect() -> Rect2:
	return Rect2(field_focus.position+Vector2(FOCUS_RECT.size.x-65,7),Vector2(57,24)) if field_focus.visible else Rect2(40,724,185,34)

func _map_occluded(point: Vector2) -> bool:
	if _withdraw_control_visible() and UNIT_CONTROL_RECT.has_point(point): return true
	if _minimap_shown() and MINIMAP_PANEL.has_point(point): return true
	if tutorial_overlay.visible and tutorial_overlay.blocks_point(point + global_position): return true
	if field_focus.visible and Rect2(field_focus.position,FOCUS_RECT.size).has_point(point): return true
	return false

func _overlay_button(canvas: Node2D, caption: String, rect: Rect2) -> void:
	var hover: bool = rect.has_point(get_local_mouse_position())
	canvas.draw_style_box(_style(PANEL_LIGHT.lightened(.15) if hover else PANEL_LIGHT),rect)
	canvas.draw_string(font,rect.position+Vector2(8,rect.size.y*.5+4),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11,CREAM)



func _missing_crews(call: Dictionary) -> int:
	var count := 0
	for kind in DEPARTMENTS:
		count += maxi(0, int(call.needs.get(kind,0)) - _assigned_count(call,kind))
	return count

func _crew_on_scene(call: Dictionary) -> bool:
	for unit in sim.units:
		if int(unit.target)==int(call.id) and unit.state=="working" and bool(unit.get("assignment_suitable",true)): return true
	return false

# Esc and the card's CLOSE button: close the open call card completely, in
# one press, whatever else is selected (Andrei, 30.10). Before, Esc first only
# dropped a selected crew, left a card the mouse was over open as a hover
# preview, and kept a just-resolved call's close-up for 2.2 s.
func _close_call_card(keep_crew: bool = false) -> void:
	var closing: int = selected if selected >= 0 else tactical_map.hovered_incident_id
	selected = -1
	if not keep_crew: selected_unit = -1
	role_filter = ""
	focused_unit = -1
	focus_hold_left = 0
	tactical_map.selected_id = -1
	tactical_map.dismiss_call(closing)

func _call_card_open() -> bool:
	var hover_preview: bool = tactical_map.hovered_incident_id >= 0 and tactical_map.hovered_incident_id != tactical_map.dismissed_incident_id
	return selected >= 0 or selected_unit >= 0 or focus_hold_left > 0 or hover_preview

func _clear_selection() -> void:
	if selected_unit>=0:
		selected_unit=-1
	else:
		selected=-1
	role_filter=""
	focused_unit=-1

# Number keys pick a free crew of that department (the fastest one to the selected call).
# Number keys: with the mouse over a call (or a call selected) they SEND the nearest free crew of that
# department straight there. With no call targeted they just pick that crew.
func _pick_department(kind: String) -> void:
	if not network.owns(kind):
		var owner: int = network.owner_of(kind)
		_toast("%s crews belong to %s." % [str(NetworkSession.DEPARTMENT_NAMES.get(kind,kind)), network.player_label(owner) if owner>0 else "a teammate"])
		return
	if int(tactical_map.hovered_road_id)>=0:
		_clear_road_with(int(tactical_map.hovered_road_id), kind)
		return
	var target: int = int(tactical_map.hovered_incident_id) if int(tactical_map.hovered_incident_id)>=0 else selected
	var call: Dictionary = _incident(target)
	var best: int = -1
	var best_eta: float = INF
	if not call.is_empty() and call.get("status","") in ["active","working"] and not bool(call.get("discovered", true)) and not tutorial_active:
		selected=target
		_toast("Unconfirmed call: scout it first (SCOUT button on its card, or Q).")
		return
	if not call.is_empty() and call.get("status","") in ["active","working"]:
		for option: Dictionary in sim.dispatch_options(target):
			if str(option.kind)==kind and float(option.eta)<best_eta:
				best_eta=float(option.eta); best=int(option.unit_id)
		if best<0:
			_toast("No %s crew is free right now." % str(NetworkSession.DEPARTMENT_NAMES.get(kind,kind)).to_lower())
			return
		selected=target
		_command("dispatch",{"incident_id":target,"kind":kind,"unit_id":best})
		return
	for unit in sim.units:
		if unit.kind==kind and unit.state in ["idle","return"] and sim.elapsed>=float(unit.get("dispatch_guard_until",0.0)) and sim.elapsed>=float(unit.get("divert_after",0.0)):
			best=int(unit.id); break
	if best<0:
		_toast("No %s crew is free right now." % str(NetworkSession.DEPARTMENT_NAMES.get(kind,kind)).to_lower())
		return
	_select_unit(best)

# Road events: pick a crew of the department shown on the road (POL jam, ENG debris, FIRE road fire, MED accident), then click the road.
func _select_road_event(road_id: int) -> void:
	if screen != "game": return
	var road: Dictionary = sim.get_road_event(road_id)
	if road.is_empty() or str(road.status) not in ["active","clearing"]: return
	var kind: String = str(road.clear_kind)
	if kind.is_empty():
		_toast("Nobody can clear a %s. Send crews around it, or wait until it passes." % str(road.type))
		return
	var who: String = str(NetworkSession.DEPARTMENT_NAMES.get(kind,kind))
	if int(road.assigned_unit)>=0:
		var crew_on_it: Dictionary = sim.get_unit(int(road.assigned_unit))
		_toast("%s is already on %s." % [crew_on_it.get("crew_name","A crew"), road.street])
		return
	if selected_unit>=0:
		var crew: Dictionary = sim.get_unit(selected_unit)
		if not crew.is_empty() and crew.state not in ["idle", "return"]:
			_toast("Withdraw this crew from its current assignment first.")
			return
		if str(crew.get("kind",""))!=kind:
			_toast("Only %s can clear %s. %s" % [who, road.street, ("Ask %s." % network.player_label(network.owner_of(kind))) if network.active and not network.owns(kind) else "Pick one of their crews."])
			return
		_command("clear_road",{"road_event_id":road_id,"kind":kind,"unit_id":selected_unit})
		return
	if network.owns(kind):
		_toast("Pick a %s crew, then click %s to clear it." % [who.to_lower(), road.street])
	else:
		_toast("%s can clear %s — ask %s over voice." % [who, road.street, network.player_label(network.owner_of(kind)) if network.owner_of(kind)>0 else "your team"])

func _clear_road_with(road_id: int, kind: String) -> void:
	var road: Dictionary = sim.get_road_event(road_id)
	if road.is_empty() or str(road.clear_kind).is_empty(): return
	if kind!=str(road.clear_kind):
		_toast("Only %s can clear %s." % [str(NetworkSession.DEPARTMENT_NAMES.get(road.clear_kind,road.clear_kind)), road.street])
		return
	var best: int = -1
	var best_eta: float = INF
	var center: Vector2 = sim.road_event_center(road)
	for unit in sim.units:
		if unit.kind==kind and unit.state in ["idle","return"] and sim.elapsed>=float(unit.get("dispatch_guard_until",0.0)) and sim.elapsed>=float(unit.get("divert_after",0.0)):
			var eta: float = float(sim._best_route(unit, unit.pos, center).eta)
			if eta<best_eta: best_eta=eta; best=int(unit.id)
	if best<0:
		_toast("No %s crew is free right now." % str(NetworkSession.DEPARTMENT_NAMES.get(kind,kind)).to_lower())
		return
	_command("clear_road",{"road_event_id":road_id,"kind":kind,"unit_id":best})

func _cached_dispatch_options(target: int) -> Array:
	var now := Time.get_ticks_msec()
	if sim != _route_cache_sim or target != _route_cache_target or now >= _route_cache_until:
		_route_cache = sim.dispatch_options(target)
		_route_cache_sim = sim
		_route_cache_target = target
		_route_cache_until = now + 100
	return _route_cache

func _selected_plan() -> Dictionary:
	if selected<0 or selected_unit<0: return {}
	for option: Dictionary in _cached_dispatch_options(selected):
		if int(option.unit_id)==selected_unit: return option
	return {}

func _select_unit(id: int) -> void:
	if screen!="game": return
	var unit: Dictionary = sim.get_unit(id)
	if unit.is_empty(): return
	if not network.owns(str(unit.kind)):
		var owner: int = network.owner_of(str(unit.kind))
		_toast("%s is a %s crew. %s commands them — ask over voice." % [unit.get("crew_name",unit.name),str(NetworkSession.DEPARTMENT_NAMES.get(unit.kind,unit.kind)).to_lower(),network.player_label(owner) if owner>0 else "Nobody"])
		return
	if selected_unit==id:
		selected_unit=-1
		if not tutorial_active: research.log_event("crew_deselected", {"unit_id": id, "kind": str(unit.kind), "reason": "toggled", "selected_incident_id": selected, "at": sim.elapsed})
		return
	if unit.state not in ["idle","return"] and (tutorial_active or not sim.can_withdraw(id)):
		_toast("%s is resting. Pick another crew." % unit.get("crew_name",unit.name))
		return
	var wait_left: float = maxf(float(unit.get("divert_after",0.0)),float(unit.get("dispatch_guard_until",0.0))) - sim.elapsed
	if unit.state in ["idle", "return"] and wait_left>0:
		_toast("%s can take another call in %ds." % [unit.get("crew_name",unit.name),ceili(wait_left)])
		return
	if tutorial_active and not tutorial.can_action("select_unit",{"unit_id":id,"incident_id":selected,"kind":unit.kind}): return
	var replaced := selected_unit
	selected_unit=id
	focused_unit=-1
	focused_unit_left=0
	if tutorial_active:
		tutorial.on_action("select_unit",{"unit_id":id,"incident_id":selected,"kind":unit.kind})
		_sync_tutorial()
	else:
		research.log_event("crew_selected", {"unit_id": id, "kind": str(unit.kind), "unit_state": str(unit.state),
			"selected_incident_id": selected, "replaced_unit_id": replaced, "at": sim.elapsed})
	audio.play_cue("select")

func _plan_kind(kind: String) -> void:
	
	if screen!="game" or kind not in DEPARTMENTS: return
	if tutorial_active and not tutorial.can_action("plan:"+kind,{"incident_id":selected,"kind":kind}):
		_toast(str(tutorial.current().objective))
		return
	if not tutorial_active and selected_unit >= 0:
		research.log_event("crew_deselected", {"unit_id": selected_unit, "kind": str(sim.get_unit(selected_unit).get("kind", "")), "reason": "department_filter", "selected_incident_id": selected, "at": sim.elapsed})
	role_filter = kind
	selected_unit=-1
	focused_unit=-1
	focused_unit_left=0
	if not tutorial_active: research.log_event("department_filter", {"kind": kind, "selected_incident_id": selected, "at": sim.elapsed})
	if tutorial_active:
		tutorial.on_action("plan:"+kind,{"incident_id":selected,"kind":kind})
		_sync_tutorial()
	tactical_map.role_filter=role_filter
	tactical_map.selected_unit_id=-1
	tactical_map.refresh()

func _locate_unit(id: int) -> void:
	if screen!="game": return
	var unit: Dictionary=sim.get_unit(id)
	if unit.is_empty(): return
	if tutorial_active and not tutorial.can_action("plan:"+str(unit.kind),{"incident_id":selected,"kind":unit.kind}): return
	_center_map(unit.pos)
	role_filter=str(unit.kind)
	focused_unit=id
	focused_unit_left=5.0
	selected_unit=-1
	tactical_map.role_filter=role_filter
	tactical_map.focused_unit_id=id
	tactical_map.selected_unit_id=-1
	tactical_map.refresh()

func _dispatch_selected() -> void:
	var unit: Dictionary = sim.get_unit(selected_unit)
	if not unit.is_empty() and unit.state not in ["idle", "return"]:
		_toast("Withdraw this crew from its current assignment first.")
		return
	if selected<0 or unit.is_empty():
		_toast("Pick a crew, then click a call.")
		return
	_command("dispatch",{"incident_id":selected,"kind":unit.kind,"unit_id":selected_unit})

func _withdraw_control_visible() -> bool:
	return screen == "game" and not tutorial_active and sim.can_withdraw(selected_unit) and network.owns(str(sim.get_unit(selected_unit).get("kind", "")))

func _draw_unit_control() -> void:
	if not _withdraw_control_visible(): return
	var unit: Dictionary = sim.get_unit(selected_unit)
	_panel(UNIT_CONTROL_RECT, Color(INK, 0.94), KIND_COLOR[unit.kind])
	_text("%s · %s" % [unit.get("crew_name", unit.name), KIND_SHORT[unit.kind]], UNIT_CONTROL_RECT.position + Vector2(16, 25), 18, CREAM)
	_text("Leave this assignment and return to standby.", UNIT_CONTROL_RECT.position + Vector2(16, 49), 14, MUTED)
	_button("withdraw:%d" % unit.id, "WITHDRAW  [V]", Rect2(UNIT_CONTROL_RECT.position + Vector2(438, 14), Vector2(166, 40)), CORAL, INK, 15)

func _draw_crew_cards() -> void:
	var gap: float = 8.0
	var width: float = (CREW_BAR.size.x - gap * (DEPARTMENTS.size() - 1)) / DEPARTMENTS.size()
	for i in range(DEPARTMENTS.size()):
		var kind: String = DEPARTMENTS[i]
		var rect := Rect2(CREW_BAR.position.x + i * (width + gap), CREW_BAR.position.y, width, CREW_BAR.size.y)
		var mine: bool = network.owns(kind)
		_panel(rect, Color(INK, 0.66), Color(KIND_COLOR[kind], 0.9) if mine and network.active else Color(CREAM, 0.12))
		_symbol(kind, rect.position + Vector2(14, 14), KIND_COLOR[kind], 0.42)
		var owner_text: String = KIND_NAME[kind]
		if network.active:
			var owner: int = network.owner_of(kind)
			owner_text = "%s · %s" % [KIND_NAME[kind], "YOU" if mine else (network.player_label(owner).to_upper() if owner>0 else "—")]
		_text(owner_text, rect.position + Vector2(28,18), 10, CREAM if mine and network.active else MUTED)
		var total := 0
		for unit in sim.units:
			if unit.kind == kind: total += 1
		var available := _available_units(kind)
		# 2.11 (Andrei): teammates' crew status is hidden; ask them over voice.
		var hidden_status: bool = network.active and not mine
		if not hidden_status: _text("%d/%d READY" % [available,total], rect.position + Vector2(rect.size.x - 78,18), 10, TEAL if available>0 else GOLD)
		var idx := 0
		var slot: float = (rect.size.x - 12) / maxi(1,total)
		for unit in sim.units:
			if unit.kind != kind: continue
			var x: float = 8 + idx * slot
			var card_area := Rect2(rect.position + Vector2(x - 2, 22), Vector2(slot - 4, 34))
			buttons.append({"id":"unit:%d" % unit.id,"rect":card_area})
			if int(unit.id)==selected_unit:
				cv.draw_rect(card_area, Color(GOLD, 0.18))
				cv.draw_rect(card_area, GOLD, false, 2)
			if fx != null and fx.card_pulse.has(int(unit.id)) and not hidden_status:
				# Just dispatched: the card flashes in the department colour.
				var pulse: float = clampf(float(fx.card_pulse[int(unit.id)]) / 0.7, 0.0, 1.0)
				cv.draw_rect(card_area.grow(3.0 * pulse), Color(KIND_COLOR[kind], 0.35 * pulse))
				cv.draw_rect(card_area.grow(3.0 * pulse), Color(KIND_COLOR[kind], pulse), false, 2)
			ResponderArt.draw_portrait_rect(cv, Rect2(rect.position + Vector2(x, 23), Vector2(28, 32)), kind)
			_text(_short(str(unit.get("crew_name",unit.name)),8), rect.position + Vector2(x + 34, 38), 13, CREAM)
			var status: String = {"idle":"READY","travel":"EN ROUTE","working":"ON SCENE","return":"RETURNING","rest":"RESTING","clearing":"CLEARING"}.get(unit.state,str(unit.state).to_upper())
			if unit.state=="travel": status="ARRIVE %ds" % ceili(sim.unit_eta(unit))
			var ready_in: float = maxf(float(unit.get("divert_after",0.0)),float(unit.get("dispatch_guard_until",0.0))) - sim.elapsed
			if unit.state in ["idle","return"] and ready_in>0: status="READY IN %ds" % ceili(ready_in)
			if hidden_status: status = "TEAMMATE"
			_text(status, rect.position + Vector2(x + 34, 52), 10, MUTED if hidden_status else (KIND_COLOR[kind] if unit.state in ["travel","working","clearing"] else MUTED))
			idx += 1

func _draw_campaign() -> void:
	# Every level occupies the same grid, in play order, including practice.
	# Coastline contours add a little depth without competing with the cards.
	for radius in [270.0, 318.0, 366.0, 414.0]:
		cv.draw_arc(Vector2(1420, -140), radius, 0, TAU, 80, Color(TEAL, .045), 1.0, true)
	_text("BEACON BAY  /  YOUR NEXT WATCH", Vector2(40, 65), 13, TEAL)
	_button("title", "<  BACK", Rect2(1286, 36, 114, 40), PANEL, CREAM, 13)
	_text("A little town. Your next chapter.", Vector2(38, 135), 42, CREAM)
	_text("Practice at the harbor, then take on the bay one shift at a time.", Vector2(40, 173), 17, MUTED)
	cv.draw_line(Vector2(40, 200), Vector2(1400, 200), Color(TEAL, .14), 1)
	var levels: Array[int] = [BeaconCampaign.PRACTICE_INDEX, 0, 1, 2, 3, 4, 5]
	for slot in range(levels.size()):
		var area := Rect2(40 + (slot % 4) * 346, 224 + (slot / 4) * 276, 322, 252)
		_draw_campaign_card(area, levels[slot])
	_draw_campaign_return_card(Rect2(1078, 500, 322, 252))
	_text("Progress is saved automatically.", Vector2(40, 802), 14, MUTED)
	_text("SOLO CAMPAIGN", Vector2(1250, 802), 12, Color(MUTED, .7))

func _draw_campaign_card(area: Rect2, index: int) -> void:
	var practice := BeaconCampaign.is_practice(index)
	var data: Dictionary = BeaconCampaign.shift_data(index)
	# All six levels are open in solo too, as in co-op (Andrei, 30.10): a team
	# can move on after a lost level. "UP NEXT" still marks campaign progress.
	var is_open := true
	var complete := not practice and best_scores.has(str(index))
	var accent: Color = TEAL if practice else [Color("95cdb4"), GOLD, BLUE, VIOLET, Color("e6b183"), CORAL][index]
	var hover := area.has_point(get_local_mouse_position()) and is_open
	var background := Color("244955") if hover else Color("1b3943")
	_panel(Rect2(area.position + Vector2(0, 5), area.size), Color("0a2028"))
	_panel(area, background, Color(accent, .75 if hover else .16))
	var picture := Rect2(area.position + Vector2(10, 10), Vector2(area.size.x - 20, 116))
	_draw_campaign_postcard(picture, index)
	if not is_open: cv.draw_rect(picture, Color(INK, .48))
	var number_plate := Rect2(area.position + Vector2(20, 20), Vector2(45, 32))
	_panel(number_plate, Color(INK, .88))
	_text("%02d" % BeaconCampaign.level_number(index), number_plate.position + Vector2(11, 23), 18, CREAM if is_open else MUTED)
	var tag := "PRACTICE" if practice else ("COMPLETED" if complete else ("UP NEXT" if index == unlocked else ""))
	if not tag.is_empty():
		var width: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 20
		var badge := Rect2(area.end.x - width - 20, area.position.y + 22, width, 26)
		_panel(badge, Color(INK, .88))
		_text(tag, badge.position + Vector2(10, 18), 10, accent)
	elif not is_open:
		_draw_campaign_lock(area.position + Vector2(area.size.x - 36, 34), Color(CREAM, .85))
	_text(str(data.title).capitalize(), area.position + Vector2(20, 159), 23, CREAM if is_open else Color("a5b9ba"))
	var themes: Array[String] = ["A calm morning", "Festival streets", "A river, three bridges", "Keep the lights on", "Shifting sands", "One last watch"]
	_text("Learn at your own pace" if practice else themes[index], area.position + Vector2(20, 183), 14, MUTED)
	cv.draw_line(area.position + Vector2(20, 201), area.position + Vector2(area.size.x - 20, 201), Color(MUTED, .16), 1)
	_text("2:30  ·  No pressure" if practice else ("5:30  ·  %d to rescue" % int(data.target)), area.position + Vector2(20, 231), 12, MUTED)
	var action := "PLAY" if practice else ("REPLAY" if complete else "START")
	if is_open:
		_text(action, area.position + Vector2(area.size.x - 91, 231), 12, accent)
		var arrow := area.position + Vector2(area.size.x - 26, 226)
		cv.draw_line(arrow - Vector2(10, 0), arrow, accent, 1.5, true)
		cv.draw_polyline(PackedVector2Array([arrow + Vector2(-4, -4), arrow, arrow + Vector2(-4, 4)]), accent, 1.5, true)
	else:
		_text("LOCKED", area.position + Vector2(area.size.x - 76, 231), 11, MUTED)
	buttons.append({"id": "shift:%d" % index if is_open else "locked", "rect": area})

func _draw_campaign_lock(at: Vector2, color: Color) -> void:
	cv.draw_arc(at - Vector2(0, 3), 5, PI, TAU, 12, color, 2.0, true)
	cv.draw_rect(Rect2(at + Vector2(-7, -3), Vector2(14, 11)), color)
	cv.draw_rect(Rect2(at + Vector2(-1, 1), Vector2(2, 4)), INK)

func _draw_campaign_return_card(area: Rect2) -> void:
	var completed := 0
	for index in range(6):
		if best_scores.has(str(index)): completed += 1
	var hover := has_resume and area.has_point(get_local_mouse_position())
	_panel(area, Color("234a4c") if hover else Color("173438"), Color(TEAL, .32))
	_text("BACK ON DUTY" if has_resume else "YOUR JOURNEY", area.position + Vector2(24, 32), 11, TEAL)
	_text("Your town is waiting." if has_resume else "Every rescue counts.", area.position + Vector2(24, 76), 23, CREAM)
	_text("%d of 6 shifts completed" % completed, area.position + Vector2(24, 108), 15, MUTED)
	for index in range(6):
		var done := best_scores.has(str(index))
		var dot := area.position + Vector2(32 + index * 43, 147)
		if index < 5: cv.draw_line(dot, dot + Vector2(43, 0), Color(TEAL, .2), 2.0, true)
		cv.draw_circle(dot, 6, TEAL if done else PANEL_LIGHT)
		if done: cv.draw_circle(dot, 2, INK)
	if has_resume:
		_button("resume", "RESUME SAVED SHIFT  >", Rect2(area.position + Vector2(24, 190), Vector2(area.size.x - 48, 40)), TEAL, INK, 13)
	else:
		_text("Choose an open level to get started.", area.position + Vector2(24, 210), 14, MUTED)

func _draw_campaign_postcard(area: Rect2, index: int) -> void:
	# Small pixel illustrations use the same buildings and palette as the town.
	# They are drawn in code and need no extra image downloads or assets.
	var practice := BeaconCampaign.is_practice(index)
	var desert := index == 4
	var night := index == 3
	var river := index in [2, 5] or practice
	var grass: Color = Color("b8bd8b") if index in [1, 5] else Color("9eb88c")
	if desert: grass = Color("d9c08d")
	if night: grass = Color("526b66")
	var sea: Color = Color("466e80") if night else Color("6a9ba2")
	cv.draw_rect(area, sea if practice else grass)
	var land := Rect2(area.position + Vector2(31, 6), area.size - Vector2(62, 12)) if practice else area
	if practice:
		cv.draw_rect(land.grow(3), Color("d7ceaa"))
		cv.draw_rect(land, grass)
	var road: Color = Color("a8b1a5") if not night else Color("788c88")
	var edge: Color = Color("d8d2b2") if not night else Color("8b9d95")
	for fraction in [.26, .73]:
		var x: float = land.position.x + land.size.x * fraction
		cv.draw_rect(Rect2(x - 5, land.position.y, 10, land.size.y), edge)
		cv.draw_rect(Rect2(x - 3, land.position.y, 6, land.size.y), road)
	for fraction in [.37, .81]:
		var y: float = land.position.y + land.size.y * fraction
		cv.draw_rect(Rect2(land.position.x, y - 5, land.size.x, 10), edge)
		cv.draw_rect(Rect2(land.position.x, y - 3, land.size.x, 6), road)
	if river:
		var y: float = land.position.y + land.size.y * .51
		cv.draw_rect(Rect2(area.position.x, y, area.size.x, 17), sea)
		cv.draw_rect(Rect2(area.position.x, y + 3, area.size.x, 2), Color("9bc3c1"))
		for fraction in [.26, .73]:
			var x: float = land.position.x + land.size.x * fraction
			cv.draw_rect(Rect2(x - 7, y - 2, 14, 21), Color("d6cba7"))
			cv.draw_rect(Rect2(x - 4, y - 2, 8, 21), road)
	elif night or desert:
		var lake := Rect2(area.position + Vector2(area.size.x * .39, 34), Vector2(65, 39 if night else 30))
		_panel(lake.grow(3), Color("c3b18a") if desert else Color("687f76"))
		_panel(lake, sea)
		cv.draw_line(lake.position + Vector2(14, 12), lake.position + Vector2(36, 12), Color("97c3bf"), 2)
	var art := PixelTownArt.new(cv)
	art.theme_index = 4 if desert else (1 if night else (2 if index in [1, 5] else 0))
	var sites: Array[int] = [0, 2, 7, 14, 24, 30]
	if index == 1: sites = [3, 16, 7, 29, 3, 11]
	for row in range(2):
		for column in range(3):
			if (night or desert) and column == 1: continue
			var foot := land.position + Vector2(land.size.x * (.13 + column * .35), 34 if row == 0 else land.size.y - 12)
			art.site(foot, sites[row * 3 + column], .64)
	for i in range(8):
		var at := land.position + Vector2(9 + i * (land.size.x - 18) / 7, land.size.y - 4)
		if desert:
			cv.draw_line(at, at - Vector2(0, 9), Color("739472"), 3)
			cv.draw_line(at - Vector2(0, 4), at - Vector2(4, 4), Color("739472"), 2)
		else: art.tree(at, 5 + i % 3, i % 3)
	if index == 5:
		# A beacon by the water marks the final watch.
		var at := area.position + Vector2(area.size.x - 32, 57)
		cv.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 21), at + Vector2(-4, -7), at + Vector2(4, -7), at + Vector2(7, 21)]), CREAM)
		cv.draw_rect(Rect2(at + Vector2(-5, 2), Vector2(10, 5)), CORAL)
		cv.draw_rect(Rect2(at + Vector2(-6, -10), Vector2(12, 6)), GOLD)
		cv.draw_line(at + Vector2(-15, -8), at + Vector2(15, -8), Color(GOLD, .55), 1)

func _draw_lobby() -> void:
	_draw_page_header("Play together", "UP TO FOUR PLAYERS")
	_panel(Rect2(400,240,640,486) if network.active else Rect2(400,240,640,500),PANEL)
	if not network.active:
		_text("Meet at the station",Vector2(451,293),28,CREAM)
		_text("Join a shared server, or host on your network.",Vector2(452,331),16,MUTED)
		_text("SERVER ADDRESS",Vector2(452,370),12,TEAL)
		_text("YOUR NAME (A-Z, 0-9, UP TO 20 CHARACTERS)",Vector2(452,454),12,TEAL)
		_button("host","HOST A ROOM",Rect2(452,537,536,54),TEAL,INK)
		_button("join","JOIN THIS ADDRESS",Rect2(452,605,536,54),PANEL_LIGHT,CREAM)
		_wrap("Command your departments. Coordinate with the team to cover every call.",Vector2(452,696),526,16,MUTED,24)
	else:
		_text("%d / 4 CREW CONNECTED" % network.roster.size(),Vector2(452,291),21,TEAL)
		_text(network.status,Vector2(452,326),15,MUTED)
		var row := 0
		for peer_id in network.roster:
			_text("%s%s" %[_short(network.player_label(int(peer_id)),16), "  (you)" if int(peer_id)==multiplayer.get_unique_id() else ""],Vector2(452,373+row*42),17,CREAM)
			var dx: float = 720
			for kind in network.departments_for(int(peer_id)):
				_symbol(kind,Vector2(dx,367+row*42),KIND_COLOR[kind],0.5)
				_text(str(KIND_SHORT[kind]),Vector2(dx+12,373+row*42),15,KIND_COLOR[kind])
				dx += 66
			if int(peer_id) != multiplayer.get_unique_id() and network.roster.has(multiplayer.get_unique_id()):
				_button("change_role:%d" % peer_id, "SWAP", Rect2(908, 350 + row * 42, 80, 32), PANEL_LIGHT, TEAL, 13)
			row += 1
		if network.hosting:
			_draw_level_picker(Vector2(452,514))
			_button("host_start","START LEVEL %02d TOGETHER" % BeaconCampaign.level_number(lobby_level),Rect2(452,586,536,54),TEAL,INK)
			_text("Same network: " + "   ".join(_local_addresses()),Vector2(452,664),16,CREAM)
			_text(_short(network.internet_status,78),Vector2(452,690),13,TEAL if network.internet_address!="" else MUTED)
			_text("Port %d (UDP). Allow Beacon Bay through the firewall when Windows asks." % NetworkSession.PORT,Vector2(452,712),12,MUTED)
		else:
			if network.can_start_session():
				_draw_level_picker(Vector2(452,514))
				_button("host_start","START LEVEL %02d TOGETHER" % BeaconCampaign.level_number(lobby_level),Rect2(452,586,536,54),TEAL,INK)
			else:
				_text("Waiting for the first player to start…" if network.dedicated else "Waiting for the host to begin…",Vector2(452,600),19,GOLD)
	_button("leave_lobby","<  BACK",Rect2(80,91,125,38),PANEL,CREAM,14)
	_text("SWAP exchanges your departments with that player before the next level.",Vector2(400,754),16,MUTED)
	_button("lobby_settings", "VOICE & RECORDINGS", Rect2(400, 780, 300, 45), PANEL_LIGHT, TEAL, 14)
	if network.active and (network.hosting or network.can_start_session()):
		_button("cycle_level_order", StudyCounterbalance.label(level_order), Rect2(716, 780, 324, 45), PANEL_LIGHT, GOLD, 13)

# Co-op level picker: every level is open in co-op, so a team can play any scenario.
func _draw_level_picker(origin: Vector2) -> void:
	lobby_level = clampi(lobby_level, 0, BeaconCampaign.PRACTICE_INDEX)
	var data: Dictionary = BeaconCampaign.shift_data(lobby_level)
	_text("LEVEL %02d  ·  %s" % [BeaconCampaign.level_number(lobby_level), str(data.get("title","")).to_upper()], origin, 13, TEAL)
	var levels: Array = [BeaconCampaign.PRACTICE_INDEX, 0, 1, 2, 3, 4, 5]
	for slot in range(levels.size()):
		var i: int = levels[slot]
		var picked: bool = i == lobby_level
		_button("lobby_level:%d" % i, "%02d" % BeaconCampaign.level_number(i), Rect2(origin + Vector2(slot * 78, 12), Vector2(70, 40)), TEAL if picked else PANEL_LIGHT, INK if picked else CREAM, 15)

func _draw_role_picker(panel: Rect2) -> void:
	_panel(panel, INK, Color("355966"))
	_text("CHANGE ROLES", panel.position + Vector2(28, 51), 13, TEAL)
	_text("Players", panel.position + Vector2(26, 107), 38, CREAM)
	_wrap("SWAP exchanges departments with a teammate for the next level.", panel.position + Vector2(28, 150), panel.size.x - 56, 15, MUTED, 22)
	var row := 0
	for peer_id in network.roster:
		var card := Rect2(panel.position + Vector2(20, 200 + row * 86), Vector2(panel.size.x - 40, 74))
		var mine: bool = int(peer_id) == multiplayer.get_unique_id()
		_panel(card, Color(PANEL, 0.9), Color(TEAL, 0.5) if mine else Color.TRANSPARENT)
		_text(_short(network.player_label(int(peer_id)), 16 if mine else 18) + (" (you)" if mine else ""), card.position + Vector2(16, 30), 17, CREAM)
		var kinds: Array[String] = []
		for kind in network.departments_for(int(peer_id)): kinds.append(KIND_SHORT[kind])
		_text(" + ".join(kinds), card.position + Vector2(16, 56), 14, TEAL if mine else MUTED)
		if not mine and network.roster.has(multiplayer.get_unique_id()):
			_button("change_role:%d" % peer_id, "SWAP", Rect2(card.end.x - 96, card.position.y + 19, 80, 36), PANEL_LIGHT, TEAL, 13)
		row += 1
	if network.roster.size() == 1:
		_text("You command every department.", panel.position + Vector2(28, 310), 16, MUTED)

func _refresh_voice_mix() -> void:
	if not is_instance_valid(voice): return
	voice.peer_playback_gains.clear()
	for peer in network.roster:
		if int(peer) == multiplayer.get_unique_id(): continue
		var key := "voice_player_%d" % (int(network.roster[peer]) + 1)
		voice.peer_playback_gains[int(peer)] = AudioDirector.slider_gain(audio.sound_level(key))

# Settings in four tabs (reorganized 19.10; Devices added 22.11): Sounds,
# Devices, Video, Research.
# Two columns of 620 px centred on the screen (x 80-700 and 740-1360).
const SETTINGS_TABS := [["sounds", "Sounds"], ["devices", "Devices"], ["video", "Video"], ["research", "Research"]]
const SETTINGS_COL := [80.0, 740.0]
const SETTINGS_TOP := 258.0
const SETTINGS_CARD := Vector2(620, 88)
const SETTINGS_STEP := 98.0

func _settings_heading(text: String, column: int, y: float) -> void:
	_text(text, Vector2(SETTINGS_COL[column], y - 12), 12, TEAL)

func _settings_card(id: String, title: String, subtitle: String, on: bool, column: int, y: float) -> void:
	var rect := Rect2(Vector2(SETTINGS_COL[column], y), SETTINGS_CARD)
	_panel(rect, PANEL)
	_text(title, rect.position + Vector2(20, 36), 21, CREAM)
	_text(_short(subtitle, 58), rect.position + Vector2(20, 63), 14, MUTED)
	_button("toggle:" + id, "ON" if on else "OFF", Rect2(rect.end.x - 110, rect.position.y + 23, 90, 42), TEAL if on else PANEL_LIGHT, INK if on else MUTED, 15)

func _settings_note(lines: Array, column: int, y: float, height: float) -> void:
	var rect := Rect2(Vector2(SETTINGS_COL[column], y), Vector2(SETTINGS_CARD.x, height))
	_panel(rect, Color(PANEL, 0.55))
	var line_y: float = rect.position.y + 34
	for line: Array in lines:
		# Next paragraph: one line height (24) plus a 14 px gap below this one.
		line_y = _wrap(str(line[0]), Vector2(rect.position.x + 20, line_y), rect.size.x - 40, int(line[1]), line[2], 24) + 38

# Settings → Devices (22.11): y of each card in the left column. The cards are
# drawn here; the dropdown lists on them are real controls (device_pickers.gd).
func _device_rows() -> Dictionary:
	var out_y: float = SETTINGS_TOP + SETTINGS_STEP + 70
	return {"input": SETTINGS_TOP, "output": out_y, "monitor": out_y + SETTINGS_STEP + 92}

func _device_frame(title: String, y: float) -> void:
	var rect := Rect2(Vector2(SETTINGS_COL[0], y), SETTINGS_CARD)
	_panel(rect, PANEL)
	_text(title, rect.position + Vector2(20, 30), 19, CREAM)

func _draw_devices_tab(y: float) -> void:
	var rows := _device_rows()
	_settings_heading("MICROPHONE", 0, rows.input)
	_device_frame("Microphone", rows.input)
	var meter_y: float = rows.input + SETTINGS_CARD.y + 12
	if voice.mic_enabled:
		_text("Speak: the bar should pass the white line", Vector2(SETTINGS_COL[0], meter_y + 12), 12, TEAL)
		_draw_mic_meter(Rect2(SETTINGS_COL[0], meter_y + 22, SETTINGS_CARD.x, 16))
	else:
		_wrap("Turn on Voice chat (Sounds tab) to test the microphone here.", Vector2(SETTINGS_COL[0], meter_y + 18), SETTINGS_CARD.x, 14, MUTED, 20)
	_settings_heading("HEADSET / SPEAKERS", 0, rows.output)
	_device_frame("Sound output", rows.output)
	_button("device_test_sound", "PLAY TEST SOUND", Rect2(SETTINGS_COL[0], rows.output + SETTINGS_CARD.y + 10, SETTINGS_CARD.x, 44), PANEL_LIGHT, CREAM, 14)
	_settings_heading("MONITOR", 0, rows.monitor)
	_device_frame("Monitor", rows.monitor)
	if Engine.is_embedded_in_editor():
		_text("Not available inside the Godot editor's Game tab", Vector2(SETTINGS_COL[0] + 200, rows.monitor + 30), 13, MUTED)
	elif DeviceSettings.monitor_count() < 2:
		_text("Only one monitor is connected", Vector2(SETTINGS_COL[0] + 200, rows.monitor + 30), 13, MUTED)
	_settings_heading("HOW IT WORKS", 1, y)
	_settings_note([["Click a list to see the devices this computer has, then pick one.", 16, CREAM],
		["\"Default\" follows the device chosen in your computer's own sound settings (on Windows: Settings > System > Sound).", 15, MUTED],
		["Plug in a headset before opening this page, or it may not be in the list. If a chosen device is unplugged, the game goes back to the default.", 15, MUTED],
		["Your choices are saved on this computer and used again next time.", 15, MUTED]], 1, y, rows.monitor + SETTINGS_CARD.y - y)

func _draw_settings() -> void:
	_draw_page_header("", "SETTINGS")
	_button("settings_back","<  BACK",Rect2(80,91,125,38),PANEL,CREAM,14)
	# Opened from the pause menu during a level: leave to the main menu from
	# here too (Andrei, 30.10). Same action as the pause menu's button.
	if previous_screen == "pause":
		_button("save_exit", "LEAVE TO MAIN MENU" if network.active else "SAVE & MAIN MENU", Rect2(221,91,240,38), PANEL, CORAL, 14)
	elif previous_screen == "results":
		_button("results_title", "LEAVE TO MAIN MENU" if network.active else "MAIN MENU", Rect2(221,91,240,38), PANEL, CORAL, 14)
	for i in range(SETTINGS_TABS.size()):
		var tab: Array = SETTINGS_TABS[i]
		var picked: bool = settings_tab == tab[0] or (settings_tab == "pc_check" and tab[0] == "research")
		_button("settings_tab:" + str(tab[0]), str(tab[1]), Rect2(80 + i * 216, 143, 200, 54), TEAL if picked else PANEL, INK if picked else CREAM, 27)
	var y: float = SETTINGS_TOP
	match settings_tab:
		"video":
			_settings_heading("DISPLAY", 0, y)
			if Engine.is_embedded_in_editor():
				# Godot 4.4+ can run the game inside the editor's Game tab; there the
				# window mode cannot change. Exported builds are never embedded.
				_settings_card("fullscreen", "Fullscreen", "Not available inside the Godot editor's Game tab", false, 0, y)
			else:
				_settings_card("fullscreen", "Fullscreen", "Fill the whole screen (F11)", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, 0, y)
			_settings_card("motion", "Reduced motion", "Calmer animation, no screen shake", reduced_motion, 0, y + SETTINGS_STEP)
			_settings_card("perf", "Show FPS and ping", "Small counter in the corner (F3)", show_perf, 0, y + 2 * SETTINGS_STEP)
			_settings_heading("KEYS", 1, y)
			_settings_note([["F11  fullscreen  ·  F3  FPS and ping", 17, CREAM], ["Esc  menu  ·  Right-click  clear selection", 15, MUTED], ["The whole town is always on screen: click a crew, then a call.", 15, MUTED]], 1, y, 2 * SETTINGS_STEP + SETTINGS_CARD.y)
		"research":
			_settings_heading("MY GAMEPLAY", 0, y)
			_settings_card("research", "Record gameplay & mouse", "Movements, clicks and event outcomes by level", research_enabled, 0, y)
			var voice_y: float = y + SETTINGS_STEP + 30
			_settings_heading("MY VOICE", 0, voice_y)
			_settings_card("voice_record", "Save my voice", "Your own microphone, saved with your study files", voice.recording_enabled, 0, voice_y)
			_settings_heading("LOCAL RECORDINGS", 1, y)
			# The note runs down to the bottom of the STUDY PC button in column 0.
			var note_h: float = voice_y + 2 * SETTINGS_STEP + 30 + 56 - y - 58
			_settings_note([["Levels share one session. Mouse and event logs are grouped by level; your voice track follows the same timeline.", 16, CREAM], ["Each player's files are saved on their own computer, one folder per session named by date, time and player name. Send that folder to the researcher. Only your own in-game voice is saved, when Voice chat (Sounds) is on.", 15, MUTED], ["Collection is chosen on the study consent screen when the game starts.", 15, MUTED], [str(voice.status), 15, TEAL], [_study_footer(), 15, TEAL]], 1, y, note_h)
			_button("open_data","OPEN MY STUDY FILES",Rect2(SETTINGS_COL[1], y + note_h + 10, SETTINGS_CARD.x, 48),PANEL_LIGHT,TEAL,15)
			var study_y: float = y + note_h + 70
			var study_w: float = (SETTINGS_CARD.x - 12.0) / 2.0
			_button("study_view","STUDY INFORMATION",Rect2(SETTINGS_COL[1], study_y, study_w, 48),PANEL_LIGHT,CREAM,15)
			if _can_withdraw(): _button("withdraw_open","WITHDRAW MY DATA",Rect2(SETTINGS_COL[1] + study_w + 12.0, study_y, study_w, 48),PANEL_LIGHT,CORAL,15)
			else: _wrap("Nothing recorded to withdraw in this session." if _withdrawn_session != _tlx_session() or _tlx_session().is_empty() else "Your data from the last session was withdrawn.", Vector2(SETTINGS_COL[1] + study_w + 24.0, study_y + 20), study_w - 20, 13, MUTED, 18)
			var check_y: float = voice_y + 2 * SETTINGS_STEP + 30
			var order_y: float = voice_y + SETTINGS_STEP + 22
			_settings_heading("LEVEL ORDER (SET BY WHOEVER STARTS THE LEVELS)", 0, order_y)
			_button("cycle_level_order", StudyCounterbalance.label(level_order), Rect2(SETTINGS_COL[0], order_y, SETTINGS_CARD.x, 52), PANEL_LIGHT, GOLD, 15)
			_settings_heading("STUDY PC", 0, check_y)
			_button("pc_check_run", "CHECK THIS STUDY PC", Rect2(SETTINGS_COL[0], check_y, SETTINGS_CARD.x, 56), PANEL_LIGHT, TEAL, 16)
			if not pc_check.is_empty():
				_text("Last check: " + {"pass": "ready", "warn": "ready, with notes", "fail": "needs fixes"}.get(str(pc_check.overall), ""), Vector2(SETTINGS_COL[0], check_y + 82), 14, _pc_color(str(pc_check.overall)))
		"pc_check":
			_draw_pc_check()
		"devices":
			_draw_devices_tab(y)
		_:
			_settings_heading("GAME AUDIO", 0, y)
			_settings_card("music", "Music", "Background soundtrack", music_enabled, 0, y)
			_settings_card("sfx", "Sound effects", "Calls, crews and rescue cues", sfx_enabled, 0, y + SETTINGS_STEP)
			var chat_y: float = y + 2 * SETTINGS_STEP + 30
			_settings_heading("VOICE CHAT", 0, chat_y)
			_settings_card("mic", "Voice chat", "Open microphone while on · headphones recommended", voice.mic_enabled, 0, chat_y)
			_wrap(str(voice.status), Vector2(SETTINGS_COL[0] + 20, chat_y + SETTINGS_CARD.y + 30), SETTINGS_CARD.x - 40, 15, TEAL, 22)
			if voice.mic_enabled:
				_text("INPUT LEVEL: when you speak, the bar should pass the white line", Vector2(SETTINGS_COL[0], chat_y + SETTINGS_CARD.y + 64), 12, TEAL)
				_draw_mic_meter(Rect2(SETTINGS_COL[0], chat_y + SETTINGS_CARD.y + 76, SETTINGS_CARD.x, 16))
			_settings_heading("VOLUME", 1, y)
			# The sliders are real controls (sound_settings.gd), placed in this column.
			# Below the fourth slider (game sound + three teammates in a 4-player room).
			var legend_y: float = y + 3 * SETTINGS_STEP + SETTINGS_CARD.y + 30
			_text("0 = mute     50 = default     100 = maximum", Vector2(SETTINGS_COL[1], legend_y), 15, TEAL)
			_text("Music and Sound effects switched off stay muted.", Vector2(SETTINGS_COL[1], legend_y + 26), 14, MUTED)

func _draw_pause() -> void:
	_overlay()
	# Sized to its buttons (no empty space at the bottom).
	_panel(Rect2(490,225,460,(520 if tutorial_active else 440)),INK,Color("355966"))
	_text("Team menu" if network.active else "Paused",Vector2(550,286),36,CREAM)
	_text("The shared shift is still running." if network.active else "Ready when you are.",Vector2(550,322),17,MUTED)
	_button("unpause","BACK ON DUTY",Rect2(550,359,340,54),TEAL,INK)
	_button("pause_settings","SETTINGS",Rect2(550,429,340,48),PANEL_LIGHT,CREAM)
	_button("help","HOW TO PLAY",Rect2(550,491,340,48),PANEL_LIGHT,CREAM)
	# The tutorial is started from the title screen only (playtest 15.10).
	if tutorial_active:
		_button("tutorial_skip","LEAVE PRACTICE",Rect2(550,553,340,48),PANEL_LIGHT,GOLD,14)
	_button("save_exit","SAVE & RETURN TO TOWN",Rect2(550,615 if tutorial_active else 553,340,48),PANEL_LIGHT,CREAM,14)
	_text("ESC  resume    ·    F11  fullscreen",Vector2(561,(705 if tutorial_active else 643)),13,MUTED)

func _draw_help() -> void:
	_overlay()
	_panel(Rect2(320,142,800,627),INK,Color("355966"))
	_text("On duty",Vector2(365,202),30,CREAM)
	var tips := [
		["01", "Send your crews", "Pick a crew, then a call. Or hover a call and press 1–4. Its icons show which departments are still needed."],
		["02", "Help on scene", "Q scouts. E supplies. SPACE boosts. To leave a scene, select the busy crew in the bottom bar, then WITHDRAW or V."],
		["03", "Read the town", "The whole town is always on screen. Click a crew, then a call. Right-click clears your selection."],
		["04", "Coordinate", "Enable Voice chat in Settings to keep your microphone open. Turn it off there to mute. Recordings are optional and local."]
	]
	for i in range(tips.size()):
		var y := 257+i*105
		_text(tips[i][0],Vector2(365,y),25,TEAL)
		_text(tips[i][1],Vector2(425,y),22,CREAM)
		_wrap(tips[i][2],Vector2(425,y+29),635,15,MUTED,23)
	_button("unpause","BACK TO GAME",Rect2(425,691,590,48),TEAL,INK,16)

# Results / between-levels screen (realigned 19.10). The results panel and, in
# co-op, the CHANGE ROLES panel form one group centred on the screen, with the
# same top and height. All three action buttons share one width.
const RESULTS_SIZE := Vector2(766, 620)
const ROLES_WIDTH := 388.0
const RESULTS_GAP := 24.0
const RESULTS_MARGIN := 55.0

func _results_rect() -> Rect2:
	var group_width: float = RESULTS_SIZE.x + ((RESULTS_GAP + ROLES_WIDTH) if network.active else 0.0)
	return Rect2(Vector2(VIEW.get_center().x - group_width / 2.0, (VIEW.size.y - RESULTS_SIZE.y) / 2.0 + 10.0), RESULTS_SIZE)

func _draw_results() -> void:
	_overlay()
	var panel: Rect2 = _results_rect()
	var o: Vector2 = panel.position
	var m: float = RESULTS_MARGIN
	var inner: float = panel.size.x - 2.0 * m
	_panel(panel,INK,Color("355966"))
	_text("PRACTICE COMPLETE" if BeaconCampaign.is_practice(sim.shift_index) else ("SHIFT COMPLETE" if sim.won else "A DIFFICULT SHIFT"),o+Vector2(m,51),13,TEAL if sim.won else CORAL)
	_text("Ready for Beacon Bay." if BeaconCampaign.is_practice(sim.shift_index) else (("A town worth saving." if sim.shift_index==5 else "The light stays on.") if sim.won else "Regroup. You can do this."),o+Vector2(m-2,107),38,CREAM)
	# Stars pop in one at a time with a rising chime; the numbers count up.
	var shown_for: float = elapsed_ui - results_since if results_since >= 0.0 else 99.0
	if reduced_motion: shown_for = 99.0
	for i in range(3):
		if BeaconCampaign.is_practice(sim.shift_index): break
		var appear: float = 0.5 + i * 0.45
		var earned: bool = i < sim.stars
		var grow: float = clampf((shown_for - appear) / 0.25, 0.0, 1.0)
		if earned and grow > 0.0 and results_stars_played <= i:
			results_stars_played = i + 1
			audio.play_cue("combo", 1.0 + i * 0.18)
		var radius: float = 12.0 if not earned else 12.0 * (grow + sin(grow * PI) * 0.5)
		var star_at: Vector2 = o + Vector2(panel.size.x - m - 82 + i * 35, 45)
		_star(star_at,12,PANEL_LIGHT)
		if earned and grow > 0.0: _star(star_at,radius,GOLD)
	var count_k: float = clampf((shown_for - 0.2) / 1.1, 0.0, 1.0)
	count_k = 1.0 - pow(1.0 - count_k, 3)
	var stats := [["%d / %d" % [roundi(sim.rescued * count_k), sim.target],"NEIGHBORS RESCUED / GOAL"],[str(roundi(sim.resolved_count * count_k)),"CALLS RESOLVED"],["%d%%"%roundi(sim.reputation * count_k),"COMMUNITY CONFIDENCE"]]
	if BeaconCampaign.is_practice(sim.shift_index): stats[0] = [str(roundi(sim.rescued * count_k)), "NEIGHBORS HELPED"]
	for i in range(3):
		_text(stats[i][0],o+Vector2(m+i*226,184),37,GOLD)
		_text(stats[i][1],o+Vector2(m+i*226,211),10,MUTED)
	_text("BEST CHAIN %d    ·    %d ROADS CLEARED" % [sim.best_combo,int(sim.get("roads_cleared"))],o+Vector2(m,237),12,TEAL)
	# Say exactly why there are (not) stars (playtest 15.10: 62%, 0 stars, no idea why).
	var why: String = ""
	var why_color: Color = MUTED
	if not sim.won:
		var reasons: Array[String] = []
		if sim.rescued < sim.target: reasons.append("rescue %d more neighbors (goal %d)" % [sim.target - sim.rescued, sim.target])
		if sim.reputation < sim.minimum_confidence: reasons.append("keep confidence at %d%% or more" % roundi(sim.minimum_confidence))
		why = ("No stars: to win, " + " and ".join(reasons) + ".") if not reasons.is_empty() else "No stars this time."
		why_color = CORAL
	elif sim.stars == 1:
		why = "2 stars: 75%+ confidence and at most 3 missed calls."
	elif sim.stars == 2:
		why = "3 stars: 92%%+ confidence, no missed calls and %d+ rescued." % (sim.target + 8)
	_text("Practice has no score requirement. Try it again whenever you like." if BeaconCampaign.is_practice(sim.shift_index) else "%d calls resolved · %d missed" % [sim.resolved_count, sim.failed_count], o+Vector2(m,280),18,MUTED)
	if why != "": _text(why, o+Vector2(m,306), 15, why_color)
	# Three full-width actions: next / other levels (or leave) / settings.
	var first := Rect2(o + Vector2(m, 378), Vector2(inner, 56))
	var second := Rect2(o + Vector2(m, 446), Vector2(inner, 48))
	var third := Rect2(o + Vector2(m, 506), Vector2(inner, 48))
	if network.active and not network.hosting:
		if network.can_start_session():
			_text("OR PICK A LEVEL", o+Vector2(m,353), 12, TEAL)
			var pick_w: float = 68.0
			var pick_gap: float = (inner - 130.0 - 7.0 * pick_w) / 6.0
			var levels: Array = [BeaconCampaign.PRACTICE_INDEX, 0, 1, 2, 3, 4, 5]
			for slot in range(levels.size()):
				var i: int = levels[slot]
				_button("lobby_start:%d" % i, "%02d" % BeaconCampaign.level_number(i), Rect2(o + Vector2(m + 130.0 + slot * (pick_w + pick_gap), 330), Vector2(pick_w, 34)), PANEL_LIGHT, CREAM, 14)
			_button("host_start", "START LEVEL 1" if BeaconCampaign.is_practice(sim.shift_index) else ("NEXT SHIFT" if sim.won and sim.shift_index < 5 else "PLAY AGAIN"), first, TEAL, INK, 17)
		else:
			_panel(first, Color(PANEL, 0.6))
			var wait := "Waiting for the session leader."
			var ww: float = font.get_string_size(wait, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			_text(wait, Vector2(first.get_center().x - ww / 2.0, first.position.y + 35), 19, GOLD)
		_button("leave_lobby","LEAVE THE ROOM",second,PANEL_LIGHT,CREAM,15)
	else:
		_button("results_continue", "START LEVEL 1  >" if BeaconCampaign.is_practice(sim.shift_index) else ("NEXT SHIFT  >" if sim.won and sim.shift_index<5 else ("BACK TO YOUR TOWN" if sim.won else "TRY THIS SHIFT AGAIN")),first,TEAL,INK,17)
		_button("results_levels","CHOOSE ANOTHER LEVEL",second,PANEL_LIGHT,GOLD,15)
	# Settings between levels (playtest 19.10): sound, voice chat and recordings
	# can be changed here without leaving the room. BACK returns to this screen.
	# Bottom row: SETTINGS and MAIN MENU side by side (Andrei, 30.10: no way to
	# the main menu after a level). In co-op, MAIN MENU leaves the room.
	# 4.11: WITHDRAW MY DATA between them while this session can be withdrawn
	# (also on the main menu and in Settings > Research; all ask to confirm).
	var count := 3 if _can_withdraw() else 2
	var part: float = (third.size.x - 12.0 * (count - 1)) / count
	_button("results_settings","SETTINGS",Rect2(third.position, Vector2(part, third.size.y)),PANEL_LIGHT,CREAM,15)
	if count == 3: _button("withdraw_open","WITHDRAW MY DATA",Rect2(third.position + Vector2(part + 12.0, 0), Vector2(part, third.size.y)),PANEL_LIGHT,MUTED,14)
	_button("results_title","LEAVE TO MAIN MENU" if network.active else "MAIN MENU",Rect2(third.position + Vector2((part + 12.0) * (count - 1), 0), Vector2(part, third.size.y)),PANEL_LIGHT,CORAL,15 if count == 2 else 14)
	# Footer: one row along the bottom edge of the panel.
	_text(_study_footer(),o+Vector2(m,panel.size.y - 25),13,MUTED)
	if research_enabled or voice.recording_enabled:
		_button("open_data", "OPEN RECORDINGS", Rect2(o + Vector2(panel.size.x - m - 240, panel.size.y - 50), Vector2(240, 36)), PANEL_LIGHT, TEAL, 14)
	if network.active: _draw_role_picker(Rect2(Vector2(panel.end.x + RESULTS_GAP, panel.position.y), Vector2(ROLES_WIDTH, panel.size.y)))

func _draw_page_header(title: String, eyebrow: String) -> void:
	_text(eyebrow,Vector2(80,52),13,TEAL)
	_text(title,Vector2(80,182),39,CREAM)
	_text("BEACON BAY",Vector2(1172,52),22,CREAM)

func _panel(rect: Rect2, color: Color = PANEL, border: Color = Color.TRANSPARENT) -> void:
	cv.draw_style_box(_style(color,border),rect)

func _style(color: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color=color
	box.set_corner_radius_all(8)
	if border.a>0:
		box.border_color=border
		box.set_border_width_all(1)
	return box

func _button(id: String, text: String, rect: Rect2, bg: Color = PANEL_LIGHT, fg: Color = CREAM, font_size: int = 17) -> void:
	var hovered := rect.has_point(get_local_mouse_position())
	_panel(rect,bg.lightened(0.10) if hovered else bg,fg*Color(1,1,1,0.34) if hovered else Color.TRANSPARENT)
	if text != "":
		var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		_text(text,rect.position+Vector2((rect.size.x-width)/2,(rect.size.y+font_size*0.72)/2),font_size,fg)
	buttons.append({"id":id,"rect":rect})

func _text(text: String, pos: Vector2, size: int = 18, color: Color = CREAM) -> void:
	cv.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

# Returns the baseline of the last line drawn, so callers can stack paragraphs.
func _wrap(text: String, pos: Vector2, width: float, size: int = 18, color: Color = CREAM, line_height: float = 27) -> float:
	var line := ""
	var y := pos.y
	for word in text.split(" "):
		if font.get_string_size(line+word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > width and line != "":
			_text(line,Vector2(pos.x,y),size,color)
			line=""
			y+=line_height
		line+=word+" "
	_text(line,Vector2(pos.x,y),size,color)
	return y

func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	cv.draw_rect(rect,Color("0b242e"))
	cv.draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(ratio,0,1),rect.size.y)),color)

func _symbol(kind: String, center: Vector2, color: Color, s: float = 1.0) -> void:
	match kind:
		"police":
			cv.draw_rect(Rect2(center+Vector2(-9,-11)*s,Vector2(18,14)*s),color)
			cv.draw_colored_polygon(PackedVector2Array([center+Vector2(-9,3)*s,center+Vector2(9,3)*s,center+Vector2(0,13)*s]),color)
			cv.draw_rect(Rect2(center+Vector2(-3,-6)*s,Vector2(6,6)*s),INK)
		"medic","medical":
			cv.draw_rect(Rect2(center+Vector2(-4,-12)*s,Vector2(8,24)*s),color)
			cv.draw_rect(Rect2(center+Vector2(-12,-4)*s,Vector2(24,8)*s),color)
		"fire":
			var pts := PackedVector2Array([Vector2(-10,10),Vector2(-12,0),Vector2(-5,-8),Vector2(-3,-2),Vector2(3,-16),Vector2(6,-7),Vector2(12,2),Vector2(9,11)])
			for i in range(pts.size()): pts[i]=pts[i]*s+center
			cv.draw_colored_polygon(pts,color)
			cv.draw_rect(Rect2(center+Vector2(-3,2)*s,Vector2(6,9)*s),GOLD)
		"engineer","power":
			cv.draw_line(center+Vector2(-9,11)*s,center+Vector2(8,-8)*s,color,6*s)
			cv.draw_line(center+Vector2(1,-12)*s,center+Vector2(7,-5)*s,color,5*s)
			cv.draw_line(center+Vector2(12,-1)*s,center+Vector2(7,-5)*s,color,5*s)
		"flood":
			for i in range(3):
				cv.draw_line(center+Vector2(-12,-7+i*7)*s,center+Vector2(-4,-10+i*7)*s,color,3*s)
				cv.draw_line(center+Vector2(-4,-10+i*7)*s,center+Vector2(5,-6+i*7)*s,color,3*s)
				cv.draw_line(center+Vector2(5,-6+i*7)*s,center+Vector2(12,-9+i*7)*s,color,3*s)
		_:
			cv.draw_line(center+Vector2(-10,0)*s,center+Vector2(-3,8)*s,color,4*s)
			cv.draw_line(center+Vector2(-3,8)*s,center+Vector2(12,-9)*s,color,4*s)

func _overlay() -> void:
	cv.draw_rect(Rect2(-UI_OFFSET_X,0,1600,900),Color(0.025,0.08,0.11,0.92))

func _star(center: Vector2, radius: float, color: Color) -> void:
	var points:=PackedVector2Array()
	for i in range(10):
		points.append(center+Vector2.from_angle(-PI/2.0+i*PI/5.0)*radius*(1.0 if i%2==0 else 0.45))
	cv.draw_colored_polygon(points,color)

func _input(event: InputEvent) -> void:
	if dedicated_server: return
	if screen == "game" and (not entry_popup.is_empty() or _waiting_for_briefings):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for button in buttons:
				if button.rect.has_point(event.position - global_position):
					_action(str(button.id))
					break
		# Consent has no implicit Enter/Escape default; the player chooses a button.
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER] and entry_popup == "briefing":
			_complete_briefing()
		get_viewport().set_input_as_handled()
		return
	# Capture local input once, before UI handlers consume it. Remote input never enters here.
	if screen == "game" and not tutorial_active:
		research.set_clock(sim.elapsed, sim.shift_index)
		var input_context := {"screen": screen, "selected_incident_id": selected, "selected_unit_id": selected_unit, "map_zoom": map_zoom, "map_center": _map_center()}
		if event is InputEventMouse:
			input_context["world_position"] = _map_world_at(event.position - global_position)
			input_context["pointer_target"] = tactical_map.pointer_target(event.position)
			input_context["ui_button"] = ""
			for button in buttons:
				if button.rect.has_point(event.position - global_position): input_context["ui_button"] = button.id
			_last_pointer_target = (input_context.pointer_target as Dictionary).duplicate()
			_last_pointer_target["ui_button"] = str(input_context.ui_button)
		research.update_context(input_context)
		if event is InputEventMouseMotion: research.log_pointer(event.position, event.relative)
		elif event is InputEventMouseButton: research.log_mouse_button(event)
		elif event is InputEventKey and not event.echo:
			research.log_event("key_input", {"keycode": event.keycode, "physical_keycode": event.physical_keycode, "pressed": event.pressed})
	var over_hud_button: bool = false
	if screen=="game" and event is InputEventMouse:
		var p: Vector2 = event.position - global_position
		for b in buttons:
			if b.rect.has_point(p): over_hud_button = true
		# A gesture must receive its release even when it ends over a tutorial
		# panel. Otherwise the panel consumes it and the next move keeps panning.
		if event is InputEventMouseButton and not event.pressed and (_map_press_pending or _map_middle_drag or _minimap_drag):
			if _handle_map_pointer(event, over_hud_button):
				get_viewport().set_input_as_handled()
				return
	if tutorial_overlay.visible and tutorial_overlay.handle_input(event):
		if event is InputEventMouseMotion:
			town.hover_id=-1
			tactical_map.clear_hover()
		get_viewport().set_input_as_handled()
		return
	if screen=="game" and event is InputEventMouse:
		if _handle_map_pointer(event, over_hud_button):
			get_viewport().set_input_as_handled()
			return
	if screen=="game" and tactical_map.visible and not over_hud_button and tactical_map.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	var local_pos: Vector2 = (event.position - global_position) if event is InputEventMouse else Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and screen=="game":
		_clear_selection()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var over := false
		for b in buttons:
			if b.rect.has_point(local_pos): over = true
		if screen=="game" and not _map_occluded(local_pos) and town.hover_id>=0: over=true
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over else Input.CURSOR_ARROW)
		if screen=="game" and _map_occluded(local_pos):
			town.hover_id=-1
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(buttons.size()-1,-1,-1):
			var b: Dictionary=buttons[i]
			if b.rect.has_point(local_pos):
				_action(b.id)
				get_viewport().set_input_as_handled()
				return
		if screen=="game" and _map_occluded(local_pos):
			get_viewport().set_input_as_handled()
			return
	# (Arrow/WASD map panning removed 4.11: the whole town is always shown.)
	if event is InputEventKey and event.pressed and not event.echo:
		if ip_input.has_focus() or name_input.has_focus():
			if event.keycode == KEY_ENTER: _action("join")
			return
		match event.keycode:
			KEY_F3:
				show_perf = not show_perf
			KEY_F11:
				_toggle_fullscreen()
			KEY_ESCAPE:
				if withdraw_prompt: _action("withdraw_cancel")
				elif leave_prompt: _action("leave_tlx_cancel")
				elif screen == "study_info" and study_info_mode == "view": _action("study_back")
				elif screen=="game" and _call_card_open(): _close_call_card()
				elif screen=="game": _action("pause")
				elif screen in ["pause","help"]: _action("unpause")
				elif screen=="settings": _action("settings_back")
				elif screen=="tlx": _action("tlx_later")
				elif screen=="level_survey" and dywa_form.popup_open(): dywa_form.close_popup()
				elif screen in ["campaign","upgrades","lobby"]: _action("title")
			KEY_ENTER:
				if screen=="title": _action("play")
				elif screen=="game": _action("dispatch_selected")
			KEY_1:
				if screen=="game": _action("plan:fire")
			KEY_2:
				if screen=="game": _action("plan:medic")
			KEY_3:
				if screen=="game": _action("plan:engineer")
			KEY_4:
				if screen=="game": _action("plan:police")
			KEY_Q:
				if screen=="game": _action("scout")
			KEY_E:
				if screen=="game": _action("supply")
			KEY_R:
				if screen=="game": _action("ping")
			KEY_C:
				if screen=="game": _action("focus")
			KEY_V:
				if _withdraw_control_visible(): _action("withdraw:%d" % selected_unit)
			KEY_SPACE:
				if screen=="game": _action("special")
			KEY_TAB:
				if screen=="game": _cycle_incident()
			KEY_M:
				# M shows / hides the minimap (music is switched in Settings).
				if screen=="game": _action("minimap_toggle")

func _action(id: String) -> void:
	audio.play_cue("click")
	if not tutorial_active: research.log_event("ui_action", {"action": id, "screen": screen})
	# A player who moves on from the results before the level survey opened
	# (2.5 s) gets the survey first, then the results screen again.
	if screen == "results" and (id in ["results_continue", "results_levels", "host_start", "results_title"] or id.begins_with("lobby_start:")) and _maybe_offer_level_survey(): return
	if id in ["entry_start", "entry_cancel"]:
		_request_entry_action(id)
		return
	if id in ["entry_voice_yes", "entry_voice_no"]:
		_choose_voice(id == "entry_voice_yes")
		return
	if id == "entry_voice_done":
		_finish_voice_step()
		return
	if id == "entry_voice_settings":
		previous_screen = "game"
		screen = "settings"
		settings_tab = "devices"
		_update_visibility()
		return
	if id == "collection_yes" or id == "collection_no":
		_choose_collection(id == "collection_yes")
		return
	if id == "briefing_done":
		_complete_briefing()
		return
	if id.begins_with("briefing_role:"):
		var kind := id.trim_prefix("briefing_role:")
		if kind in network.departments_for(): briefing_role = kind
		return
	if id == "pc_check_run":
		_start_pc_check()
		return
	if id.begins_with("settings_tab:"):
		settings_tab = id.trim_prefix("settings_tab:")
		_update_visibility()
		return
	if id == "device_test_sound":
		audio.play_test_sound()
		return
	if id=="tutorial_skip":
		_end_tutorial(false)
		return
	if id=="tutorial_next":
		_tutorial_next()
		return
	if tutorial_active and not (id.begins_with("select:") or id.begins_with("dispatch:") or id.begins_with("plan:") or id.begins_with("unit:") or id in ["map_overview","map_in","map_out","dispatch_selected","scout","supply","special","focus","pause","unpause","help","pause_settings","settings_back","save_exit","title","quit"] or id in ["toggle:music","toggle:sfx","toggle:motion","toggle:fullscreen","toggle:perf"]):
		_toast("Finish practice or use Skip to return to your town.")
		return
	if id.begins_with("select:"):
		_select_incident(id.trim_prefix("select:").to_int())
		return
	if id.begins_with("unit:"):
		_select_unit(id.trim_prefix("unit:").to_int())
		return
	if id.begins_with("withdraw:"):
		var unit_id := id.trim_prefix("withdraw:").to_int()
		var unit: Dictionary = sim.get_unit(unit_id)
		if not unit.is_empty(): _command("withdraw", {"unit_id": unit_id, "kind": str(unit.kind)})
		return
	if id.begins_with("change_role:"):
		if screen in ["lobby", "results"] and not sim.running:
			network.send_command("change_role", {"target_peer_id": id.trim_prefix("change_role:").to_int()})
		return
	if id.begins_with("plan:"):
		if tutorial_active: _plan_kind(id.trim_prefix("plan:"))
		else: _pick_department(id.trim_prefix("plan:"))
		return
	if id=="dispatch_selected":
		_dispatch_selected()
		return
	if id.begins_with("dispatch:"):
		_plan_kind(id.trim_prefix("dispatch:"))
		return
	if id.begins_with("lobby_level:"):
		lobby_level = clampi(id.trim_prefix("lobby_level:").to_int(), 0, BeaconCampaign.PRACTICE_INDEX)
		return
	if id.begins_with("survey_lang:"):
		survey_language = "de" if id == "survey_lang:de" else "en"
		wat_form.set_language(survey_language)
		return
	if id.begins_with("lobby_start:"):
		lobby_level = clampi(id.trim_prefix("lobby_start:").to_int(), 0, BeaconCampaign.PRACTICE_INDEX)
		_submit_rating()
		if network.dedicated: network.send_command("start_shift", {"shift": lobby_level})
		else: _begin_shift(lobby_level)
		return
	if id.begins_with("shift:"):
		_begin_shift(id.trim_prefix("shift:").to_int())
		return
		return
	if id.begins_with("toggle:"):
		_toggle(id.trim_prefix("toggle:"))
		return
	if id.begins_with("rating:"):
		rating=id.trim_prefix("rating:").to_int()
		return
	match id:
		"lobby_settings": previous_screen="lobby"; screen="settings"; settings_tab="sounds"
		"results_settings": previous_screen="results"; screen="settings"
		"results_title": _request_leave_to_title()
		"study_agree": _answer_study_consent(true)
		"study_decline": _answer_study_consent(false)
		"study_view": _open_study_info("view")
		"study_back":
			screen = _study_return if _study_return in ["settings", "title", "results"] else "title"
			_update_visibility()
		"withdraw_open": withdraw_prompt = true
		"withdraw_cancel": withdraw_prompt = false
		"withdraw_confirm": _withdraw_my_data()
		"leave_tlx_yes":
			leave_prompt = false
			_leaving_after_tlx = true
			_open_tlx("leaving_session")
		"leave_tlx_no": _leave_to_title()
		"leave_tlx_cancel":
			leave_prompt = false
		"minimap_toggle": minimap_hidden = not minimap_hidden
		"map_in": _zoom_map(1.0, MAP_VIEW.get_center())
		"map_out": _zoom_map(-1.0, MAP_VIEW.get_center())
		"game_settings": previous_screen="game"; screen="settings"
		"tutorial": _begin_tutorial(false)
		"focus": focus_open=not focus_open
		"play":
			if unlocked==0 and best_scores.is_empty() and not has_resume:
				_begin_shift(BeaconCampaign.PRACTICE_INDEX)
			else: screen="campaign"
		"title":
			if tutorial_active: _end_tutorial(false,false)
			screen="title"; _leave_network()
		"campaign": screen="campaign"
		"settings": previous_screen=screen; screen="settings"
		"tlx_title": _open_tlx("title_button")
		"tlx_submit": _submit_tlx()
		"tlx_later": _close_tlx()
		"cycle_level_order":
			level_order = (level_order + 1) % StudyCounterbalance.ORDERS.size()
			_save_progress(false)
			_toast(StudyCounterbalance.label(level_order))
		"survey_skip": _finish_level_survey(true)
		"survey_clear":
			dywa_form.clear()
			_go_survey_step("dywa")
		"survey_moments":
			if dywa_form.has_curve(): _go_survey_step("moments")
		"survey_wat":
			if dywa_form.has_curve():
				dywa_form.close_popup()
				_go_survey_step("wat1")
		"survey_back":
			if survey_step == "wat2": _go_survey_step("wat1")
			elif survey_step == "wat1": _go_survey_step("moments")
		"survey_next_page":
			if wat_form.page_complete(0): _go_survey_step("wat2")
		"survey_submit":
			if wat_form.all_answered(): _finish_level_survey(false)
		"settings_back": screen=previous_screen; _save_progress(screen=="pause")
		"pause_settings": previous_screen="pause"; screen="settings"
		"quit":
			if tutorial_active: _end_tutorial(false,false)
			_save_progress(screen in ["game","pause"])
			_stop_capture()
			_quit_game()
		"co_op": screen="lobby"
		"host":
			network.local_player_name = NetworkSession.clean_player_name(name_input.text)
			name_input.text = network.local_player_name
			name_input.release_focus()
			network.host()
			if network.hosting: sim.running = false
			_toast(network.status)
		"join":
			network.local_player_name = NetworkSession.clean_player_name(name_input.text)
			name_input.text = network.local_player_name
			name_input.release_focus()
			guest_progress=sim.snapshot()
			network.join(ip_input.text)
			ip_input.release_focus()
			_toast(network.status)
		"host_start":
			# From the lobby the chosen level starts. From the results: after the
			# practice level Level 1, after a won level the next one in the level
			# order, after a lost level the same level again.
			var next_level := _next_level_after_results()
			if network.dedicated:
				network.send_command("start_shift", {"shift": lobby_level} if screen == "lobby" else ({"shift": next_level} if next_level >= 0 else {}))
			else:
				_begin_shift(lobby_level if screen == "lobby" else (next_level if next_level >= 0 else unlocked))
		"leave_lobby":
			if screen=="results": _submit_rating()
			_leave_network()
			screen="title"
		"pause":
			screen="pause"
		"unpause":
			screen="game"
		"help":
			screen="help"
		"scout","supply","special": _command(id,{"incident_id":selected})
		"ping":
			var call:=_incident(selected)
			_command("ping",{"text":"Support requested at %s"%call.get("name","the station")})
		"save_exit":
			if tutorial_active: _end_tutorial(false,false)
			_save_progress(true)
			_leave_network()
			screen="title"
		"resume": _resume_shift()
		"results_continue":
			_submit_rating()
			var next_level := _next_level_after_results()
			if next_level >= 0: _begin_shift(next_level)
			else: screen="campaign" # Level 6 won
		"results_levels":
			_submit_rating()
			# In co-op the host picks the next level in the lobby; solo goes to the shift list.
			screen = "lobby" if network.active and network.hosting else "campaign"
		"open_data":
			DirAccess.make_dir_recursive_absolute("user://research")
			OS.shell_open(ProjectSettings.globalize_path("user://research"))
		"locked": _toast("Finish the previous shift to unlock this part of the story.")

func _begin_tutorial(auto_start: bool = false) -> void:
	if dedicated_server: return
	if tutorial_active: return
	if network.active:
		_toast("Meet the crew from the solo title screen, outside your shared room.")
		return
	_stop_capture()
	audio.reset_session()
	_tutorial_campaign_sim=sim
	_tutorial_saved_ui={"screen":screen,"selected":selected,"selected_unit":selected_unit,"role_filter":role_filter,"focused_unit":focused_unit,"focused_unit_left":focused_unit_left,"action_feedback":action_feedback,"action_feedback_left":action_feedback_left,"focus_open":focus_open,"focus_hold_id":focus_hold_id,"focus_hold_left":focus_hold_left,"save_timer":save_timer,"refresh":refresh,"pressure":pressure_display,"ticker":ticker,"result_saved":result_saved,"result_rating_sent":result_rating_sent,"orders":orders.duplicate(true),"has_resume":has_resume,"toast_text":toast_text,"toast_left":toast_left}
	_tutorial_auto_start=auto_start
	_tutorial_saved_ui["map_zoom"] = map_zoom
	_tutorial_saved_ui["map_pan"] = map_pan
	_tutorial_saved_ui["overview_return_zoom"] = _overview_return_zoom
	_tutorial_saved_ui["overview_return_center"] = _overview_return_center
	map_zoom = _fit_map_zoom()
	_center_map(Vector2(.5, .5))
	tutorial_active=true
	sim=RescueSimulation.new()
	tutorial=TutorialDirector.new()
	tutorial.begin(sim)
	town.sim=sim
	field_focus.sim=sim
	field_focus.position=Vector2(-64,80)
	town.set_theme(0)
	screen="game"
	selected=-1
	selected_unit=-1
	role_filter=""
	focused_unit=-1
	focused_unit_left=0
	action_feedback_left=0
	focus_open=true
	focus_hold_left=0
	toast_left=0
	pressure_display=0
	orders={}
	particles.clear()
	_tutorial_last_stage=-1
	_sync_tutorial()
	_update_visibility()

func _sync_tutorial() -> void:
	if not tutorial_active: return
	var card: Dictionary=tutorial.current()
	card["step"]=int(card.stage)+1
	card["total"]=int(card.stage_count)
	if bool(card.get("is_final",false)):
		card.next_label="START MY FIRST WATCH" if _tutorial_auto_start else "BACK TO MY TOWN"
	tutorial_overlay.data=card
	if tutorial.stage!=_tutorial_last_stage:
		_tutorial_last_stage=tutorial.stage
		if not bool(card.get("independent_choice",false)): selected=int(card.focus_id)
		if bool(card.get("clear_selection",false)): selected=-1
		selected_unit=-1
		role_filter=str(card.get("crew_kind",""))
		focused_unit=-1
		focused_unit_left=0
		focus_hold_left=0
		toast_left=0
		ticker="%s: %s"%[card.speaker,card.objective]
		if tutorial.stage>0: audio.play_cue("click")

func _tutorial_next() -> void:
	if not tutorial_active: return
	if tutorial.advance():
		if tutorial.finished: _end_tutorial(true)
		else: _sync_tutorial()

func _end_tutorial(completed: bool = false, launch_after: bool = true) -> void:
	if not tutorial_active: return
	tutorial.cancel()
	tutorial_active=false
	tutorial_completed=tutorial_completed or completed
	tutorial_seen=true
	sim=_tutorial_campaign_sim
	audio.reset_session(sim.incidents)
	_tutorial_campaign_sim=null
	town.sim=sim
	field_focus.sim=sim
	field_focus.position=FOCUS_RECT.position
	town.set_theme(sim.shift_index)
	screen=str(_tutorial_saved_ui.screen)
	selected=int(_tutorial_saved_ui.selected)
	selected_unit=int(_tutorial_saved_ui.get("selected_unit",-1))
	role_filter=str(_tutorial_saved_ui.get("role_filter",""))
	focused_unit=int(_tutorial_saved_ui.get("focused_unit",-1))
	focused_unit_left=float(_tutorial_saved_ui.get("focused_unit_left",0.0))
	action_feedback=str(_tutorial_saved_ui.get("action_feedback",""))
	action_feedback_left=float(_tutorial_saved_ui.get("action_feedback_left",0))
	focus_open=bool(_tutorial_saved_ui.focus_open)
	focus_hold_id=int(_tutorial_saved_ui.focus_hold_id)
	focus_hold_left=float(_tutorial_saved_ui.focus_hold_left)
	save_timer=float(_tutorial_saved_ui.save_timer)
	refresh=float(_tutorial_saved_ui.refresh)
	pressure_display=float(_tutorial_saved_ui.pressure)
	ticker=str(_tutorial_saved_ui.ticker)
	result_saved=bool(_tutorial_saved_ui.result_saved)
	result_rating_sent=bool(_tutorial_saved_ui.result_rating_sent)
	orders=_tutorial_saved_ui.orders
	has_resume=bool(_tutorial_saved_ui.has_resume)
	toast_text=str(_tutorial_saved_ui.toast_text)
	toast_left=float(_tutorial_saved_ui.toast_left)
	map_zoom = float(_tutorial_saved_ui.get("map_zoom", MAP_SCALE))
	map_pan = _tutorial_saved_ui.get("map_pan", Vector2.ZERO)
	_overview_return_zoom = float(_tutorial_saved_ui.get("overview_return_zoom", MAP_SCALE))
	_overview_return_center = _tutorial_saved_ui.get("overview_return_center", Vector2(.5, .5))
	_apply_map_layout()
	particles.clear()
	_persist_tutorial_status()
	if _tutorial_auto_start and launch_after: _begin_shift(0)
	tutorial=null
	_tutorial_saved_ui.clear()
	_update_visibility()

func _persist_tutorial_status() -> void:
	if test_mode: return
	var data: Dictionary={"version":2}
	if FileAccess.file_exists(SAVE_PATH):
		var existing=JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if existing is Dictionary: data=existing
	
	data["tutorial_completed"]=tutorial_completed
	data["tutorial_seen"]=tutorial_seen
	var file:=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(data))

func _draw_tutorial_highlight(canvas: Node2D) -> void:
	var key: String=str(tutorial.current().highlight)
	if key.begins_with("dispatch:") or key.begins_with("plan:"):
		key="dispatch_selected" if selected_unit>=0 else key.replace("dispatch:","plan:")
	var accent:=Color(GOLD,.8 if reduced_motion else .72+.25*sin(elapsed_ui*3))
	if key.begins_with("map_unit:"):
		var kind: String=key.trim_prefix("map_unit:")
		if selected_unit>=0 and selected>=0:
			var call_rect: Rect2=tactical_map.call_hit_rect(selected)
			if call_rect.has_area(): canvas.draw_rect(call_rect.grow(4),accent,false,3)
		elif tactical_map.has_method("hit_regions"):
			var any_crew: bool=false
			for hit: Dictionary in tactical_map.hit_regions():
				if hit.get("type","")=="unit":
					var unit: Dictionary=sim.get_unit(int(hit.get("id",-1)))
					if not unit.is_empty() and unit.kind==kind:
						canvas.draw_rect((hit.rect as Rect2).grow(3),accent,false,2)
						any_crew=true
			if not any_crew and tactical_map.has_method("base_hit_rect"):
				canvas.draw_rect((tactical_map.base_hit_rect(kind) as Rect2).grow(4),accent,false,3)
	elif key.begins_with("call:"):
		var ident: int=key.trim_prefix("call:").to_int()
		var call:=_incident(ident)
		if not call.is_empty():
			var point: Vector2=_map_rect().position+call.pos*_map_rect().size
			canvas.draw_rect(Rect2(point-Vector2(23,67),Vector2(46,47)),accent,false,3)
	else:
		for button in buttons:
			if str(button.id)==key:
				canvas.draw_rect((button.rect as Rect2).grow(4),accent,false,3)

func _begin_shift(index: int) -> void:
	_end_level_capture("restarted" if sim.running else "changed_level")
	var previous_run := shared_level_run_id
	shared_level_run_id = _new_capture_id("level%d" % BeaconCampaign.level_number(index))
	# 2.11: departments only change between levels. Players who dropped out and
	# did not return lose their reservation now; late arrivals get departments.
	if network.active and network.hosting: network.rebalance_roles()
	if network.active and network.hosting:
		# This reliable marker follows every event from the previous level. A
		# snapshot on another channel must not move a guest past those events.
		network.broadcast_event({"type": "level_transition", "previous_level_run_id": previous_run, "level_run_id": shared_level_run_id, "level_index": index})
	_level_ready_peers.clear()
	_waiting_for_briefings = not test_mode
	entry_popup = ""
	_route_cache_until = 0
	sim.start_shift(clampi(index,0,BeaconCampaign.PRACTICE_INDEX))
	if fx != null:
		fx.reset()
		fx.displayed_rescued = 0.0
	if dedicated_server:
		orders.clear()
		result_saved = false
		screen = "game"
		print("Dedicated server: Level %d waiting for players." % BeaconCampaign.level_number(index))
		return
	audio.reset_session()
	town.set_theme(index)
	selected=-1
	selected_unit=-1
	role_filter=""
	focused_unit=-1
	focused_unit_left=0
	action_feedback_left=0
	focus_open=false
	orders.clear()
	result_saved=false
	result_rating_sent=false
	save_timer=0
	focus_hold_left=0
	pressure_display=0
	urgency_cooldown=0
	screen="game"
	_reset_exploration_camera()
	ticker=str(BeaconCampaign.shift_data(index).get("introduction","All crews ready."))
	_begin_level_entry()
	_sync_capture()
	research.update_context({"shift":index,"mode":"co_op" if network.active else "solo","role":network.role})
	audio.play_cue("shift")
	_toast("You command %s" % network.departments_text() if network.active else "Pick a crew, then a call. 1–4: quick dispatch.")

func _finish_shift() -> void:
	if result_saved: return
	result_saved=true
	screen="results"
	_end_level_capture("completed")
	entry_popup = ""
	if dedicated_server:
		print("Dedicated server: shift ended. The first player can start the next shift or replay.")
		return
	if BeaconCampaign.is_practice(sim.shift_index):
		audio.play_cue("win")
	elif sim.won:
		unlocked=maxi(unlocked,mini(5,sim.shift_index+1))
		best_scores[str(sim.shift_index)]=maxi(int(best_scores.get(str(sim.shift_index),0)),sim.score)
		total_rescued+=sim.rescued
		audio.play_cue("win")
	else: audio.play_cue("lose")
	_save_progress()

func _select_incident(id: int) -> void:
	focus_hold_left=0
	if screen != "game": return
	# A crew is selected: clicking a call sends that crew there. Not to a "?"
	# call (playtest 15.10): that only opens its card, where it can be scouted,
	# and the crew stays selected for another call.
	var clicked: Dictionary = _incident(id)
	if selected_unit>=0 and not clicked.is_empty() and not bool(clicked.get("discovered", true)) and not tutorial_active:
		selected=id
		_toast("Unconfirmed call: scout it first (SCOUT button on its card, or Q). Your crew is still selected.")
		audio.play_cue("click")
		return
	if selected_unit>=0 and sim.get_unit(selected_unit).get("state", "") in ["idle", "return"]:
		var crew: Dictionary = sim.get_unit(selected_unit)
		var payload := {"incident_id":id,"kind":str(crew.get("kind","")),"unit_id":selected_unit}
		if not crew.is_empty() and (not tutorial_active or tutorial.can_action("dispatch",payload)):
			selected=id
			_command("dispatch",payload)
			return
	if tutorial_active and not tutorial.can_action("select",{"incident_id":id}): return
	selected=id
	if tutorial_active:
		tutorial.on_action("select",{"incident_id":id})
		_sync_tutorial()
	else:
		research.log_inspection(id)
	audio.play_cue("click")

func _cycle_incident() -> void:
	var calls:=_active_incidents()
	if calls.is_empty(): return
	var idx:=0
	for i in range(calls.size()):
		if int(calls[i].id)==selected: idx=(i+1)%calls.size(); break
	_select_incident(int(calls[idx].id))

func _command(action: String, payload: Dictionary) -> void:
	_route_cache_until = 0
	if screen != "game": return
	research.log_event("command_requested", {"action": action, "payload": payload, "actor_peer": multiplayer.get_unique_id()})
	if not network.can_do(action,-1,payload):
		research.log_event("command_result", {"action": action, "payload": payload, "actor_peer": multiplayer.get_unique_id(), "accepted": false, "reason": "department_not_owned"})
		var owner: int = network.owner_of(str(payload.get("kind","")))
		_toast("You command %s. Ask %s to send that crew." % [network.departments_text(), network.player_label(owner) if owner>0 else "a teammate"])
		return
	network.send_command(action,payload)
	if action == "withdraw":
		var withdrawn_id := int(payload.get("unit_id", -1))
		predicted_dispatches = predicted_dispatches.filter(func(p): return int(p.unit_id) != withdrawn_id)
	if action == "dispatch" and network.active and not network.hosting and sim.running:
		var id: int = int(payload.get("incident_id", -1))
		if sim.dispatch(id, str(payload.get("kind", "")), int(payload.get("unit_id", -1))):
			sim.drain_events()
			predicted_dispatches.append({"incident_id": id, "kind": str(payload.get("kind", "")), "unit_id": int(payload.get("unit_id", -1)), "until": Time.get_ticks_msec() + 1500})
			selected_unit = -1
			selected = id
			role_filter = ""
			focused_unit = -1
			focused_unit_left = 0

func _execute_command(action: String,payload: Dictionary,_peer_id: int) -> void:
	if action in ["entry_start", "entry_cancel"]:
		if (network.active and not network.hosting) or not _waiting_for_briefings or not _entry_owner(_peer_id): return
		if str(payload.get("level_run_id", "")) != shared_level_run_id: return
		if action == "entry_start":
			if not _all_entry_ready(): return
			_waiting_for_briefings = false
			entry_popup = ""
		else:
			_end_level_capture("preparation_cancelled")
			sim.running = false
			_waiting_for_briefings = false
			entry_popup = ""
			_level_ready_peers.clear()
			screen = "lobby" if network.active else "title"
		if not dedicated_server: _update_visibility()
		return
	if action == "level_ready":
		if network.hosting and network.roster.has(_peer_id) and str(payload.get("level_run_id", "")) == shared_level_run_id:
			_level_ready_peers[_peer_id] = true
			_check_level_ready()
		return
	if action == "change_role":
		var between_levels := screen in ["lobby", "results"] or (screen == "settings" and previous_screen in ["lobby", "results"])
		if between_levels and not sim.running and network._valid_payload(action, payload):
			if network.swap_role(_peer_id, int(payload.target_peer_id)):
				selected_unit = -1
				role_filter = ""
				predicted_dispatches.clear()
		return
	if action == "start_shift":
		if dedicated_server and screen in ["lobby", "results"] and network.can_start_session(_peer_id) and multiplayer.get_peers().has(_peer_id):
			_dedicated_shift_started = true
			var next_shift := sim.shift_index + 1 if screen == "results" and sim.won and sim.shift_index < 5 else (sim.shift_index if screen == "results" and not sim.won else 0)
			if payload.has("shift"): next_shift = clampi(int(payload.shift), 0, BeaconCampaign.PRACTICE_INDEX)
			_begin_shift(next_shift)
		return
	_route_cache_until = 0
	if not _simulation_active() or not sim.running:
		_record_command_result(action, payload, _peer_id, false, "level_not_active")
		return
	if tutorial_active and not tutorial.can_action(action,payload):
		_toast(str(tutorial.current().objective))
		return
	if not network.can_do(action,_peer_id,payload):
		_record_command_result(action, payload, _peer_id, false, "department_not_owned")
		return
	event_actor = _peer_id
	var local_command: bool = not network.active or _peer_id==multiplayer.get_unique_id()
	var id:=int(payload.get("incident_id",-1))
	var success:=false
	match action:
		"dispatch":
			success=sim.dispatch(id,str(payload.get("kind","")),int(payload.get("unit_id",-1)))
		"clear_road":
			# The crew must really belong to the department the sender commands.
			var crew: Dictionary = sim.get_unit(int(payload.get("unit_id",-1)))
			success=not crew.is_empty() and str(crew.kind)==str(payload.get("kind","")) and sim.clear_road(int(payload.get("road_event_id",-1)),int(crew.id))
		"withdraw":
			var crew: Dictionary = sim.get_unit(int(payload.get("unit_id", -1)))
			success = not crew.is_empty() and str(crew.kind) == str(payload.get("kind", "")) and sim.withdraw(int(crew.id))
		"scout": success=sim.scout(id)
		"supply": success=sim.supply(id)
		"special": success=sim.use_special()
		"ping": network.announce("%s: %s" % [network.player_label(_peer_id) if network.active else "Radio", str(payload.get("text","Help needed"))]); success=true
	if success:
		if action=="clear_road" and local_command:
			selected_unit=-1
			role_filter=""
		if action=="dispatch" and local_command:
			selected_unit=-1
			selected=id
			role_filter=""
			focused_unit=-1
			focused_unit_left=0
		if tutorial_active:
			tutorial.on_action(action,payload,true)
			_sync_tutorial()
		elif action=="ping": research.log_event(action,payload)
	else:
		var reason: String = "Crew unavailable or already assigned. Check the call's remaining needs." if action=="dispatch" else ("That crew can't clear this road right now." if action=="clear_road" else "Not available yet. Select an active call or let supplies recharge.")
		if action == "withdraw": reason = "That crew is no longer assigned to a call or road."
		if local_command: _toast(reason)
		elif network.has_method("broadcast_event"): network.call("broadcast_event",{"type":"action_denied","text":reason,"actor_peer":_peer_id})
	_process_events()
	_record_command_result(action, payload, _peer_id, success, "accepted" if success else "unavailable_or_invalid_target")
	event_actor = 0

func _record_command_result(action: String, payload: Dictionary, peer_id: int, accepted: bool, reason: String) -> void:
	if tutorial_active: return
	var result := {"type": "command_result", "action": action, "payload": payload, "actor_peer": peer_id,
		"accepted": accepted, "reason": reason, "level_run_id": shared_level_run_id,
		"level_index": sim.shift_index, "at": sim.elapsed, "research_only": true}
	if research != null: research.log_event("command_result", result)
	if network.active and network.hosting: network.broadcast_event(result)

func _process_events() -> void:
	for event in sim.drain_events():
		event["actor_peer"] = event_actor
		event["level_run_id"] = shared_level_run_id
		event["level_index"] = sim.shift_index
		if not event.has("at"): event["at"] = sim.elapsed
		if str(event.get("type", "")) == "shift_complete":
			# Presentation metadata only: simulation already converted these calls.
			var failed_ids: Array[int] = []
			for incident: Dictionary in sim.incidents:
				if incident.status == "failed" and is_equal_approx(float(incident.resolved_at), sim.elapsed):
					failed_ids.append(int(incident.id))
			event["failed_incident_ids"] = failed_ids
		_handle_game_event(event)
		if network.has_method("broadcast_event"):
			network.call("broadcast_event",event)

func _on_remote_event(event: Dictionary) -> void:
	var event_run := str(event.get("level_run_id", ""))
	if str(event.get("type", "")) == "level_transition":
		_announced_remote_runs[event_run] = true
		if str(_pending_transition_snapshot.get("level_run_id", "")) == event_run:
			var next_level := _pending_transition_snapshot
			_pending_transition_snapshot = {}
			_receive_snapshot(next_level)
		return
	if str(event.get("type", "")) == "shift_complete": _completed_remote_runs[event_run] = event.duplicate(true)
	if not event_run.is_empty() and (event_run != capture_run_id or not _session_screen()):
		if _pending_level_events.size() < 512: _pending_level_events.append(event.duplicate(true))
		return
	_handle_game_event(event)
	if str(event.get("type", "")) == "shift_complete" and not _pending_results_snapshot.is_empty() and str(_pending_results_snapshot.get("level_run_id", "")) == event_run:
		var terminal := _pending_results_snapshot
		_pending_results_snapshot = {}
		_receive_snapshot(terminal)

func _handle_game_event(event: Dictionary) -> void:
	if dedicated_server: return
	var type:=str(event.get("type",""))
	research.set_clock(sim.elapsed, sim.shift_index)
	if bool(event.get("research_only", false)) or type in ["chaos_phase_changed", "surge_warning", "surge_started", "surge_end"]:
		if not tutorial_active: research.log_event(type, event)
		return
	var message:=str(event.get("text",""))
	if message!="" and type!="action_denied":
		var event_call: Dictionary = _incident(int(event.get("incident_id",-1)))
		if not event_call.is_empty() and not bool(event_call.get("discovered",true)) and type in ["incident","spawn","incident_spawned","escalated"]:
			message="Unconfirmed report at %s. Scout before committing." % event_call.name
		ticker=("#%02d · " % int(event_call.id) if not event_call.is_empty() else "")+message
	var local_actor := not network.active or int(event.get("actor_peer",1))==multiplayer.get_unique_id()
	if not tutorial_active:
		var logged: Dictionary = event
		if event.has("path"):
			# The full route is for drawing only; keep research lines small.
			logged = event.duplicate()
			logged.erase("path")
		research.log_event("incident_spawned" if type=="incident" else type,logged)
	if BeaconCampaign.is_practice(sim.shift_index) and type in ["road_event", "bridge_flooded", "hazard_warning", "hazard_started"]:
		_toast(message)
		audio.play_cue("arrival")
		return
	if type in ["resolved","rescue","incident_resolved"]:
		audio.play_cue("rescue")
		if fx != null and event.get("pos") is Vector2:
			fx.rescue(event.pos, int(event.get("people",1)), rescued_anchor)
			var time_left: float = float(event.get("time_left", 99.0))
			var chain: int = int(event.get("combo", 0))
			if time_left <= 5.0:
				fx.banner("CLUTCH SAVE!  %ds LEFT" % maxi(1, ceili(time_left)), GOLD)
				audio.play_cue("combo", 1.25)
			elif chain >= 2:
				fx.banner("x%d CHAIN!" % chain, TEAL, chain >= 5)
				audio.play_cue("combo", minf(1.0 + 0.07 * chain, 1.7))
		if int(event.get("incident_id",-1))==selected:
			focus_hold_id=selected
			focus_hold_left=2.2
	elif type in ["incident","spawn","incident_spawned","new_incident"]:
		audio.play_cue("new_call")
	elif type in ["disruption","warning"]:
		_toast(message)
		audio.play_cue("alarm")
	elif type=="road_event":
		_toast(message)
		audio.play_cue("alarm")
	elif type=="bridge_flooded":
		_toast(message)
		audio.play_cue("alarm")
		if fx != null: fx.banner("%s FLOODED!" % str(event.get("bridge","Bridge")).to_upper(), Color("9fd3ff"), false)
	elif type=="bridge_open":
		_toast(message)
		audio.play_cue("arrival")
		if fx != null and event.get("pos") is Vector2: fx.road_open(event.pos, Color("9fd3ff"))
	elif type=="hazard_warning":
		var tint: Color = HAZARD_TINT.get(str(event.get("hazard_type","")), GOLD)
		audio.play_cue("hazard")
		if fx != null: fx.banner("⚠ %s IN %ds" % [str(event.get("title","Hazard")).to_upper(), int(BeaconCampaign.HAZARD_WARNING_SECONDS)], tint, false)
	elif type=="hazard_started":
		_toast(message)
		var hazard_type: String = str(event.get("hazard_type",""))
		audio.play_cue("power_down" if hazard_type=="blackout" else "wind")
		if fx != null:
			var title: String = {"blackout": "BLACKOUT!", "sandstorm": "SANDSTORM!", "squall": "SQUALL!"}.get(hazard_type, "HAZARD!")
			fx.banner(title, HAZARD_TINT.get(hazard_type, GOLD), true)
	elif type=="hazard_ended":
		_toast(message)
		audio.play_cue("power_up" if str(event.get("hazard_type",""))=="blackout" else "arrival")
	elif type=="road_cleared":
		_toast(message)
		var blackout: bool = str(sim.get_road_event(int(event.get("road_event_id",-1))).get("type",""))=="blackout"
		audio.play_cue("power_up" if blackout else "arrival")
		if blackout and fx != null: fx.banner("LIGHTS BACK ON!", GOLD, false)
		if fx != null and event.get("pos") is Vector2: fx.road_open(event.pos, KIND_COLOR.get(str(event.get("kind","")), GOLD))
	elif type=="road_clear_dispatched":
		audio.play_dispatch(str(event.get("kind", "")))
		_dispatch_fx(event)
	elif type == "critical":
		audio.queue_incident_cue("critical_incident", int(event.get("incident_id", -1)))
		town.alert()
	elif type in ["escalated","urgent"]:
		# A stage-3 escalation and its critical event can share the same tick.
		var call := _incident(int(event.get("incident_id", -1)))
		if int(event.get("hazard_stage", 0)) >= 3 or (not call.is_empty() and bool(call.get("critical_sent", false))):
			return
		if urgency_cooldown<=0:
			audio.play_cue("urgent")
			town.alert()
			urgency_cooldown=5.0
	elif type in ["arrival","arrived"]:
		audio.play_cue("arrival")
	elif type=="rapid_response":
		audio.play_cue("combo")
		if fx != null: fx.banner("RAPID RESPONSE!", TEAL, false)
	elif type in ["failed","incident_failed"]:
		audio.queue_incident_cue("incident_failed", int(event.get("incident_id", -1)))
		if fx != null and event.get("pos") is Vector2: fx.failed(event.pos)
	elif type == "shift_complete":
		var failed_ids: Array[int] = []
		failed_ids.assign(event.get("failed_incident_ids", []))
		audio.finish_incident_cues(failed_ids)
	elif type=="combo": audio.play_cue("combo")
	elif type=="dispatch":
		audio.play_dispatch(str(event.get("kind", "")))
		_dispatch_fx(event)
	elif type in ["scout","supply"]:
		audio.play_cue("upgrade")
		var effect: Dictionary = sim.last_action_effect
		action_feedback="%s: +%ds · safer, faster rescue" % ["Scouted" if type=="scout" else "Supply",roundi(float(effect.get("time_added",0)))]
		action_feedback_left=9.0
	elif type=="rally": audio.play_cue("boost")
	elif type=="dispatch_mismatch":
		_toast(message)
		audio.play_cue("fail")
	elif type == "unit_withdrawn":
		_route_cache_until = 0
		var withdrawn_id := int(event.get("unit_id", -1))
		predicted_dispatches = predicted_dispatches.filter(func(p): return int(p.unit_id) != withdrawn_id)
		if local_actor:
			selected_unit = -1
			role_filter = ""
			_toast(message)
			audio.play_cue("select")
	elif type=="action_denied" and local_actor: _toast(message)

# The route that draws itself when a crew leaves. A teammate's dispatch can
# reach a guest before the snapshot that carries the crew's new path, so the
# route comes from the event itself when the host sent one (playtest 19.10:
# the stale path drew a triangle back to the station).
func _dispatch_fx(event: Dictionary) -> void:
	if fx == null: return
	var crew: Dictionary = sim.get_unit(int(event.get("unit_id", -1)))
	if crew.is_empty(): return
	if event.get("path") is Array and event.get("from") is Vector2:
		crew = {"id": crew.id, "kind": crew.kind, "pos": event.from, "path": event.path, "path_index": 0}
	fx.dispatched(crew)

func _receive_snapshot(data: Dictionary) -> void:
	_route_cache_until = 0
	if network.hosting: return
	if _leaving_after_tlx: return # on the way out: the next level does not pull this player in
	var next_screen:=str(data.get("screen","game"))
	var incoming_run := str(data.get("level_run_id", ""))
	if network.active and next_screen == "game" and not capture_run_id.is_empty() and not incoming_run.is_empty() and incoming_run != capture_run_id and not _announced_remote_runs.has(incoming_run):
		_pending_transition_snapshot = data.duplicate(true)
		return
	# Reliable lifecycle events and snapshots travel on different channels.
	# Do not finalize a playing guest's level before its end events arrive.
	if next_screen == "results" and not capture_run_id.is_empty() and not incoming_run.is_empty() and incoming_run == capture_run_id and not _completed_remote_runs.has(incoming_run):
		_pending_results_snapshot = data.duplicate(true)
		return
	if screen=="results" and next_screen=="game":
		_submit_rating()
		result_rating_sent=false
	var previous_shift: int = sim.shift_index
	var previous_elapsed: float = sim.elapsed
	# A guest still in the level survey stays there while the host moves on; the
	# next level's briefing is set up once, and shown when the survey closes.
	var entering_session := not _session_screen() and not (screen == "level_survey" and _survey_next_screen == "game")
	var keep_menu := _session_screen() and screen != "game"
	var next_run_id := str(data.get("level_run_id", shared_level_run_id))
	var run_changed := not next_run_id.is_empty() and next_run_id != shared_level_run_id
	# A host that sends run IDs marks every new level and retry with a new ID.
	# Then a snapshot clock that is behind the guest's own clock is only a
	# correction (the guest ran ahead during a stall), never a new level.
	# Playtest 22.10: a 1.3 s server stall restarted a level 6 capture.
	var clock_went_back: bool = not data.has("level_run_id") and float(data.get("simulation", {}).get("elapsed", sim.elapsed)) + 1.0 < sim.elapsed
	if run_changed or int(data.get("simulation", {}).get("shift_index", sim.shift_index)) != sim.shift_index or clock_went_back:
		_end_level_capture("completed" if _completed_remote_runs.has(capture_run_id) else "changed_level")
		_pending_results_snapshot = {}
	shared_level_run_id = next_run_id
	_waiting_for_briefings = bool(data.get("waiting_for_briefings", false))
	_level_ready_peers = data.get("level_ready_peers", {}).duplicate()
	sim.apply_snapshot(data.get("simulation",{}))
	var restarting := run_changed or sim.shift_index != previous_shift or (not data.has("level_run_id") and sim.elapsed + 1.0 < previous_elapsed)
	if restarting and not data.has("level_run_id"): shared_level_run_id = _new_capture_id("received_level")
	if next_screen == "game" and (entering_session or restarting): _begin_level_entry()
	if next_screen == "game" and (entering_session or restarting): audio.reset_session(sim.incidents)
	if next_screen == "game" and sim.running and (entering_session or restarting): _reset_exploration_camera()
	host_speed = float(data.get("speed", 1.0))
	var now: int = Time.get_ticks_msec()
	if _last_snapshot_ms >= 0: _snapshot_gap_ms = lerpf(_snapshot_gap_ms, float(now - _last_snapshot_ms), 0.2)
	_last_snapshot_ms = now
	if next_screen == "game" and sim.running and not _waiting_for_briefings:
		# The snapshot left the host half a round trip ago; catch up to "now".
		sim.tick(clampf(network.round_trip_ms() * 0.0005, 0.0, 0.15) * host_speed)
		_reapply_predictions()
		sim.drain_events()
	if next_screen == "lobby" and not sim.running:
		entry_popup = ""
		_waiting_for_briefings = false
		_end_level_capture("preparation_cancelled")
		if screen == "level_survey": _survey_next_screen = "lobby"
		elif not (screen == "settings" and previous_screen == "lobby"): screen = "lobby"
	elif screen == "level_survey" and next_screen in ["game", "pause", "results", "help"]:
		_survey_next_screen = "results" if next_screen == "results" else "game"
	elif next_screen == "results" and screen == "settings" and previous_screen == "results":
		pass # A guest's settings opened from the results screen stay open until BACK.
	elif next_screen == "results" and screen == "tlx":
		pass # A guest's survey stays open while the host shows results.
	elif next_screen in ["game","pause","results","help"]:
		if next_screen != "game" or not keep_menu: screen=next_screen
	if next_screen == "results":
		_end_level_capture("completed")
		entry_popup = ""
	orders=data.get("orders",{})
	_sync_capture()
	var pending_events := _pending_level_events
	_pending_level_events = []
	for event: Dictionary in pending_events:
		if str(event.get("level_run_id", "")) == capture_run_id: _on_remote_event(event)
		elif not restarting: _pending_level_events.append(event)
	# Repainting the town backdrop is expensive; only do it when the shift changes.
	if sim.shift_index != previous_shift or screen != "game": town.set_theme(sim.shift_index)

# A guest's dispatch moves the crew on their own screen straight away. Until the
# host's snapshot shows the crew assigned, it is re-applied after every snapshot
# so the crew doesn't jump back to the station.
func _reapply_predictions() -> void:
	var now: int = Time.get_ticks_msec()
	var keep: Array[Dictionary] = []
	for p in predicted_dispatches:
		if now > int(p.until): continue
		var unit: Dictionary = sim.get_unit(int(p.unit_id))
		if unit.is_empty(): continue
		if int(unit.get("target", -1)) == int(p.incident_id) and str(unit.get("state", "")) != "idle": continue
		sim.dispatch(int(p.incident_id), str(p.kind), int(p.unit_id))
		keep.append(p)
	predicted_dispatches = keep

func _leave_network() -> void:
	_stop_capture()
	network.close()
	_restore_guest_progress()

func _network_ended() -> void:
	_stop_capture()
	if screen=="results": _submit_rating()
	_restore_guest_progress()
	if _leaving_after_tlx:
		# The room closed while this player fills in the survey on the way out:
		# keep the survey open (answers are then saved on this computer).
		if screen != "tlx": _leaving_after_tlx = false
		return
	leave_prompt = false
	screen="lobby"
	_toast(network.status)

func _restore_guest_progress() -> void:
	if not guest_progress.is_empty():
		sim.apply_snapshot(guest_progress)
		guest_progress.clear()
	if is_instance_valid(audio): audio.reset_session(sim.incidents)

# Settings → Devices: a dropdown list changed (device_pickers.gd).
func _on_device_chosen(kind: String, label: String) -> void:
	match kind:
		"input": _toast("Microphone: " + label)
		"output":
			_toast("Sound output: " + label)
			audio.play_test_sound()
		"monitor": _toast("Monitor: " + label)

func _toggle_fullscreen() -> void:
	if Engine.is_embedded_in_editor():
		_toast("Fullscreen is not available while the game runs inside the Godot editor. In the Game tab's ⋮ menu, untick \"Embed Game on Next Play\".")
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _toggle(id: String) -> void:
	match id:
		"music": music_enabled=not music_enabled; audio.set_music_enabled(music_enabled)
		"sfx": sfx_enabled=not sfx_enabled; audio.set_sfx_enabled(sfx_enabled)
		"motion": reduced_motion=not reduced_motion
		"fullscreen": _toggle_fullscreen()
		"perf": show_perf = not show_perf
		"research":
			research_enabled = not research_enabled
			if research_enabled:
				study_consent_agreed = true
			if not research_enabled: research.set_enabled(false)
			_sync_capture()
		"mic": voice.set_mic_enabled(not voice.mic_enabled)
		"voice_consent": voice.set_recording_consent(not voice.recording_consent)
		"voice_record": voice.set_recording_enabled(not voice.recording_enabled)
	_save_progress(screen=="settings" and previous_screen=="pause")

func _submit_rating() -> void:
	result_rating_sent = true

func _save_progress(include_session: bool = false) -> void:
	if dedicated_server: return
	if tutorial_active or test_mode or (network.active and not network.hosting): return
	var data:={"version":2,"tutorial_completed":tutorial_completed,"tutorial_seen":tutorial_seen,"unlocked":unlocked,"best_scores":best_scores,"total_rescued":total_rescued,"credits":sim.credits,"upgrades":sim.upgrades,"settings":{"music":music_enabled,"sfx":sfx_enabled,"reduced_motion":reduced_motion,"research":research_enabled,"level_order":level_order}}
	if include_session and sim.running and not sim.finished: data["session"]=sim.snapshot()
	elif FileAccess.file_exists(SAVE_PATH) and not sim.finished:
		var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if old is Dictionary and old.has("session"): data["session"]=old.session
	var file:=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		has_resume=data.has("session")

func _load_save() -> void:
	if dedicated_server: return
	if not FileAccess.file_exists(SAVE_PATH): return
	var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary: return
	tutorial_completed=bool(data.get("tutorial_completed",false))
	tutorial_seen=bool(data.get("tutorial_seen",tutorial_completed))
	has_resume=data.has("session")
	unlocked=clampi(int(data.get("unlocked",0)),0,5)
	best_scores=data.get("best_scores",{})
	total_rescued=int(data.get("total_rescued",0))
	sim.credits=int(data.get("credits",0))
	sim.upgrades=data.get("upgrades",{})
	var settings: Dictionary=data.get("settings",{})
	music_enabled=settings.get("music",true)
	sfx_enabled=settings.get("sfx",true)
	reduced_motion=settings.get("reduced_motion",false)
	level_order=posmod(int(settings.get("level_order",0)),StudyCounterbalance.ORDERS.size())
	
	research_enabled=false

func _resume_shift() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if data is Dictionary and data.has("session"):
			_end_level_capture("resumed_level")
			shared_level_run_id = _new_capture_id("resume")
			sim.apply_snapshot(data.session)
			audio.reset_session(sim.incidents)
			screen="game"
			_reset_exploration_camera()
			result_saved=false
			selected=-1
			focus_hold_left=0
			pressure_display=sim.pressure_level()
			result_rating_sent=false
			save_timer=0
			town.set_theme(sim.shift_index)
			_begin_level_entry()
			_sync_capture()
			return
	_toast("No suspended shift yet. Choose a shift to get started.")

func _incident(id: int) -> Dictionary:
	for item in sim.incidents:
		if int(item.id)==id: return item
	return {}

func _active_incidents() -> Array:
	var result: Array=[]
	for call in sim.incidents:
		if call.status in ["active","working"]: result.append(call)
	result.sort_custom(func(a,b): return a.deadline<b.deadline)
	return result

func _available_units(kind: String) -> int:
	return sim.available_count(kind)

func _assigned_count(call: Dictionary,kind: String) -> int:
	var n:=0
	for unit in sim.units:
		if int(unit.target)==int(call.id) and unit.kind==kind and unit.state in ["travel","working"]: n+=1
	return n

func _call_status(call: Dictionary) -> String:
	if float(call.progress)>0:
		return str({"contain":"CONTAINING THE DANGER","rescue":"BRINGING PEOPLE TO SAFETY","secure":"SECURING THE SCENE"}.get(call.get("phase",""),"RESCUE IN PROGRESS"))
	if str(call.get("phase",""))=="deploy": return "CREWS GETTING INTO POSITION"
	if float(call.get("hazard",0))>.7: return "CRITICAL · SEND HELP"
	var sent:=0
	var needed:=0
	var missing: Array[String] = []
	for kind in DEPARTMENTS:
		sent+=_assigned_count(call,kind)
		needed+=int(call.needs.get(kind,0))
		if call.discovered and _assigned_count(call,kind)<int(call.needs.get(kind,0)): missing.append(KIND_SHORT[kind])
	if not call.discovered: return "UNCONFIRMED REPORT"
	if not missing.is_empty(): return ("STILL NEEDS " if sent>0 else "NEEDS ") + " + ".join(missing)
	return "CREWS EN ROUTE"

func _boost_text() -> String:
	return "SPEED BOOST" if sim.special_cooldown<=0 else "SPEED BOOST %ds"%ceili(sim.special_cooldown)

func _toast(message: String) -> void:
	if dedicated_server:
		print(message)
		return
	toast_text=message
	toast_left=5.0

func _time(seconds: float) -> String:
	var secs:=maxi(0,ceili(seconds))
	return "%02d:%02d"%[secs/60,secs%60]

func _short(text: String,count: int) -> String:
	return text if text.length()<=count else text.left(count-1)+"…"

# Every IPv4 address another computer could use to reach this one (home/school LAN, Tailscale/ZeroTier VPN).
func _local_addresses() -> Array[String]:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."): continue
		if not found.has(address): found.append(address)
	found.sort_custom(func(a,b): return (0 if a.begins_with("192.168.") else 1) < (0 if b.begins_with("192.168.") else 1))
	if found.is_empty(): found.append("127.0.0.1 (this computer only)")
	return found.slice(0,3)

func _celebrate(center: Vector2) -> void:
	if reduced_motion: return
	for i in range(22):
		particles.append({"pos":center,"velocity":Vector2.from_angle(randf()*TAU)*randf_range(30,100),"life":randf_range(0.5,1.3),"color":[TEAL,GOLD,CORAL][i%3]})

func _capture_later(path: String) -> void:
	await get_tree().create_timer(4).timeout
	await RenderingServer.frame_post_draw
	var image:=get_viewport().get_texture().get_image()
	image.save_png(path)
