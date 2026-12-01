extends Control

# DYWA, the workload curve (Gampe, Hamann & Carstengerdes, 2026; DLR-IB-FL-BS-2026-89,
# GUI DOI 10.5281/zenodo.22890862), asked in the game after every level.
# The player draws one line from the start to the end of the level: how their
# workload went, from very low (1) over optimal (3) to very high (5). Then they
# can mark the moments where it went up or down and say in their own words what
# happened.
#
# Anja Gampe's advice (09.11 and 19.11):
#   - no coloured band around the optimum and no other cue where to draw; light
#     horizontal lines are fine, the optimum is only a dashed line
#   - the time axis shows only the start and the end of the level (no minutes)
#   - a small generic example makes it easier; it must not look like a level
#   - moments are described in free text only (no categories to pick from)
# main.gd draws the page title, the instructions and the buttons (screen
# "level_survey"); this control holds the drawing area and the marked moments.

signal changed

const MIN_V := 1.0
const MAX_V := 5.0
const OPT_V := 3.0
const CURVE_POINTS := 101
const MIN_COVERAGE := 0.9 # the line must cover 90% of the level, left to right
const TEXT_MAX := 160
const SIZE := Vector2(1280, 500)
const PLOT := Rect2(120, 16, 860, 400)
const EXAMPLE := Rect2(1016, 16, 264, 196)
const MARKED := Rect2(1016, 236, 264, 250)
const INK := Color("102832")
const PANEL := Color("193944")
const PANEL_LIGHT := Color("214956")
const CREAM := Color("f4e9d2")
const MUTED := Color("90afb2")
const TEAL := Color("70d2ba")
const GOLD := Color("efc66e")
const CORAL := Color("f28b71")
const GRID := Color(0.56, 0.69, 0.70, 0.22)
# The generic example: a made-up line that does not follow any level.
const EXAMPLE_CURVE := [[0.0, 2.2], [0.12, 2.5], [0.25, 3.3], [0.38, 3.0], [0.5, 2.6], [0.62, 3.6], [0.74, 4.2], [0.86, 3.4], [1.0, 2.9]]
const EXAMPLE_MOMENT := 0.62

var mode := "draw" # "draw": drawing the line; "moments": marking moments on it
var raw: Array = [] # [progress 0-1, workload 1-5, ms since the stroke started]
var curve: Array = [] # CURVE_POINTS values, empty until a valid line is drawn
var moments: Array = [] # {progress, workload, direction, text, time_s}
var status := ""
var font: Font
var _drawing := false
var _stroke_started_ms := 0
var _pending := {}
var popup: PanelContainer
var popup_text: LineEdit
var popup_up: Button
var popup_down: Button
var popup_add: Button
var popup_error: Label
var _list: VBoxContainer

func build() -> void:
	font = ThemeDB.fallback_font
	position = Vector2(80, 250)
	size = SIZE
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_list()
	_build_popup()
	clear()

## Start over: no line, no moments, back to drawing.
func clear() -> void:
	mode = "draw"
	raw.clear()
	curve.clear()
	moments.clear()
	status = ""
	_drawing = false
	_close_popup()
	_refresh_list()
	queue_redraw()
	changed.emit()

func has_curve() -> bool:
	return curve.size() == CURVE_POINTS

## After the line is drawn: clicks on the drawing area now mark moments.
func begin_moments() -> void:
	if not has_curve(): return
	mode = "moments"
	status = ""
	queue_redraw()
	changed.emit()

func popup_open() -> bool:
	return popup != null and popup.visible

func close_popup() -> void:
	_close_popup()

