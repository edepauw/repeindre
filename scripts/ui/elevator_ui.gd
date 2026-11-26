class_name ElevatorUi
extends Control

signal chosen(f: int)
signal closed

var grid: GridContainer
var info: Label
var b101: Button
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.2, 0.15, 0.09, 0.98), 24, Color(0.85, 0.68, 0.36), 3, 26))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(760, 820)
	panel.position = Vector2(-380, -410)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := UiTheme.label("ASCENSEUR", 34, Color(0.95, 0.82, 0.5), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	b101 = Button.new()
	b101.text = "101"
	b101.custom_minimum_size = Vector2(0, 52)
	b101.pressed.connect(_pick.bind(101))
	v.add_child(b101)
	grid = GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for row in 10:
		for col in 10:
			var f := (9 - row) * 10 + col + 1
			var b := Button.new()
			b.custom_minimum_size = Vector2(64, 46)
			b.add_theme_font_size_override("font_size", 17)
			b.pressed.connect(_pick.bind(f))
			b.set_meta("floor", f)
			grid.add_child(b)
	var rdc := Button.new()
	rdc.text = "RDC  ·  hall et concierge"
	rdc.custom_minimum_size = Vector2(0, 50)
	rdc.pressed.connect(_pick.bind(0))
	v.add_child(rdc)
	info = UiTheme.label("", 17, UiTheme.MUTED)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var close := Button.new()
	close.text = "Rester ici  [Échap]"
	close.pressed.connect(close_ui)
	v.add_child(close)


func open() -> void:
	visible = true
	Game.ui_blocking = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	Sfx.play("click")


func close_ui() -> void:
	if not visible:
		return
	visible = false
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _pick(f: int) -> void:
	if f == Game.player_floor:
		close_ui()
		return
	visible = false
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	chosen.emit(f)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_ui()


func _refresh() -> void:
	for b: Button in grid.get_children():
		var f: int = b.get_meta("floor")
		var done := Game.floor_done_count(f)
		var unlocked := f <= Game.floors_unlocked
		b.disabled = not unlocked
		b.text = str(f)
		var col := Color(0.24, 0.2, 0.16)
		var border := Color(0.5, 0.4, 0.25)
		if done == 4:
			col = Color(0.75, 0.55, 0.15)
			border = Color(1.0, 0.85, 0.4)
		elif done > 0 or _floor_open_rooms(f) > 0:
			col = Color(0.35, 0.28, 0.15)
			border = Color(0.9, 0.7, 0.35)
		elif not unlocked:
			col = Color(0.12, 0.1, 0.09)
			border = Color(0.2, 0.17, 0.13)
		if f == Game.player_floor:
			border = Color(1, 1, 1)
		var sb := UiTheme.box(col, 8, border, 2, 4)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("disabled", sb)
		b.add_theme_stylebox_override("hover", UiTheme.box(col.lightened(0.25), 8, UiTheme.GOLD, 2, 4))
		b.tooltip_text = "Étage %d · %d/4 pièces terminées" % [f, done] if unlocked else "Étage %d · fermé (concierge)" % f
	var nf := Game.floors_unlocked + 1
	var txt := "Trajet : environ %d s par 10 étages." % int(Game.elevator_time(0, 10))
	if nf <= Balance.FLOORS:
		txt += "  L'étage %d s'ouvre chez le concierge (%s)." % [nf, Game.fmt_money(Balance.floor_price(nf))]
	info.text = txt
	b101.disabled = Game.floors_done < Balance.FLOORS


func _floor_open_rooms(f: int) -> int:
	var n := 0
	for i in Balance.ROOMS_PER_FLOOR:
		if Game.room_state(BuildingLayout.room_id(f, i)) == 1:
			n += 1
	return n


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var g := clampf(float(Game.floors_done) / 100.0, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	var base := Color(0.08, 0.14, 0.3).lerp(Color(0.25, 0.45, 0.95), g * (0.7 + 0.3 * pulse))
	var sb := UiTheme.box(base, 10, Color(0.4, 0.6, 1.0, 0.3 + 0.7 * g), 2, 8)
	b101.add_theme_stylebox_override("normal", sb)
	b101.add_theme_stylebox_override("disabled", sb)
	b101.add_theme_color_override("font_disabled_color", Color(0.6, 0.75, 1.0, 0.25 + 0.75 * g))
	b101.text = "101" if g < 1.0 else "101  ·  quelqu'un t'attend"
