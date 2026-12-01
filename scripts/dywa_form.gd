extends Control

# DYWA (Gampe, Hamann & Carstengerdes, 2026): continuous workload curve (1..5,
# dashed optimal at 3, light grid lines, generic example, free-text events).
signal changed

const DYWA_MIN := 1.0
const DYWA_MAX := 5.0
const DYWA_OPT := 3.0
const CURVE_POINTS := 101
const PLOT := Rect2(96, 14, 860, 440)
const EXAMPLE_BOX := Rect2(984, 14, 296, 206)

var duration_s := 330.0
var raw_points: Array = []
var curve: Array[float] = []
var annotations: Array[Dictionary] = []
var annotating := false
var _drawing := false
var _draw_start_ms := 0
var _pending: Dictionary = {}
var _pending_dir := "up"
var _popup: Panel
var _dir_up_btn: Button
var _dir_down_btn: Button
var _free_text: LineEdit
var _when_label: Label

func build() -> void:
	position = Vector2(80, 218)
	size = Vector2(1280, 540)
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_popup()
	queue_redraw()

func _build_popup() -> void:
	_popup = Panel.new()
	_popup.size = Vector2(360, 178)
	_popup.visible = false
	_popup.z_index = 30
	add_child(_popup)
	_when_label = Label.new()
	_when_label.position = Vector2(14, 10)
	_when_label.add_theme_font_size_override("font_size", 13)
	_when_label.add_theme_color_override("font_color", Color("90afb2"))
	_popup.add_child(_when_label)
	_dir_up_btn = Button.new()
	_dir_up_btn.text = "Workload went UP"
	_dir_up_btn.toggle_mode = true
	_dir_up_btn.position = Vector2(14, 36)
	_dir_up_btn.size = Vector2(160, 32)
	_dir_up_btn.pressed.connect(func(): _set_dir("up"))
	_popup.add_child(_dir_up_btn)
	_dir_down_btn = Button.new()
	_dir_down_btn.text = "Workload went DOWN"
	_dir_down_btn.toggle_mode = true
	_dir_down_btn.position = Vector2(184, 36)
	_dir_down_btn.size = Vector2(162, 32)
	_dir_down_btn.pressed.connect(func(): _set_dir("down"))
	_popup.add_child(_dir_down_btn)
	var ft_lbl := Label.new()
	ft_lbl.text = "What caused this change? (in your own words)"
	ft_lbl.position = Vector2(14, 76)
	ft_lbl.add_theme_font_size_override("font_size", 13)
	_popup.add_child(ft_lbl)
	_free_text = LineEdit.new()
	_free_text.position = Vector2(14, 98)
	_free_text.size = Vector2(332, 32)
	_free_text.max_length = 160
	_free_text.placeholder_text = "Describe briefly..."
	_popup.add_child(_free_text)
	var save_btn := Button.new()
	save_btn.text = "Add marker"
	save_btn.position = Vector2(14, 138)
	save_btn.size = Vector2(160, 30)
	save_btn.pressed.connect(confirm_popup)
	_popup.add_child(save_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.position = Vector2(184, 138)
	cancel_btn.size = Vector2(162, 30)
	cancel_btn.pressed.connect(cancel_popup)
	_popup.add_child(cancel_btn)

func _set_dir(d: String) -> void:
	_pending_dir = d
	if _dir_up_btn != null: _dir_up_btn.button_pressed = (d == "up")
	if _dir_down_btn != null: _dir_down_btn.button_pressed = (d == "down")

func popup_open() -> bool:
	return _popup != null and _popup.visible

func reset(level_duration_s: float = 330.0) -> void:
	duration_s = maxf(30.0, level_duration_s)
	raw_points.clear()
	curve.clear()
	annotations.clear()
	annotating = false
	_drawing = false
	cancel_popup()
	queue_redraw()
	changed.emit()

func has_valid_curve() -> bool:
	return curve.size() == CURVE_POINTS

func set_synthetic_stroke(points: Array) -> void:
	raw_points = points.duplicate(true)
	_finish_stroke()

func add_free_text_event(progress: float, direction: String, text: String) -> void:
	if not has_valid_curve(): return
	var p := clampf(progress, 0.0, 1.0)
	var idx := roundi(p * (CURVE_POINTS - 1))
	annotations.append({"progress": snappedf(p, 0.001), "time_s": snappedf(p * duration_s, 0.1),
		"workload": curve[idx], "direction": "down" if direction == "down" else "up",
		"categories": [], "text": text.strip_edges()})
	annotations.sort_custom(func(a, b): return float(a.progress) < float(b.progress))
	queue_redraw()
	changed.emit()

func enter_annotation_mode() -> void:
	if not has_valid_curve(): return
	annotating = true
	queue_redraw()
	changed.emit()

func remove_last_annotation() -> void:
	if not annotations.is_empty():
		annotations.pop_back()
		queue_redraw()
		changed.emit()

func _to_xy(p: float, v: float) -> Vector2:
	return Vector2(PLOT.position.x + p * PLOT.size.x, PLOT.position.y + ((DYWA_MAX - v) / (DYWA_MAX - DYWA_MIN)) * PLOT.size.y)

func _from_pos(pos: Vector2) -> Vector2:
	var p := clampf((pos.x - PLOT.position.x) / PLOT.size.x, 0.0, 1.0)
	var v := clampf(DYWA_MAX - ((pos.y - PLOT.position.y) / PLOT.size.y) * (DYWA_MAX - DYWA_MIN), DYWA_MIN, DYWA_MAX)
	return Vector2(p, v)

func _gui_input(event: InputEvent) -> void:
	if popup_open(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and PLOT.grow(8).has_point(event.position):
			if annotating:
				_open_annotation_at(event.position)
			else:
				_drawing = true
				_draw_start_ms = Time.get_ticks_msec()
				raw_points.clear()
				curve.clear()
				annotations.clear()
				var pv := _from_pos(event.position)
				raw_points.append([pv.x, pv.y, 0])
				queue_redraw()
			accept_event()
		elif not event.pressed and _drawing:
			_finish_stroke()
			accept_event()
	elif event is InputEventMouseMotion and _drawing:
		var pv := _from_pos(event.position)
		raw_points.append([pv.x, pv.y, Time.get_ticks_msec() - _draw_start_ms])
		queue_redraw()
		accept_event()

func _finish_stroke() -> void:
	_drawing = false
	if raw_points.size() < 2: return
	var min_p := 1.0
	var max_p := 0.0
	for pt in raw_points:
		min_p = minf(min_p, float(pt[0]))
		max_p = maxf(max_p, float(pt[0]))
	if (max_p - min_p) >= 0.90:
		curve = _resample()
	queue_redraw()
	changed.emit()

func _resample() -> Array[float]:
	var sorted := raw_points.duplicate()
	sorted.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var bins: Array = []
	for _i in range(CURVE_POINTS): bins.append([])
	for pt in sorted:
		bins[clampi(roundi(float(pt[0]) * (CURVE_POINTS - 1)), 0, CURVE_POINTS - 1)].append(float(pt[1]))
	var known: Array = []
	for i in range(CURVE_POINTS):
		if not bins[i].is_empty():
			var s := 0.0
			for val in bins[i]: s += float(val)
			known.append([i, s / bins[i].size()])
	var out: Array[float] = []
	if known.size() < 2: return out
	for i in range(CURVE_POINTS):
		var lo: Array = known[0]
		var hi: Array = known[known.size() - 1]
		for k in known:
			if int(k[0]) <= i: lo = k
			if int(k[0]) >= i:
				hi = k
				break
		var val := float(lo[1]) if int(hi[0]) == int(lo[0]) else float(lo[1]) + (float(hi[1]) - float(lo[1])) * float(i - int(lo[0])) / float(int(hi[0]) - int(lo[0]))
		out.append(snappedf(val, 0.001))
	return out

func _open_annotation_at(pos: Vector2) -> void:
	if not has_valid_curve(): return
	var pv := _from_pos(pos)
	var idx := roundi(pv.x * (CURVE_POINTS - 1))
	_pending = {"progress": snappedf(pv.x, 0.001), "workload": curve[idx]}
	_set_dir("up" if curve[idx] >= curve[maxi(0, idx - 4)] else "down")
	_free_text.text = ""
	var secs := roundi(pv.x * duration_s)
	_when_label.text = "At %d:%02d into the level" % [secs / 60, secs % 60]
	_popup.position = Vector2(clampf(pos.x - 180.0, PLOT.position.x, PLOT.end.x - _popup.size.x), clampf(pos.y + 12.0, PLOT.position.y, PLOT.end.y - _popup.size.y))
	_popup.visible = true
	_free_text.grab_focus()

func confirm_popup() -> void:
	if _pending.is_empty(): return
	add_free_text_event(float(_pending.progress), _pending_dir, _free_text.text)
	cancel_popup()

func cancel_popup() -> void:
	_pending = {}
	if _free_text != null and _free_text.has_focus(): _free_text.release_focus()
	if _popup != null: _popup.visible = false

func answers() -> Dictionary:
	if not has_valid_curve(): return {}
	var sum_v := 0.0
	var min_v := 99.0
	var max_v := -99.0
	var pairs: Array = []
	for i in range(CURVE_POINTS):
		var v := curve[i]
		sum_v += v
		min_v = minf(min_v, v)
		max_v = maxf(max_v, v)
		pairs.append([snappedf(float(i) / (CURVE_POINTS - 1), 0.001), v])
	var mean_v := sum_v / CURVE_POINTS
	var raw_clean: Array = []
	for pt in raw_points:
		raw_clean.append([snappedf(float(pt[0]), 0.0001), snappedf(float(pt[1]), 0.001), int(pt[2])])
	return {
		"instrument": "DYWA (Gampe, Hamann & Carstengerdes, 2026)",
		"scale": {"min": 1, "max": 5, "optimal": 3, "anchors": {"1": "Very low", "3": "Optimal", "5": "Very high"}},
		"task_duration_s": duration_s,
		"curve": pairs,
		"raw": raw_clean,
		"annotations": annotations.duplicate(true),
		"summary": {"mean": snappedf(mean_v, 0.001), "max": max_v, "min": min_v, "mean_deviation_from_optimal": snappedf(mean_v - DYWA_OPT, 0.001), "events": annotations.size()},
		"completed_unix_ms": int(Time.get_unix_time_from_system() * 1000.0)
	}

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(PLOT, Color("10252b"), true)
	draw_rect(PLOT, Color("355966"), false, 1.5)
	for v in [1, 2, 3, 4, 5]:
		var y := _to_xy(0.0, float(v)).y
		if v == 3: draw_dashed_line(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), Color("70d2ba"), 2.0, 7.0)
		else: draw_line(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), Color(1, 1, 1, 0.12), 1.0)
	var y_labels := {5: "Very high", 3: "Optimal", 1: "Very low"}
	for v in [5, 3, 1]:
		var y := _to_xy(0.0, float(v)).y
		draw_string(font, Vector2(0, y + 5), y_labels[v], HORIZONTAL_ALIGNMENT_RIGHT, PLOT.position.x - 12, 13, Color("70d2ba") if v == 3 else Color("90afb2"))
	var s := 0.0
	while s <= duration_s + 0.01:
		var x := _to_xy(s / duration_s, DYWA_MIN).x
		draw_line(Vector2(x, PLOT.end.y), Vector2(x, PLOT.end.y + 6), Color("5d7d82"), 1.0)
		draw_string(font, Vector2(x - 20, PLOT.end.y + 22), "%d:%02d" % [int(s) / 60, int(round(s)) % 60], HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color("90afb2"))
		s += 60.0
	draw_string(font, Vector2(PLOT.position.x, PLOT.end.y + 42), "Start", HORIZONTAL_ALIGNMENT_LEFT, 80, 12, Color("90afb2"))
	draw_string(font, Vector2(PLOT.end.x - 80, PLOT.end.y + 42), "End", HORIZONTAL_ALIGNMENT_RIGHT, 80, 12, Color("90afb2"))
	var pts := PackedVector2Array()
	if has_valid_curve():
		for i in range(CURVE_POINTS): pts.append(_to_xy(float(i) / (CURVE_POINTS - 1), curve[i]))
	else:
		for pt in raw_points: pts.append(_to_xy(float(pt[0]), float(pt[1])))
	if pts.size() > 1: draw_polyline(pts, Color("5cc3cf"), 3.0, true)
	for i in range(annotations.size()):
		var a: Dictionary = annotations[i]
		var xy := _to_xy(float(a.progress), float(a.workload))
		var up := str(a.direction) != "down"
		var tail := xy.y - 42.0 if up else xy.y + 42.0
		draw_line(Vector2(xy.x, tail), Vector2(xy.x, xy.y - 6.0 if up else xy.y + 6.0), Color("f08a6c"), 2.0)
		draw_circle(Vector2(xy.x, tail), 10.0, Color("f08a6c"))
		draw_string(font, Vector2(xy.x - 10, tail + 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Color.WHITE)
	draw_rect(EXAMPLE_BOX, Color("10252b"), true)
	draw_rect(EXAMPLE_BOX, Color("355966"), false, 1.0)
	draw_string(font, EXAMPLE_BOX.position + Vector2(12, 22), "GENERIC EXAMPLE (HOW TO DRAW)", HORIZONTAL_ALIGNMENT_LEFT, 272, 11, Color("70d2ba"))
	var mini := Rect2(EXAMPLE_BOX.position + Vector2(12, 34), Vector2(EXAMPLE_BOX.size.x - 24, 96))
	draw_rect(mini, Color("0b1a1f"), true)
	draw_dashed_line(Vector2(mini.position.x, mini.get_center().y), Vector2(mini.end.x, mini.get_center().y), Color("70d2ba"), 1.0, 4.0)
	var ex := PackedVector2Array([mini.position + Vector2(0, 68), mini.position + Vector2(mini.size.x * 0.25, 52), mini.position + Vector2(mini.size.x * 0.52, 22), mini.position + Vector2(mini.size.x * 0.78, 48), mini.position + Vector2(mini.size.x, 42)])
	draw_polyline(ex, Color("5cc3cf"), 2.0, true)
	draw_circle(ex[2] + Vector2(0, -12), 5.0, Color("f08a6c"))
	draw_string(font, EXAMPLE_BOX.position + Vector2(12, 150), "1. Draw 1 line from Start to End.", HORIZONTAL_ALIGNMENT_LEFT, 272, 12, Color("f4e9d2"))
	draw_string(font, EXAMPLE_BOX.position + Vector2(12, 168), "2. Click NEXT, then click moments on", HORIZONTAL_ALIGNMENT_LEFT, 272, 12, Color("90afb2"))
	draw_string(font, EXAMPLE_BOX.position + Vector2(12, 186), "   your line to explain changes.", HORIZONTAL_ALIGNMENT_LEFT, 272, 12, Color("90afb2"))
	var ay := EXAMPLE_BOX.end.y + 24.0
	draw_string(font, Vector2(EXAMPLE_BOX.position.x, ay), "MARKED EVENTS (%d)" % annotations.size(), HORIZONTAL_ALIGNMENT_LEFT, 290, 12, Color("70d2ba"))
	for i in range(maxi(0, annotations.size() - 6), annotations.size()):
		ay += 22.0
		var a: Dictionary = annotations[i]
		var secs := roundi(float(a.time_s))
		draw_string(font, Vector2(EXAMPLE_BOX.position.x, ay), ("%d. %d:%02d (%s) %s" % [i + 1, secs / 60, secs % 60, str(a.direction).to_upper(), str(a.text)]).left(40), HORIZONTAL_ALIGNMENT_LEFT, 296, 12, Color("f4e9d2"))
