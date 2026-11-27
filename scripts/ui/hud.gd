class_name Hud
extends Control

var player: Player
var world: Node

var surface_lbl: Label
var surface_bar: ProgressBar
var walls_lbl: Label
var rooms_lbl: Label
var floors_lbl: Label
var money_lbl: Label
var keys_lbl: Label
var extra_lbl: Label
var tool_lbl: Label
var color_swatch: ColorRect
var color_lbl: Label
var paint_bar: ProgressBar
var paint_lbl: Label
var prompt_lbl: Label
var hint_lbl: Label
var room_lbl: Label
var objective_lbl: Label
var objective_box: PanelContainer
var toasts: VBoxContainer
var sub_box: PanelContainer
var sub_speaker: Label
var sub_text: Label
var travel_lbl: Label
var fade: ColorRect
var crosshair: Control
var top_left: PanelContainer
var top_right: PanelContainer
var bottom: PanelContainer

var shown_px := 0.0
var shown_money := 0.0
var _sub_queue: Array = []
var _sub_full := ""
var _sub_chars := 0.0
var _sub_hold := 0.0
var _sub_speaker := ""
var _blip_acc := 0.0
var _hint_time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.get_theme()
	_build()
	Game.toast.connect(add_toast)
	Game.say.connect(say)
	Game.wall_paid.connect(_on_wall_paid)
	shown_money = Game.money
	shown_px = Game.painted_px


