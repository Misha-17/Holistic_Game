extends Control

# DLR-WAT (Workload Assessment Technique), asked in the game after every level.
#   English: Brandenburger, Dressler & Grippenkoven (2023), DLR-WAT - Official English Version.
#   German:  Grippenkoven, Rodd & Brandenburger (2018), AAET, Anhang 1.
# Eight scales. The first six run from underload over the personal optimum (the
# middle, 100) to overload (0-200). Frustration only goes up from the optimum
# (100-200, drawn on the right half), performance only down from it (0-100,
# drawn on the left half), as on the paper form.
#
# Anja Gampe (19.11): tick marks are fine, but the mark must not start at a
# set position. So no scale shows a mark until the player clicks on it, and no
# numbers are shown. Temporal demand in English uses underload / optimal /
# overload like the items before it (09.11), so left is always underload.
# main.gd draws the page title and the buttons (screen "level_survey", steps
# "wat1" and "wat2"); this control holds the scales of one page.

signal changed

const SIZE := Vector2(1280, 560)
const COLUMN_WIDTH := 620.0
const COLUMN_GAP := 40.0
const ROW_HEIGHT := 162.0
const TOP := 78.0
const LINE_Y := 118.0 # line position inside an item block
const CREAM := Color("f4e9d2")
const MUTED := Color("90afb2")
const TEAL := Color("70d2ba")
const GOLD := Color("efc66e")
const PANEL := Color("193944")
const KIND := {"full": {"min": 0, "max": 200, "from": 0.0, "to": 1.0, "optimum": 100},
	"upper": {"min": 100, "max": 200, "from": 0.5, "to": 1.0, "optimum": 100},
	"lower": {"min": 0, "max": 100, "from": 0.0, "to": 0.5, "optimum": 100}}
const PAGES := [["information_acquisition", "knowledge_retrieval", "decision_making", "motor_physical", "temporal_demand", "effort"], ["frustration", "performance"]]
const TEXT := {
	"en": {"instrument": "DLR-WAT, official English version (Brandenburger, Dressler & Grippenkoven, 2023)",
		"instruction": "Please assess your workload due to the current task regarding the following criteria. The center of each scale represents your personal workload optimum. You can place your mark anywhere on the horizontal line of the scale.",
		"one_direction": "Next, please rate your frustration and performance during the task. Please note: A deviation of your personal optimum is only possible in one direction for the following scales."},
	"de": {"instrument": "DLR-WAT, deutsche Originalversion (Grippenkoven, Rodd & Brandenburger, 2018)",
		"instruction": "Bitte beurteilen Sie Ihre Beanspruchung infolge der aktuellen Aufgabe anhand der folgenden Kriterien. Die jeweilige Mitte der Dimensionen stellt eine für Sie persönlich optimale Beanspruchung dar. Sie können Ihre Markierung überall auf dem horizontalen Strich der Skala vornehmen.",
		"one_direction": "Bitte beurteilen Sie im Folgenden sowohl Ihre Frustration als auch Ihre Aufgabenbewältigung während der aktuellen Aufgabe. Abweichungen von Ihrem Optimum sind bei den folgenden Skalen nur in eine Richtung möglich."}}