## The answer as saved in the level survey file. duration_s: level length.
func result(duration_s: float) -> Dictionary:
	if not has_curve(): return {}
	var total := 0.0
	var top := MIN_V
	var bottom := MAX_V
	for v: float in curve:
		total += v
		top = maxf(top, v)
		bottom = minf(bottom, v)
	var mean := total / curve.size()
	var points: Array = []
	for i in range(curve.size()): points.append([snappedf(float(i) / (CURVE_POINTS - 1), 0.001), curve[i]])
	var raw_out: Array = []
	for p: Array in raw: raw_out.append([snappedf(p[0], 0.0001), snappedf(p[1], 0.001), int(p[2])])
	var marked: Array = []
	for m: Dictionary in moments:
		var row := m.duplicate()
		row["time_s"] = snappedf(float(m.progress) * duration_s, 0.1)
		marked.append(row)
	return {"instrument": "DYWA (Gampe, Hamann & Carstengerdes, 2026)",
		"scale": {"min": MIN_V, "max": MAX_V, "optimal": OPT_V, "anchors": {"1": "Very low", "3": "Optimal", "5": "Very high"}},
		"x_axis": "start and end of the level only", "label_condition": "text_only", "example_shown": "generic",
		"level_duration_s": snappedf(duration_s, 0.1), "curve": points, "raw": raw_out, "moments": marked,
		"summary": {"mean": snappedf(mean, 0.001), "max": snappedf(top, 0.001), "min": snappedf(bottom, 0.001),
			"mean_deviation_from_optimal": snappedf(mean - OPT_V, 0.001), "moments": marked.size()}}

# ----------------------------------------------------------------- for tests
## Draw a line through these [progress, workload] points, as the mouse would.
func draw_points(points: Array) -> void:
	_start_stroke(_to_xy(float(points[0][0]), float(points[0][1])))
	for i in range(1, points.size()):
		var a: Array = points[i - 1]
		var b: Array = points[i]
		for k in range(1, 9):
			var t := k / 8.0
			_extend_stroke(_to_xy(lerpf(a[0], b[0], t), lerpf(a[1], b[1], t)))
	_end_stroke()

func add_moment(progress: float, direction: String, text: String) -> bool:
	if not has_curve(): return false
	_pending = {"progress": snappedf(clampf(progress, 0.0, 1.0), 0.001), "workload": _curve_at(progress)}
	popup_text.text = text
	_set_direction(direction)
	return _add_pending()