func _panel(pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(0.08, 0.09, 0.11, 0.78), 16, Color(1, 1, 1, 0.06), 1, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build() -> void:
	top_left = _panel()
	top_left.position = Vector2(24, 20)
	top_left.custom_minimum_size = Vector2(470, 0)
	add_child(top_left)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	top_left.add_child(v)
	v.add_child(UiTheme.label("SURFACE REPEINTE", 14, UiTheme.MUTED))
	surface_lbl = UiTheme.label("0 cm²", 30, UiTheme.CREAM, true)
	v.add_child(surface_lbl)
	surface_bar = ProgressBar.new()
	surface_bar.custom_minimum_size = Vector2(0, 10)
	surface_bar.show_percentage = false
	surface_bar.max_value = 1.0
	surface_bar.step = 0.0
	v.add_child(surface_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	v.add_child(row)
	walls_lbl = UiTheme.label("", 17)
	rooms_lbl = UiTheme.label("", 17)
	floors_lbl = UiTheme.label("", 17)
	row.add_child(walls_lbl)
	row.add_child(rooms_lbl)
	row.add_child(floors_lbl)

	top_right = _panel()
	top_right.position = Vector2(-24, 20)
	add_child(top_right)
	var vr := VBoxContainer.new()
	vr.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_child(vr)
	money_lbl = UiTheme.label("0 €", 38, UiTheme.GOLD, true)
	money_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vr.add_child(money_lbl)
	keys_lbl = UiTheme.label("", 19)
	keys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vr.add_child(keys_lbl)
	extra_lbl = UiTheme.label("", 16, UiTheme.MUTED)
	extra_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vr.add_child(extra_lbl)

	bottom = _panel(16)
	bottom.position = Vector2(0, -22)
	bottom.custom_minimum_size = Vector2(560, 0)
	add_child(bottom)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	bottom.add_child(hb)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(tv)
	tool_lbl = UiTheme.label("", 22, UiTheme.CREAM, true)
	tv.add_child(tool_lbl)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	tv.add_child(crow)
	color_swatch = ColorRect.new()
	color_swatch.custom_minimum_size = Vector2(22, 22)
	crow.add_child(color_swatch)
	color_lbl = UiTheme.label("", 17, UiTheme.MUTED)
	crow.add_child(color_lbl)
	var pv := VBoxContainer.new()
	pv.custom_minimum_size = Vector2(220, 0)
	hb.add_child(pv)
	paint_lbl = UiTheme.label("", 17)
	paint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pv.add_child(paint_lbl)
	paint_bar = ProgressBar.new()
	paint_bar.custom_minimum_size = Vector2(220, 16)
	paint_bar.show_percentage = false
	paint_bar.max_value = 1.0
	paint_bar.step = 0.0
	pv.add_child(paint_bar)

	crosshair = Control.new()
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(_draw_crosshair)
	add_child(crosshair)

	prompt_lbl = UiTheme.shadowed(UiTheme.label("", 24))
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.position = Vector2(-400, 46)
	prompt_lbl.size = Vector2(800, 40)
	add_child(prompt_lbl)

	hint_lbl = UiTheme.shadowed(UiTheme.label("", 26, UiTheme.ACCENT, true))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.position = Vector2(-500, -130)
	hint_lbl.size = Vector2(1000, 40)
	add_child(hint_lbl)

	room_lbl = UiTheme.shadowed(UiTheme.label("", 22, UiTheme.CREAM, true))
	room_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_lbl.position = Vector2(-300, 26)
	room_lbl.size = Vector2(600, 40)
	add_child(room_lbl)

	objective_box = _panel(12)
	objective_box.position = Vector2(24, 190)
	objective_box.custom_minimum_size = Vector2(330, 0)
	add_child(objective_box)
	var ov := VBoxContainer.new()
	objective_box.add_child(ov)
	ov.add_child(UiTheme.label("OBJECTIF", 13, UiTheme.ACCENT))
	objective_lbl = UiTheme.label("", 18)
	objective_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_lbl.custom_minimum_size = Vector2(300, 0)
	ov.add_child(objective_lbl)

	toasts = VBoxContainer.new()
	toasts.position = Vector2(-470, -40)
	toasts.size = Vector2(440, 300)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.add_theme_constant_override("separation", 8)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)

	sub_box = _panel(18)
	sub_box.position = Vector2(-430, -210)
	sub_box.custom_minimum_size = Vector2(860, 0)
	sub_box.visible = false
	add_child(sub_box)
	var sv := VBoxContainer.new()
	sub_box.add_child(sv)
	sub_speaker = UiTheme.label("", 16, UiTheme.ACCENT, true)
	sv.add_child(sub_speaker)
	sub_text = UiTheme.label("", 23)
	sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_text.custom_minimum_size = Vector2(820, 0)
	sv.add_child(sub_text)

	travel_lbl = UiTheme.shadowed(UiTheme.label("", 96, UiTheme.CREAM, true), 6)
	travel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	travel_lbl.position = Vector2(-500, -70)
	travel_lbl.size = Vector2(1000, 140)
	travel_lbl.visible = false
	add_child(travel_lbl)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	move_child(travel_lbl, get_child_count() - 1)


func _layout() -> void:
	var s := size
	top_right.position = Vector2(s.x - top_right.size.x - 24.0, 20.0)
	bottom.position = Vector2((s.x - bottom.size.x) * 0.5, s.y - bottom.size.y - 22.0)
	prompt_lbl.position = Vector2(s.x * 0.5 - 400.0, s.y * 0.5 + 46.0)
	hint_lbl.position = Vector2(s.x * 0.5 - 500.0, s.y * 0.5 - 130.0)
	room_lbl.position = Vector2(s.x * 0.5 - 300.0, 26.0)
	toasts.position = Vector2(s.x - 470.0, s.y * 0.5 - 60.0)
	sub_box.position = Vector2((s.x - sub_box.size.x) * 0.5, s.y - sub_box.size.y - 150.0)
	travel_lbl.position = Vector2(s.x * 0.5 - 500.0, s.y * 0.5 - 70.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_layout()
	shown_px = lerpf(shown_px, Game.painted_px, clampf(delta * 8.0, 0.0, 1.0))
	if absf(shown_px - Game.painted_px) < 2.0:
		shown_px = Game.painted_px
	shown_money = lerpf(shown_money, Game.money, clampf(delta * 9.0, 0.0, 1.0))
	if absf(shown_money - Game.money) < 0.01:
		shown_money = Game.money
	var total := float(Game.total_px())
	surface_lbl.text = "%s / %s cm²" % [Game.fmt_int(shown_px * Balance.CM2_PER_PX), Game.fmt_int(total * Balance.CM2_PER_PX)]
	surface_bar.value = shown_px / total
	walls_lbl.text = "Murs  %d / %d" % [Game.walls_done, BuildingLayout.building_total_walls()]
	rooms_lbl.text = "Pièces  %d / %d" % [Game.rooms_done, Balance.FLOORS * Balance.ROOMS_PER_FLOOR]
	floors_lbl.text = "Étages  %d / %d" % [Game.floors_done, Balance.FLOORS]
	money_lbl.text = Game.fmt_money(shown_money)
	keys_lbl.text = "Clés : %d" % Game.keys
	var extras := []
	if Game.bombs > 0:
		extras.append("Bombes : %d" % Game.bombs)
	if Game.paintings > 0:
		extras.append("Tableaux : %d" % Game.paintings)
	if Game.level("apprentis") > 0:
		extras.append("Apprentis : %d" % Game.level("apprentis"))
	if Game.order_timer > 0.0:
		extras.append("Livraison : %d s" % int(Game.order_timer))
	extra_lbl.text = "   ".join(extras)
	var t := Game.tool_data()
	tool_lbl.text = "%s · %s cm" % [t.name, Game.fmt_num(Game.tool_width_cm(), 1)]
	color_swatch.color = Game.color(Game.current_color)
	color_lbl.text = "%s   [X/C] nuancier   [1-6] outil" % Balance.palette_name(Game.current_color)
	paint_lbl.text = "Peinture  %s / %s L" % [Game.fmt_num(Game.paint, 1), Game.fmt_num(Game.capacity(), 0)]
	paint_bar.value = Game.paint / Game.capacity()
	var low := Game.paint < Game.capacity() * 0.15
	var pf := paint_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if pf:
		pf = pf.duplicate()
		pf.bg_color = Game.color(Game.current_color) if not low else UiTheme.BAD.lerp(Color(1, 1, 1), 0.3 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)))
		paint_bar.add_theme_stylebox_override("fill", pf)
	if player:
		var pr := player.focus_prompt()
		prompt_lbl.text = ("[E]  " + pr) if pr != "" else ""
	var rid := Game.current_room_id
	if rid >= 0:
		var r := BuildingLayout.room(rid)
		var st := Game.room_state(rid)
		var pct := int(floor(Game.room_painted_ratio(rid) * 100.0))
		room_lbl.text = "%s · %s   %s" % [r.label, r.name, "TERMINÉE" if st == 2 else ("%d %%" % pct)]
		var o := Orders.get_order(rid)
		if not o.is_empty() and st != 2:
			var want := "%s" % Balance.palette_name(int(o.main))
			if int(o.accent) >= 0:
				want += " + accent %s" % Balance.palette_name(int(o.accent))
			room_lbl.text += "\nVendu à %s : %s" % [o.buyer, want]
	else:
		room_lbl.text = ("Étage %d" % Game.player_floor) if Game.player_floor > 0 else ""
	objective_lbl.text = objective()
	objective_box.visible = objective_lbl.text != ""
	if _hint_time > 0.0:
		_hint_time -= delta
		hint_lbl.modulate.a = clampf(_hint_time, 0.0, 1.0)
	_update_subtitles(delta)
	crosshair.queue_redraw()


