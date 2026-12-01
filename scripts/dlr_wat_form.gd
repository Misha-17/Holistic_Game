extends Control

# DLR-WAT (Grippenkoven & Brandenburger, 2018): 8 workload scales with tick marks
# and NO preset slider circle until the participant clicks/drags on the scale.
signal changed

const ITEMS := [
	{"id": "information_intake", "min": 0, "max": 200, "mental": true,
		"en": {"q": "Information intake", "hint": "Watching the map, calls, crews and listening to your team.", "left": "Underload", "mid": "Optimal", "right": "Overload"},
		"de": {"q": "Informationsaufnahme", "hint": "Karte, Einsätze und Teams im Blick behalten und zuhören.", "left": "Unterbeansprucht", "mid": "Optimal", "right": "Überbeansprucht"}},
	{"id": "knowledge_retrieval", "min": 0, "max": 200, "mental": true,
		"en": {"q": "Knowledge retrieval", "hint": "Remembering rules, matching crews to calls, routes and team updates.", "left": "Underload", "mid": "Optimal", "right": "Overload"},
		"de": {"q": "Wissensabruf", "hint": "Regeln, passende Einheiten, Routen und Absprachen erinnern.", "left": "Unterbeansprucht", "mid": "Optimal", "right": "Überbeansprucht"}},
	{"id": "decision_making", "min": 0, "max": 200, "mental": true,
		"en": {"q": "Decision making", "hint": "Choosing which call to handle and which crew to send.", "left": "Underload", "mid": "Optimal", "right": "Overload"},
		"de": {"q": "Entscheidungsfindung", "hint": "Entscheiden, welcher Einsatz Vorrang hat und welche Einheit fährt.", "left": "Unterbeansprucht", "mid": "Optimal", "right": "Überbeansprucht"}},
	{"id": "motor_physical", "min": 0, "max": 200, "mental": false,
		"en": {"q": "Motor and physical demand", "hint": "Moving the mouse, clicking and using keys.", "left": "Underload", "mid": "Optimal", "right": "Overload"},
		"de": {"q": "Motorische Beanspruchung", "hint": "Mausbewegungen, Klicks und Tastatureingaben.", "left": "Unterbeansprucht", "mid": "Optimal", "right": "Überbeansprucht"}},
	{"id": "temporal", "min": 0, "max": 200, "mental": false,
		"en": {"q": "Temporal demand", "hint": "How much time pressure you experienced for your tasks.", "left": "Underload", "mid": "Optimal", "right": "Overload"},
		"de": {"q": "Zeitliche Beanspruchung", "hint": "Wie viel Zeitdruck Sie bei Ihren Aufgaben erlebt haben.", "left": "unterbeansprucht", "mid": "optimal", "right": "überbeansprucht"}},
	{"id": "effort", "min": 0, "max": 200, "mental": false,
		"en": {"q": "Effort", "hint": "How hard you had to work to accomplish the task.", "left": "Too little", "mid": "Optimal", "right": "Too much"},
		"de": {"q": "Anstrengung", "hint": "Wie sehr Sie sich anstrengen mussten, um die Aufgabe zu bewältigen.", "left": "Zu wenig", "mid": "Optimal", "right": "Zu viel"}},
	{"id": "frustration", "min": 100, "max": 200, "mental": false,
		"en": {"q": "Frustration", "hint": "How irritated, stressed or annoyed you felt.", "left": "No frustration", "mid": "", "right": "Maximal frustration"},
		"de": {"q": "Frustration", "hint": "Wie gereizt, gestresst oder verärgert Sie waren.", "left": "Keine Frustration", "mid": "", "right": "Maximale Frustration"}},
	{"id": "task_accomplishment", "min": 0, "max": 100, "mental": false,
		"en": {"q": "Task accomplishment", "hint": "How well you accomplished your tasks in this level.", "left": "Not at all", "mid": "", "right": "Completely"},
		"de": {"q": "Aufgabenerfüllung", "hint": "Wie gut Sie Ihre Aufgaben in diesem Level erfüllt haben.", "left": "Gar nicht", "mid": "", "right": "Vollständig"}}
]

const COL_W := 600.0
const COL_GAP := 80.0
const ROW_H := 130.0
const TRACK_Y := 64.0
const TICK_DIVISIONS := 20

var lang := "en"
var _values: Dictionary = {}
var _dragging_id := ""

func build() -> void:
	position = Vector2(80, 226)
	size = Vector2(2.0 * COL_W + COL_GAP, 4.0 * ROW_H)
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_language(code: String) -> void:
	lang = "de" if code == "de" else "en"
	queue_redraw()

func reset() -> void:
	_values.clear()
	_dragging_id = ""
	queue_redraw()
	changed.emit()

func answered_count() -> int:
	return _values.size()

func all_answered() -> bool:
	return _values.size() == ITEMS.size()