# ------------------------------------------------------------------- drawing
func _draw() -> void:
	draw_style_box(_box(PANEL), Rect2(PLOT.position - Vector2(8, 8), PLOT.size + Vector2(16, 16)))
	for v in range(int(MIN_V), int(MAX_V) + 1):
		var y := _to_xy(0.0, v).y
		if v == int(OPT_V): _dashed(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), TEAL, 2.0)
		else: draw_line(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), GRID, 1.0)
	_right_text("Very high", Vector2(PLOT.position.x - 14, _to_xy(0, MAX_V).y + 6), 15, MUTED)
	_right_text("Optimal", Vector2(PLOT.position.x - 14, _to_xy(0, OPT_V).y + 6), 15, TEAL)
	_right_text("Very low", Vector2(PLOT.position.x - 14, _to_xy(0, MIN_V).y + 6), 15, MUTED)
	draw_string(font, Vector2(PLOT.position.x, PLOT.end.y + 34), "Start of the level", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MUTED)
	_right_text("End of the level", Vector2(PLOT.end.x, PLOT.end.y + 34), 15, MUTED)
	var line := PackedVector2Array()
	if has_curve():
		for i in range(curve.size()): line.append(_to_xy(float(i) / (CURVE_POINTS - 1), curve[i]))
	else:
		for p: Array in raw: line.append(_to_xy(p[0], p[1]))
	if line.size() > 1: draw_polyline(line, GOLD, 4.0, true)
	for i in range(moments.size()): _marker(moments[i], i + 1, 1.0)
	if not _pending.is_empty(): _marker(_pending, moments.size() + 1, 0.55)
	if status != "": draw_string(font, Vector2(PLOT.position.x, PLOT.end.y + 66), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CORAL)
	_draw_example()
	if mode == "moments" or not moments.is_empty():
		draw_string(font, MARKED.position + Vector2(0, 16), "MOMENTS YOU MARKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEAL)
		if moments.is_empty(): draw_string(font, MARKED.position + Vector2(0, 44), "None yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)

func _draw_example() -> void:
	draw_style_box(_box(PANEL, Color(0.56, 0.69, 0.70, 0.35)), EXAMPLE)
	draw_string(font, EXAMPLE.position + Vector2(14, 24), "EXAMPLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEAL)
	var area := Rect2(EXAMPLE.position + Vector2(16, 36), Vector2(EXAMPLE.size.x - 32, 92))
	for v in range(1, 6):
		var y := area.end.y - (v - 1) / 4.0 * area.size.y
		if v == 3: _dashed(Vector2(area.position.x, y), Vector2(area.end.x, y), TEAL, 1.0)
		else: draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRID, 1.0)
	var points := PackedVector2Array()
	for i in range(41):
		var p := i / 40.0
		points.append(Vector2(area.position.x + p * area.size.x, area.end.y - (_example_at(p) - 1.0) / 4.0 * area.size.y))
	draw_polyline(points, Color(GOLD, 0.8), 2.5, true)
	var at := Vector2(area.position.x + EXAMPLE_MOMENT * area.size.x, area.end.y - (_example_at(EXAMPLE_MOMENT) - 1.0) / 4.0 * area.size.y)
	draw_line(at + Vector2(0, -6), at + Vector2(0, -22), CORAL, 2.0)
	draw_circle(at + Vector2(0, -28), 8, CORAL)
	_center_text("1", at + Vector2(0, -23), 11, INK)
	_wrap_text("Only an example: your line can look completely different. 1 = a moment you describe in your own words.", EXAMPLE.position + Vector2(14, 152), EXAMPLE.size.x - 28, 12, MUTED, 16)

## A numbered pin on the line: above it with an up arrow when the workload went
## up, below it with a down arrow when it went down.
func _marker(m: Dictionary, number: int, alpha: float) -> void:
	var at := _to_xy(float(m.progress), float(m.workload))
	var up := str(m.get("direction", "up")) != "down"
	var pin := Vector2(at.x, at.y - 40.0 if up else at.y + 40.0)
	var color := Color(CORAL, alpha)
	draw_circle(at, 4, color)
	draw_line(at, pin, color, 2.0)
	draw_circle(pin, 12, color)
	_center_text(str(number), pin + Vector2(0, 5), 13, INK)
	var a := pin + Vector2(20, 0)
	var arrow := PackedVector2Array([a + Vector2(0, -7), a + Vector2(-6, 4), a + Vector2(6, 4)]) if up else PackedVector2Array([a + Vector2(0, 7), a + Vector2(-6, -4), a + Vector2(6, -4)])
	draw_colored_polygon(arrow, color)

# --------------------------------------------------------------------- input
func _gui_input(event: InputEvent) -> void:
	if popup_open(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var inside := Rect2(PLOT.position - Vector2(10, 10), PLOT.size + Vector2(20, 20)).has_point(event.position)
		if event.pressed and inside:
			if mode == "draw": _start_stroke(event.position)
			else: _place_moment(event.position)
			accept_event()
		elif not event.pressed and _drawing:
			_end_stroke()
			accept_event()
	elif event is InputEventMouseMotion and _drawing:
		_extend_stroke(event.position)
		accept_event()

func _start_stroke(at: Vector2) -> void:
	_drawing = true
	_stroke_started_ms = Time.get_ticks_msec()
	raw.clear()
	curve.clear()
	moments.clear()
	_refresh_list()
	status = ""
	_extend_stroke(at)

func _extend_stroke(at: Vector2) -> void:
	if not _drawing: return
	var value := _from_xy(at)
	raw.append([value.x, value.y, Time.get_ticks_msec() - _stroke_started_ms])
	queue_redraw()

func _end_stroke() -> void:
	_drawing = false
	if _coverage() >= MIN_COVERAGE:
		curve = _resample()
		status = ""
	else:
		curve.clear()
		status = "Please draw across the whole level, from the start (left) to the end (right)."
	queue_redraw()
	changed.emit()

func _coverage() -> float:
	if raw.is_empty(): return 0.0
	var lo := 1.0
	var hi := 0.0
	for p: Array in raw:
		lo = minf(lo, p[0])
		hi = maxf(hi, p[0])
	return hi - lo

## Mean of the drawn points per progress bin; gaps filled by straight lines
## between their neighbours; the ends keep the nearest drawn value.
func _resample() -> Array:
	var sums: Array = []
	var counts: Array = []
	sums.resize(CURVE_POINTS)
	counts.resize(CURVE_POINTS)
	sums.fill(0.0)
	counts.fill(0)
	for p: Array in raw:
		var bin := roundi(float(p[0]) * (CURVE_POINTS - 1))
		sums[bin] = float(sums[bin]) + float(p[1])
		counts[bin] = int(counts[bin]) + 1
	var known: Array = []
	for i in range(CURVE_POINTS):
		if int(counts[i]) > 0: known.append([i, float(sums[i]) / int(counts[i])])
	if known.size() < 2: return []
	var out: Array = []
	var k := 0
	for i in range(CURVE_POINTS):
		while k < known.size() - 2 and int(known[k + 1][0]) < i: k += 1
		var lo: Array = known[k]
		var hi: Array = known[k + 1]
		var v: float
		if i <= int(lo[0]): v = float(lo[1])
		elif i >= int(hi[0]): v = float(hi[1])
		else: v = lerpf(float(lo[1]), float(hi[1]), float(i - int(lo[0])) / float(int(hi[0]) - int(lo[0])))
		out.append(snappedf(v, 0.001))
	return out

func _place_moment(at: Vector2) -> void:
	var progress := clampf((at.x - PLOT.position.x) / PLOT.size.x, 0.0, 1.0)
	_pending = {"progress": snappedf(progress, 0.001), "workload": _curve_at(progress)}
	var i := roundi(progress * (CURVE_POINTS - 1))
	var before: float = curve[maxi(0, i - 4)]
	_set_direction("up" if float(curve[i]) >= before else "down")
	popup_text.text = ""
	popup_error.text = ""
	popup.visible = true
	popup.reset_size()
	var x := clampf(at.x - popup.size.x / 2.0, 0.0, size.x - popup.size.x)
	var y := clampf(at.y + 24.0, 0.0, size.y - popup.size.y)
	if at.y + 24.0 + popup.size.y > size.y: y = maxf(0.0, at.y - 24.0 - popup.size.y)
	popup.position = Vector2(x, y)
	popup_text.grab_focus()
	queue_redraw()

func _add_pending() -> bool:
	if _pending.is_empty(): return false
	var text := popup_text.text.replace("\n", " ").replace("\t", " ").strip_edges().left(TEXT_MAX)
	if text.is_empty():
		popup_error.text = "Please describe what happened."
		return false
	var moment := _pending.duplicate()
	moment["direction"] = "up" if popup_up.button_pressed else "down"
	moment["text"] = text
	moments.append(moment)
	moments.sort_custom(func(a, b): return float(a.progress) < float(b.progress))
	_close_popup()
	_refresh_list()
	changed.emit()
	return true

func _close_popup() -> void:
	_pending = {}
	if popup != null: popup.visible = false
	queue_redraw()

func _set_direction(direction: String) -> void:
	popup_up.set_pressed_no_signal(direction != "down")
	popup_down.set_pressed_no_signal(direction == "down")

# ------------------------------------------------------------------ controls
func _build_popup() -> void:
	popup = PanelContainer.new()
	popup.add_theme_stylebox_override("panel", _box(INK, TEAL, 14))
	popup.custom_minimum_size = Vector2(380, 0)
	popup.visible = false
	add_child(popup)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	popup.add_child(column)
	column.add_child(_label("What happened here?", 17, CREAM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	row.add_child(_label("My workload", 14, MUTED))
	var group := ButtonGroup.new()
	popup_up = _button("went up")
	popup_up.toggle_mode = true
	popup_up.button_group = group
	row.add_child(popup_up)
	popup_down = _button("went down")
	popup_down.toggle_mode = true
	popup_down.button_group = group
	row.add_child(popup_down)
	column.add_child(_label("In your own words", 14, MUTED))
	popup_text = LineEdit.new()
	popup_text.max_length = TEXT_MAX
	popup_text.custom_minimum_size = Vector2(350, 36)
	popup_text.text_submitted.connect(func(_t: String): _add_pending())
	column.add_child(popup_text)
	popup_error = _label("", 13, CORAL)
	column.add_child(popup_error)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	popup_add = _button("ADD")
	popup_add.pressed.connect(func(): _add_pending())
	actions.add_child(popup_add)
	var cancel := _button("CANCEL")
	cancel.pressed.connect(_close_popup)
	actions.add_child(cancel)

func _build_list() -> void:
	var scroll := ScrollContainer.new()
	scroll.position = MARKED.position + Vector2(0, 28)
	scroll.size = MARKED.size - Vector2(0, 28)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = MARKED.size.x - 12
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

func _refresh_list() -> void:
	if _list == null: return
	for child in _list.get_children(): child.queue_free()
	for i in range(moments.size()):
		var m: Dictionary = moments[i]
		var row := HBoxContainer.new()
		var text := _label("%d. %s: %s" % [i + 1, "up" if m.direction == "up" else "down", m.text], 13, CREAM)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size.x = MARKED.size.x - 56
		row.add_child(text)
		var remove := _button("X")
		remove.tooltip_text = "Remove this moment"
		remove.pressed.connect(_remove_moment.bind(i))
		row.add_child(remove)
		_list.add_child(row)

func _remove_moment(index: int) -> void:
	if index < 0 or index >= moments.size(): return
	moments.remove_at(index)
	_refresh_list()
	queue_redraw()
	changed.emit()

# ------------------------------------------------------------------- helpers
func _to_xy(progress: float, value: float) -> Vector2:
	return Vector2(PLOT.position.x + progress * PLOT.size.x, PLOT.position.y + (MAX_V - value) / (MAX_V - MIN_V) * PLOT.size.y)

func _from_xy(at: Vector2) -> Vector2:
	var progress := clampf((at.x - PLOT.position.x) / PLOT.size.x, 0.0, 1.0)
	var value := clampf(MAX_V - (at.y - PLOT.position.y) / PLOT.size.y * (MAX_V - MIN_V), MIN_V, MAX_V)
	return Vector2(progress, value)

func _curve_at(progress: float) -> float:
	if not has_curve(): return OPT_V
	return float(curve[roundi(clampf(progress, 0.0, 1.0) * (CURVE_POINTS - 1))])

func _example_at(p: float) -> float:
	for i in range(1, EXAMPLE_CURVE.size()):
		var a: Array = EXAMPLE_CURVE[i - 1]
		var b: Array = EXAMPLE_CURVE[i]
		if p <= float(b[0]): return lerpf(float(a[1]), float(b[1]), (p - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(EXAMPLE_CURVE[-1][1])

func _dashed(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var length := from.distance_to(to)
	var step := 10.0
	var d := 0.0
	while d < length:
		draw_line(from.lerp(to, d / length), from.lerp(to, minf(d + 6.0, length) / length), color, width)
		d += step

func _right_text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(width, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _center_text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _wrap_text(text: String, at: Vector2, width: float, font_size: int, color: Color, line_height: float) -> void:
	var line := ""
	var y := at.y
	for word in text.split(" "):
		if font.get_string_size(line + word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and line != "":
			draw_string(font, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
			line = ""
			y += line_height
		line += word + " "
	draw_string(font, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _box(color: Color, border: Color = Color.TRANSPARENT, margin: float = 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	if margin > 0.0: box.set_content_margin_all(margin)
	return box

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## Buttons in the game's colours; a pressed toggle ("went up") is filled teal.
func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 14)
	var normal := _box(PANEL_LIGHT, Color.TRANSPARENT, 8.0)
	var hover := _box(PANEL_LIGHT.lightened(0.12), Color(CREAM, 0.35), 8.0)
	var pressed := _box(TEAL, Color.TRANSPARENT, 8.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color(CREAM, 0.5), 8.0))
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_hover_pressed_color", INK)
	return button