func _on_wall_paid(_rid: int, _wi: int, value: float) -> void:
	Sfx.play("coin", randf_range(0.95, 1.08), -2.0)
	var l := UiTheme.shadowed(UiTheme.label("+%s" % Game.fmt_money(value), 34, UiTheme.GOLD, true), 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(300, 50)
	l.position = Vector2(size.x * 0.5 - 150.0 + randf_range(-40, 40), size.y * 0.5 - 90.0)
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 110.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func show_hint(text: String) -> void:
	hint_lbl.text = text
	_hint_time = 2.5


func _draw_crosshair() -> void:
	if player == null or not Game.playing or Game.ui_blocking:
		return
	var c := crosshair.size * 0.5
	var col := Color(1, 1, 1, 0.85)
	match player.aim_state:
		"ok":
			col = Game.color(Game.current_color)
		"high", "far":
			col = Color(1, 0.6, 0.3, 0.8)
		"locked", "empty":
			col = Color(1, 0.35, 0.3, 0.8)
		"done":
			col = Color(0.5, 1.0, 0.6, 0.8)
	crosshair.draw_circle(c, 3.0, Color(0, 0, 0, 0.5))
	crosshair.draw_circle(c, 2.0, Color(1, 1, 1, 0.95))
	var r := player.brush_screen_radius
	if r > 3.0 and player.aim_state != "none":
		r = minf(r, 400.0)
		crosshair.draw_arc(c, r, 0, TAU, 48, Color(0, 0, 0, 0.35), 4.0, true)
		crosshair.draw_arc(c, r, 0, TAU, 48, col, 2.0, true)
	if player.aim_room >= 0 and player.aim_wall >= 0 and Game.room_state(player.aim_room) != 0:
		var rid := player.aim_room
		var wi := player.aim_wall
		var info := ""
		var want := Orders.wanted(rid, wi)
		var has_w: bool = Game.rooms.has(rid) and Game.rooms[rid].walls.size() > wi
		if want >= 0 and Game.room_state(rid) == 1:
			var good := want == Game.current_color
			var line := "Voulu ici : %s" % Balance.palette_name(want)
			if has_w and Game.rooms[rid].walls[wi].done and not Game.wall_ok(rid, wi):
				line = "Mauvaise couleur ! Voulu : %s" % Balance.palette_name(want)
			var lc := UiTheme.GOOD if good else UiTheme.BAD
			crosshair.draw_rect(Rect2(c + Vector2(-150, 74), Vector2(14, 14)), Game.color(want))
			crosshair.draw_string(UiTheme.display_font(), c + Vector2(-131, 89), line, HORIZONTAL_ALIGNMENT_LEFT, 300, 18, Color(0, 0, 0, 0.55))
			crosshair.draw_string(UiTheme.display_font(), c + Vector2(-132, 87), line, HORIZONTAL_ALIGNMENT_LEFT, 300, 18, lc)
		if Game.wall_ok(rid, wi):
			info = "Pan terminé"
		elif has_w and Game.rooms[rid].walls[wi].done:
			info = "À repeindre"
		else:
			var wd: Dictionary = BuildingLayout.walls(rid)[wi]
			var pct := 0
			if Game.rooms.has(rid) and Game.rooms[rid].walls.size() > wi:
				var wdata: PackedByteArray = Game.rooms[rid].walls[wi].data
				pct = int(floor(float(wdata.count(Game.current_color + 1)) / float(maxi(int(wd.paintable), 1)) * 100.0))
			info = "%s m²  ·  %s  ·  %d %%" % [Game.fmt_num(Game.wall_area_m2(rid, wi), 1), Game.fmt_money(Game.wall_value(rid, wi)), pct]
		crosshair.draw_string(UiTheme.display_font(), c + Vector2(-160, 64), info, HORIZONTAL_ALIGNMENT_CENTER, 320, 20, Color(0, 0, 0, 0.55))
		crosshair.draw_string(UiTheme.display_font(), c + Vector2(-161, 62), info, HORIZONTAL_ALIGNMENT_CENTER, 320, 20, UiTheme.GOLD if info != "Pan terminé" else UiTheme.GOOD)
	if player.aim_state == "high":
		crosshair.draw_string(UiTheme.body_font(), c + Vector2(-60, -24), "trop haut", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, col)
	elif player.aim_state == "far":
		crosshair.draw_string(UiTheme.body_font(), c + Vector2(-60, -24), "approche-toi", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, col)


func objective() -> String:
	if not Game.playing:
		return ""
	if Game.floors_done >= Balance.FLOORS and not Game.ending_seen:
		return "Le bouton 101 de l'ascenseur s'est allumé."
	if Game.painted_px == 0:
		if Game.paint <= 0.05:
			return "Achète de la peinture à la droguerie, de l'autre côté de la rue."
		if Game.keys == 0 and Game.rooms_opened == 0:
			return "Entre dans l'immeuble et va voir le concierge : il vend les clés."
		if Game.rooms_opened == 0:
			return "Prends l'ascenseur jusqu'au 1er étage et ouvre une porte avec ta clé."
		return "Vise un mur et maintiens le clic gauche pour peindre."
	if Game.walls_done == 0:
		return "Chaque pan de mur terminé est payé. Commence par les petits : retours, recoins, poteaux."
	if Game.rooms_done == 0:
		return "Termine ta première pièce : les 4 murs doivent être peints."
	if Game.floors_unlocked < 2 and Game.floor_done_count(1) >= 2:
		return "Achète l'accès au 2e étage chez le concierge."
	return ""


func add_toast(text: String, kind := "info") -> void:
	var p := PanelContainer.new()
	var col := UiTheme.INK
	var fc := UiTheme.CREAM
	match kind:
		"good":
			col = Color(0.12, 0.3, 0.18, 0.92)
		"bad":
			col = Color(0.35, 0.1, 0.1, 0.92)
		"big":
			col = Color(0.42, 0.26, 0.06, 0.95)
			fc = UiTheme.GOLD
		"mystery":
			col = Color(0.08, 0.14, 0.32, 0.95)
			fc = Color(0.7, 0.82, 1.0)
	p.add_theme_stylebox_override("panel", UiTheme.box(col, 12, Color(1, 1, 1, 0.08), 1, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiTheme.label(text, 19 if kind != "big" else 22, fc, kind == "big")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	p.add_child(l)
	toasts.add_child(p)
	p.modulate.a = 0.0
	p.position.x = 60
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2 if kind != "big" else 4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
	while toasts.get_child_count() > 4:
		var old := toasts.get_child(0)
		toasts.remove_child(old)
		old.queue_free()


func say(speaker: String, text: String) -> void:
	_sub_queue.append([speaker, text])
	if _sub_full == "":
		_next_sub()


func _next_sub() -> void:
	if _sub_queue.is_empty():
		_sub_full = ""
		sub_box.visible = false
		return
	var item: Array = _sub_queue.pop_front()
	_sub_speaker = item[0]
	_sub_full = item[1]
	_sub_chars = 0.0
	_sub_hold = 2.2 + _sub_full.length() * 0.025
	sub_speaker.text = _sub_speaker.to_upper()
	sub_text.text = ""
	sub_box.visible = true
	if world:
		world.on_speaker_talk(_sub_speaker, _sub_full.length() / 38.0)


func skip_sub() -> void:
	if _sub_full == "":
		return
	if _sub_chars < _sub_full.length():
		_sub_chars = _sub_full.length()
	else:
		_sub_hold = 0.0


func is_talking() -> bool:
	return _sub_full != ""


func _update_subtitles(delta: float) -> void:
	if _sub_full == "":
		return
	if _sub_chars < _sub_full.length():
		_sub_chars += delta * 42.0
		_blip_acc += delta * 42.0
		if _blip_acc > 2.5:
			_blip_acc = 0.0
			var pitch := 1.0
			match _sub_speaker:
				"Le concierge":
					pitch = 0.75
				"Anselme":
					pitch = 0.6
				"Toi":
					pitch = 1.2
			Sfx.play("blip", pitch * randf_range(0.92, 1.08), -10.0)
		sub_text.text = _sub_full.substr(0, int(_sub_chars))
	else:
		sub_text.text = _sub_full
		_sub_hold -= delta
		if _sub_hold <= 0.0:
			_next_sub()


func fade_to(alpha: float, duration: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, duration)
	return tw


func set_play_visible(v: bool) -> void:
	for c in [top_left, top_right, bottom, objective_box, toasts, crosshair, prompt_lbl, room_lbl]:
		c.visible = v