func set_answer(id: String, value: int) -> void:
	for it: Dictionary in ITEMS:
		if str(it.id) == id:
			_values[id] = clampi(value, int(it.min), int(it.max))
			queue_redraw()
			changed.emit()
			return

func answers() -> Dictionary:
	var items_out: Dictionary = {}
	var dev_out: Dictionary = {}
	var mental_sum := 0.0
	var mental_n := 0
	var all_sum := 0.0
	for it: Dictionary in ITEMS:
		var id := str(it.id)
		if not _values.has(id):
			items_out[id] = null
			continue
		var v := int(_values[id])
		items_out[id] = v
		all_sum += v
		if bool(it.mental):
			mental_sum += v
			mental_n += 1
		if int(it.min) == 0 and int(it.max) == 200:
			dev_out[id] = v - 100
	return {
		"instrument": "DLR-WAT",
		"language": lang,
		"scale": "0-200, 100 = personal optimum; frustration 100-200; task accomplishment 0-100",
		"tick_divisions": TICK_DIVISIONS,
		"items": items_out,
		"deviation_from_optimum": dev_out,
		"mental_workload_mean": snappedf(mental_sum / max(1, mental_n), 0.001) if all_answered() else null,
		"overall_mean": snappedf(all_sum / ITEMS.size(), 0.001) if all_answered() else null,
		"completed_unix_ms": int(Time.get_unix_time_from_system() * 1000.0)
	}

func _track_rect(index: int) -> Rect2:
	var col := index / 4
	var row := index % 4
	var origin := Vector2(col * (COL_W + COL_GAP), row * ROW_H)
	return Rect2(origin + Vector2(0, TRACK_Y - 14), Vector2(COL_W, 28))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i in range(ITEMS.size()):
				if _track_rect(i).has_point(event.position):
					_dragging_id = str(ITEMS[i].id)
					_update_from_x(i, event.position.x)
					accept_event()
					return
		else:
			_dragging_id = ""
	elif event is InputEventMouseMotion and not _dragging_id.is_empty():
		for i in range(ITEMS.size()):
			if str(ITEMS[i].id) == _dragging_id:
				_update_from_x(i, event.position.x)
				accept_event()
				return

func _update_from_x(index: int, x: float) -> void:
	var it: Dictionary = ITEMS[index]
	var r := _track_rect(index)
	var ratio := clampf((x - r.position.x) / r.size.x, 0.0, 1.0)
	_values[str(it.id)] = roundi(int(it.min) + ratio * (int(it.max) - int(it.min)))
	queue_redraw()
	changed.emit()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in range(ITEMS.size()):
		var it: Dictionary = ITEMS[i]
		var copy: Dictionary = it[lang]
		var col := i / 4
		var row := i % 4
		var o := Vector2(col * (COL_W + COL_GAP), row * ROW_H)
		draw_string(font, o + Vector2(0, 18), str(copy.q), HORIZONTAL_ALIGNMENT_LEFT, COL_W, 18, Color("f4e9d2"))
		draw_string(font, o + Vector2(0, 38), str(copy.hint), HORIZONTAL_ALIGNMENT_LEFT, COL_W, 13, Color("90afb2"))
		var y := o.y + TRACK_Y
		draw_line(Vector2(o.x, y), Vector2(o.x + COL_W, y), Color("5d7d82"), 3.0)
		var divs := TICK_DIVISIONS if (int(it.max) - int(it.min)) == 200 else 10
		for t in range(divs + 1):
			var tx := o.x + (float(t) / divs) * COL_W
			var is_opt := int(it.min) == 0 and int(it.max) == 200 and t == divs / 2
			var is_major := t == 0 or t == divs or is_opt
			var half_h := 9.0 if is_major else 5.0
			draw_line(Vector2(tx, y - half_h), Vector2(tx, y + half_h), Color("70d2ba") if is_opt else Color("7c9a9e"), 2.0 if is_major else 1.0)
		draw_string(font, o + Vector2(0, TRACK_Y + 28), str(copy.left), HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color("90afb2"))
		if str(copy.mid) != "":
			var mw := font.get_string_size(str(copy.mid), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, o + Vector2(COL_W * 0.5 - mw * 0.5, TRACK_Y + 28), str(copy.mid), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("70d2ba"))
		var rw := font.get_string_size(str(copy.right), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, o + Vector2(COL_W - rw, TRACK_Y + 28), str(copy.right), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("90afb2"))
		var id := str(it.id)
		if _values.has(id):
			var ratio := float(int(_values[id]) - int(it.min)) / float(int(it.max) - int(it.min))
			var mx := o.x + ratio * COL_W
			draw_circle(Vector2(mx, y), 9.0, Color("70d2ba"))
			draw_arc(Vector2(mx, y), 9.0, 0.0, TAU, 24, Color("0d1c21"), 2.5)