# q = [text, underlined key phrase, text], as on the official form.
const ITEMS := {
	"information_acquisition": {"kind": "full",
		"en": {"name": "Information acquisition", "q": ["How much workload did you experience due to the ", "search for and perception of external information", " during the task?"],
			"hint": "(Was your workload regarding information sampling in the range of underload, in an optimal range or in the range of overload?)",
			"anchors": ["Extreme underload", "Optimal workload", "Extreme overload"]},
		"de": {"name": "Informationsaufnahme", "q": ["Wie sehr waren Sie während der Gesamtaufgabe durch Informationssuche- und Aufnahme beansprucht?"],
			"hint": "(Lag die Beanspruchung in Bezug auf die Informationsaufnahme für Sie im Bereich der Unterbeanspruchung, in einem optimalen Bereich oder im Bereich der Überbeanspruchung?)",
			"anchors": ["Sehr stark unterbeansprucht", "Optimal", "Sehr stark überbeansprucht"]}},
	"knowledge_retrieval": {"kind": "full",
		"en": {"name": "Knowledge retrieval", "q": ["How much workload did you experience due to the ", "retrieval of relevant knowledge", " from memory during the task?"],
			"hint": "(Was your workload regarding knowledge retrieval in the range of underload, in an optimal range or in the range of overload?)",
			"anchors": ["Extreme underload", "Optimal workload", "Extreme overload"]},
		"de": {"name": "Wissensabruf", "q": ["Wie sehr waren Sie durch den Abruf von relevantem Wissen während der Bearbeitung der Gesamtaufgabe beansprucht?"],
			"hint": "(Lag die Beanspruchung in Bezug auf den Wissensabruf für Sie im Bereich der Unterbeanspruchung, in einem optimalen Bereich oder im Bereich der Überbeanspruchung?)",
			"anchors": ["Sehr stark unterbeansprucht", "Optimal", "Sehr stark überbeansprucht"]}},
	"decision_making": {"kind": "full",
		"en": {"name": "Decision making", "q": ["How much workload did you experience due to ", "decision making and response selection", " during the task?"],
			"hint": "(Was your workload regarding decision making in the range of underload, in an optimal range or in the range of overload?)",
			"anchors": ["Extreme underload", "Optimal workload", "Extreme overload"]},
		"de": {"name": "Entscheidungsfindung", "q": ["Wie sehr wurden Sie durch Entscheidungsfindung und Handlungsauswahl während der Gesamtaufgabe beansprucht?"],
			"hint": "(Lag die Beanspruchung durch Entscheidungsfindung und Handlungsauswahl für Sie im Bereich der Unterbeanspruchung, in einem optimalen Bereich oder im Bereich der Überbeanspruchung?)",
			"anchors": ["Sehr stark unterbeansprucht", "Optimal", "Sehr stark überbeansprucht"]}},
	"motor_physical": {"kind": "full",
		"en": {"name": "Motor and physical demand", "q": ["How much workload did you experience due to necessary ", "motor skills and physical strain", " during the task?"],
			"hint": "(Was your motor and physical workload in the range of underload, in an optimal range or in the range of overload?)",
			"anchors": ["Extreme underload", "Optimal workload", "Extreme overload"]},
		"de": {"name": "Motorische und körperliche Beanspruchung", "q": ["Wie sehr waren Sie durch die Gesamtaufgabe motorisch und körperlich beansprucht?"],
			"hint": "(Lag die motorische und körperliche Beanspruchung für Sie im Bereich der Unterbeanspruchung, in einem optimalen Bereich oder im Bereich der Überbeanspruchung?)",
			"anchors": ["Sehr stark unterbeansprucht", "Optimal", "Sehr stark überbeansprucht"]}},
	"temporal_demand": {"kind": "full",
		"en": {"name": "Temporal demand", "q": ["How much workload did you experience due to the ", "temporal demand", " during the task?"],
			"hint": "(Was your temporal workload in the range of underload, in an optimal range or in the range of overload?)",
			"anchors": ["Extreme underload", "Optimal workload", "Extreme overload"]},
		"de": {"name": "Zeitliche Beanspruchung", "q": ["Wie sehr haben Sie sich durch die Gesamtaufgabe unter Zeitdruck gefühlt?"],
			"hint": "(Lag die zeitliche Beanspruchung für Sie im Bereich der Unterbeanspruchung, in einem optimalen Bereich oder im Bereich der Überbeanspruchung?)",
			"anchors": ["Sehr stark unterbeansprucht", "Optimal", "Sehr stark überbeansprucht"]}},
	"effort": {"kind": "full",
		"en": {"name": "Effort", "q": ["How much ", "effort", " did you have to invest (mentally and physically) to perform in the overall task?"],
			"hint": "(Did you feel the effort you had to put in was too little, optimal, or too much?)",
			"anchors": ["Too little effort", "Optimal", "Too much effort"]},
		"de": {"name": "Anstrengung", "q": ["Wie sehr mussten Sie sich anstrengen (geistig und körperlich) um Ihre Leistung in der Gesamtaufgabe zu erbringen?"],
			"hint": "(Haben Sie die Anstrengung, die Sie erbringen mussten, als zu wenig, optimal oder zu viel empfunden?)",
			"anchors": ["Zu wenig", "Optimal", "Zu viel"]}},
	"frustration": {"kind": "upper",
		"en": {"name": "Frustration", "q": ["How ", "frustrated", " did you feel while working on the task?"],
			"hint": "(Please indicate the level of your frustration on the scale from “not frustrated (optimal)” to “extremely frustrated”.)",
			"anchors": ["Not frustrated (optimal)", "Extremely frustrated"]},
		"de": {"name": "Frustration", "q": ["Wie frustriert fühlten Sie sich während der Bearbeitung der Gesamtaufgabe?"],
			"hint": "(Geben Sie das Ausmaß Ihrer Frustration auf der Skala von „nicht frustriert“ bis „sehr stark frustriert“ an.)",
			"anchors": ["Nicht frustriert (Optimal)", "Sehr stark frustriert"]}},
	"performance": {"kind": "lower",
		"en": {"name": "Performance", "q": ["How would you rate your ", "performance", " in the overall task?"],
			"hint": "(Please indicate your performance on the scale from “very poor” to “very good (optimal)”.)",
			"anchors": ["Very poor", "Very good (optimal)"]},
		"de": {"name": "Aufgabenbewältigung", "q": ["Wie beurteilen Sie Ihre Leistung in der Bewältigung der Gesamtaufgabe?"],
			"hint": "(Geben Sie Ihre Leistung auf der Skala von „sehr schlecht“ bis „sehr gut“ an.)",
			"anchors": ["Sehr schlecht", "Sehr gut (optimal)"]}}}

var page := 0
var language := "en"
var font: Font
var _values: Dictionary = {} # id -> value; only scales the player clicked
var _dragging := ""
var _intro: Label
var _questions: Array[RichTextLabel] = []
var _hints: Array[Label] = []
var _anchors: Array = [] # per slot: Array[Label]

func build() -> void:
	font = ThemeDB.fallback_font
	position = Vector2(80, 216)
	size = SIZE
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	_intro = Label.new()
	_intro.position = Vector2(16, 10)
	_intro.size = Vector2(SIZE.x - 32, 56)
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro.add_theme_font_size_override("font_size", 15)
	_intro.add_theme_color_override("font_color", CREAM)
	add_child(_intro)
	for slot in range(6):
		var origin := _origin(slot)
		var question := RichTextLabel.new()
		question.bbcode_enabled = true
		question.scroll_active = false
		question.fit_content = true
		question.mouse_filter = Control.MOUSE_FILTER_IGNORE
		question.position = origin
		question.size = Vector2(COLUMN_WIDTH, 60)
		question.add_theme_font_size_override("normal_font_size", 15)
		question.add_theme_font_size_override("bold_font_size", 15)
		question.add_theme_color_override("default_color", CREAM)
		add_child(question)
		_questions.append(question)
		var hint := Label.new()
		hint.position = origin + Vector2(0, 58)
		hint.size = Vector2(COLUMN_WIDTH, 46)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 12)
		hint.add_theme_color_override("font_color", MUTED)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hint)
		_hints.append(hint)
		var row: Array[Label] = []
		for i in range(3):
			var anchor := Label.new()
			anchor.size = Vector2(190, 34)
			anchor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			anchor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			anchor.add_theme_font_size_override("font_size", 12)
			anchor.add_theme_color_override("font_color", MUTED)
			anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(anchor)
			row.append(anchor)
		_anchors.append(row)
	reset()

func reset() -> void:
	_values.clear()
	_dragging = ""
	set_page(0)

func set_page(index: int) -> void:
	page = clampi(index, 0, PAGES.size() - 1)
	_refresh_text()

func set_language(code: String) -> void:
	language = code if TEXT.has(code) else "en"
	_refresh_text()

## Scales of this page in order.
func page_items(index: int = -1) -> Array:
	return PAGES[page if index < 0 else index]

func page_complete(index: int = -1) -> bool:
	for id in page_items(index):
		if not _values.has(id): return false
	return true

func answered_count(index: int = -1) -> int:
	var count := 0
	for id in page_items(index):
		if _values.has(id): count += 1
	return count

func all_answered() -> bool:
	return page_complete(0) and page_complete(1)

func answered_any() -> bool:
	return not _values.is_empty()

## Used by tests and keyboard-free checks; same path as clicking the scale.
func set_answer(id: String, value: int) -> void:
	if not ITEMS.has(id): return
	var kind: Dictionary = KIND[ITEMS[id].kind]
	_values[id] = clampi(value, int(kind.min), int(kind.max))
	queue_redraw()
	changed.emit()

## The answer as saved in the level survey file.
func result() -> Dictionary:
	var scales := {}
	for id in PAGES[0] + PAGES[1]:
		var kind: Dictionary = KIND[ITEMS[id].kind]
		var value = _values.get(id, null)
		var deviation = null
		if value != null:
			match str(ITEMS[id].kind):
				"full": deviation = int(value) - 100 # below 0: underload, above 0: overload
				"upper": deviation = int(value) - 100 # 0 = not frustrated (optimal)
				"lower": deviation = 100 - int(value) # 0 = very good (optimal)
		scales[id] = {"value": value, "min": kind.min, "max": kind.max, "optimum": kind.optimum, "deviation_from_optimum": deviation}
	return {"instrument": TEXT[language].instrument, "language": language, "scales": scales,
		"display": "no numbers; tick marks every 10 units; no mark until the player clicks",
		"complete": all_answered()}

# ------------------------------------------------------------------- layout
## Page 1: six scales in two columns. Page 2: the two one-direction scales,
## one per row over the full width, so each half line stays long enough.
func _origin(slot: int) -> Vector2:
	if page == 1: return Vector2(0, TOP + slot * ROW_HEIGHT)
	return Vector2((slot / 3) * (COLUMN_WIDTH + COLUMN_GAP), TOP + (slot % 3) * ROW_HEIGHT)

func _width() -> float:
	return SIZE.x if page == 1 else COLUMN_WIDTH

func _line(slot: int, id: String) -> Array:
	var origin := _origin(slot)
	var x0 := origin.x + 24.0
	var x1 := origin.x + _width() - 24.0
	var kind: Dictionary = KIND[ITEMS[id].kind]
	return [lerpf(x0, x1, kind.from), lerpf(x0, x1, kind.to), origin.y + LINE_Y]

func _refresh_text() -> void:
	if _intro == null: return
	var words: Dictionary = TEXT[language]
	_intro.text = words.instruction if page == 0 else words.one_direction
	var ids: Array = page_items()
	for slot in range(6):
		var shown := slot < ids.size()
		_questions[slot].visible = shown
		_hints[slot].visible = shown
		for anchor: Label in _anchors[slot]: anchor.visible = false
		if not shown: continue
		var id: String = ids[slot]
		var t: Dictionary = ITEMS[id][language]
		var q := ""
		for i in range(t.q.size()):
			var part := str(t.q[i]).replace("[", "(").replace("]", ")")
			q += ("[u]%s[/u]" % part) if i % 2 == 1 else part
		# The form underlines the scale name; the fallback font has no real bold.
		_questions[slot].text = "[color=#70d2ba][u]%s:[/u][/color] %s" % [t.name, q]
		_questions[slot].position = _origin(slot)
		_questions[slot].size = Vector2(_width(), 60)
		_hints[slot].text = t.hint
		_hints[slot].position = _origin(slot) + Vector2(0, 58)
		_hints[slot].size = Vector2(_width(), 46)
		var line := _line(slot, id)
		var spots: Array = [0.0, 0.5, 1.0] if t.anchors.size() == 3 else [0.0, 1.0]
		for i in range(t.anchors.size()):
			var anchor: Label = _anchors[slot][i]
			var x := lerpf(line[0], line[1], spots[i])
			anchor.text = t.anchors[i]
			anchor.position = Vector2(clampf(x - anchor.size.x / 2.0, _origin(slot).x - 8.0, _origin(slot).x + _width() - anchor.size.x + 8.0), line[2] + 12.0)
			anchor.visible = true
	queue_redraw()

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL
	box.set_corner_radius_all(8)
	draw_style_box(box, Rect2(Vector2.ZERO, Vector2(SIZE.x, 64)))
	var ids: Array = page_items()
	for slot in range(ids.size()):
		var id: String = ids[slot]
		var line := _line(slot, id)
		var kind: Dictionary = KIND[ITEMS[id].kind]
		draw_line(Vector2(line[0], line[2]), Vector2(line[1], line[2]), CREAM, 2.0)
		var ticks := int((int(kind.max) - int(kind.min)) / 10)
		for i in range(ticks + 1):
			var x := lerpf(line[0], line[1], float(i) / ticks)
			draw_line(Vector2(x, line[2] - 6), Vector2(x, line[2] + 6), Color(CREAM, 0.55), 1.0)
		if _values.has(id):
			var f := float(int(_values[id]) - int(kind.min)) / float(int(kind.max) - int(kind.min))
			var x := lerpf(line[0], line[1], f)
			draw_line(Vector2(x - 9, line[2] - 9), Vector2(x + 9, line[2] + 9), GOLD, 3.0)
			draw_line(Vector2(x - 9, line[2] + 9), Vector2(x + 9, line[2] - 9), GOLD, 3.0)

# -------------------------------------------------------------------- input
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var id := _scale_at(event.position)
			if id != "":
				_dragging = id
				_set_from_pointer(id, event.position.x)
				accept_event()
		else:
			_dragging = ""
	elif event is InputEventMouseMotion and _dragging != "":
		_set_from_pointer(_dragging, event.position.x)
		accept_event()

## The scale under the pointer: its whole column width, 26 px above and below
## the line. A click beside a half scale goes to its nearest end.
func _scale_at(at: Vector2) -> String:
	var ids: Array = page_items()
	for slot in range(ids.size()):
		var origin := _origin(slot)
		var line := _line(slot, ids[slot])
		if Rect2(origin.x, line[2] - 26.0, _width(), 52.0).has_point(at): return ids[slot]
	return ""

func _set_from_pointer(id: String, x: float) -> void:
	var slot := page_items().find(id)
	if slot < 0: return
	var line := _line(slot, id)
	var kind: Dictionary = KIND[ITEMS[id].kind]
	var f := clampf((x - line[0]) / (line[1] - line[0]), 0.0, 1.0)
	set_answer(id, roundi(lerpf(int(kind.min), int(kind.max), f)))
