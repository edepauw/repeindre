class_name Menus
extends Control

signal play_pressed(continue_game: bool)
signal resume_pressed
signal quit_to_menu
signal prestige_pressed
signal debug_action(id: String)

var main_panel: Control
var pause_panel: Control
var options_panel: Control
var confirm_panel: Control
var end_panel: Control
var debug_panel: Control
var intro_layer: Control
var intro_lbl: Label
var continue_btn: Button
var end_stats: Label
var _options_back: Control
var _intro_lines: Array = []
var _intro_cb: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.get_theme()
	_build_main()
	_build_pause()
	_build_options()
	_build_confirm()
	_build_end()
	_build_debug()
	_build_intro()
	_hide_all()


func _center_panel(w: float, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(0.08, 0.09, 0.11, 0.94), 22, Color(1, 1, 1, 0.08), 1, 30))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(w, h)
	p.position = Vector2(-w * 0.5, -h * 0.5)
	return p


func _btn(parent: Control, text: String, cb: Callable, big := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 62 if big else 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if big:
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_font_override("font", UiTheme.display_font())
	b.pressed.connect(func() -> void: Sfx.play("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_main() -> void:
	main_panel = Control.new()
	main_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(main_panel)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0.0)])
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_panel.add_child(grad)
	var v := VBoxContainer.new()
	v.position = Vector2(110, 150)
	v.add_theme_constant_override("separation", 14)
	main_panel.add_child(v)
	var title := UiTheme.shadowed(UiTheme.label(Balance.GAME_TITLE.to_upper(), 104, UiTheme.CREAM, true), 6)
	v.add_child(title)
	var stripe := ColorRect.new()
	stripe.color = UiTheme.ACCENT
	stripe.custom_minimum_size = Vector2(460, 10)
	v.add_child(stripe)
	var tag := UiTheme.shadowed(UiTheme.label(Balance.TAGLINE, 30, Color(1, 0.92, 0.8)))
	v.add_child(tag)
	var total := UiTheme.shadowed(UiTheme.label("%s cm² de murs à repeindre." % Game.fmt_int(Game.total_px() * Balance.CM2_PER_PX), 22, UiTheme.MUTED))
	v.add_child(total)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	v.add_child(spacer)
	continue_btn = _btn(v, "Continuer", func() -> void: play_pressed.emit(true), true)
	_btn(v, "Nouvelle partie", _on_new_game, true)
	_btn(v, "Options", func() -> void: _show_options(main_panel))
	_btn(v, "Quitter", func() -> void: get_tree().quit())
	var hint := UiTheme.shadowed(UiTheme.label("ZQSD / WASD  ·  souris  ·  clic gauche : peindre  ·  E : interagir  ·  Échap : pause", 16, UiTheme.MUTED))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(110, -60)
	main_panel.add_child(hint)


func show_main() -> void:
	_hide_all()
	main_panel.visible = true
	continue_btn.visible = Game.has_save()
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_new_game() -> void:
	if Game.has_save():
		_hide_all()
		confirm_panel.visible = true
	else:
		play_pressed.emit(false)


func _build_confirm() -> void:
	confirm_panel = _center_panel(620, 300)
	add_child(confirm_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	confirm_panel.add_child(v)
	v.add_child(UiTheme.label("Recommencer à zéro ?", 32, UiTheme.CREAM, true))
	var l := UiTheme.label("Ta partie en cours sera effacée : argent, outils et pièces repeintes.", 19, UiTheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var b1 := _btn(h, "Effacer et recommencer", func() -> void: play_pressed.emit(false))
	b1.custom_minimum_size = Vector2(260, 54)
	var b2 := _btn(h, "Annuler", show_main)
	b2.custom_minimum_size = Vector2(200, 54)


func _build_pause() -> void:
	pause_panel = _center_panel(460, 470)
	add_child(pause_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pause_panel.add_child(v)
	var t := UiTheme.label("PAUSE", 44, UiTheme.CREAM, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_btn(v, "Reprendre", func() -> void: resume_pressed.emit(), true)
	_btn(v, "Options", func() -> void: _show_options(pause_panel))
	_btn(v, "Sauvegarder et revenir au menu", func() -> void: quit_to_menu.emit())
	_btn(v, "Quitter le jeu", func() -> void:
		Game.save_game()
		get_tree().quit())


func show_pause() -> void:
	_hide_all()
	pause_panel.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _slider(parent: Control, text: String, key: String, mn: float, mx: float, step: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	parent.add_child(h)
	var l := UiTheme.label(text, 19)
	l.custom_minimum_size = Vector2(230, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = float(Game.settings[key])
	s.custom_minimum_size = Vector2(300, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var val := UiTheme.label("", 17, UiTheme.MUTED)
	val.custom_minimum_size = Vector2(60, 0)
	h.add_child(val)
	var upd := func(x: float) -> void:
		Game.settings[key] = x
		val.text = str(int(x)) if mx > 10.0 else "%d %%" % int(x * 100.0 / mx)
		Game.apply_settings()
	s.value_changed.connect(upd)
	upd.call(s.value)
	s.set_meta("key", key)


func _build_options() -> void:
	options_panel = _center_panel(720, 520)
	add_child(options_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	options_panel.add_child(v)
	v.add_child(UiTheme.label("OPTIONS", 40, UiTheme.CREAM, true))
	_slider(v, "Volume général", "master", 0.0, 1.0, 0.01)
	_slider(v, "Musique", "music", 0.0, 1.0, 0.01)
	_slider(v, "Effets", "sfx", 0.0, 1.0, 0.01)
	_slider(v, "Sensibilité souris", "sensitivity", 0.05, 0.6, 0.01)
	_slider(v, "Champ de vision", "fov", 60.0, 100.0, 1.0)
	var fs := CheckBox.new()
	fs.text = "Plein écran"
	fs.button_pressed = bool(Game.settings.fullscreen)
	fs.add_theme_font_size_override("font_size", 19)
	fs.toggled.connect(func(on: bool) -> void:
		Game.settings.fullscreen = on
		Game.apply_settings())
	v.add_child(fs)
	_btn(v, "Retour", func() -> void:
		Game.save_settings()
		options_panel.visible = false
		_options_back.visible = true)


func _show_options(back: Control) -> void:
	_options_back = back
	back.visible = false
	options_panel.visible = true


func _build_end() -> void:
	end_panel = _center_panel(860, 560)
	add_child(end_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	end_panel.add_child(v)
	v.add_child(UiTheme.label("LA TOUR EST REPEINTE", 48, UiTheme.GOLD, true))
	end_stats = UiTheme.label("", 21)
	end_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(end_stats)
	_btn(v, "Un nouvel immeuble (gains ×2)", func() -> void: prestige_pressed.emit(), true)
	_btn(v, "Rester dans cette tour", func() -> void:
		_hide_all()
		resume_pressed.emit())


func show_end() -> void:
	_hide_all()
	end_stats.text = "Tu as repeint %s cm², %d murs et %d pièces en %s.\n\nAnselme t'a confié son pinceau d'or. Un autre immeuble gris attend quelque part en ville : tout y sera payé deux fois plus.\n\nTu peux aussi rester ici : la tour brille, et elle est à toi." % [Game.fmt_int(Game.painted_cm2()), Game.walls_done, Game.rooms_done, _fmt_time(Game.play_time)]
	end_panel.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _fmt_time(t: float) -> String:
	var h := int(t / 3600.0)
	var m := int(fmod(t, 3600.0) / 60.0)
	return "%d h %02d" % [h, m] if h > 0 else "%d min" % m


func _build_debug() -> void:
	debug_panel = PanelContainer.new()
	debug_panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.05, 0.05, 0.06, 0.95), 12, UiTheme.ACCENT, 2, 16))
	debug_panel.position = Vector2(24, 300)
	add_child(debug_panel)
	var v := VBoxContainer.new()
	debug_panel.add_child(v)
	v.add_child(UiTheme.label("DEBUG  [F1]", 18, UiTheme.ACCENT, true))
	for item in [["money", "+100 000 €"], ["keys", "+20 clés"], ["paint", "Peinture pleine"], ["floors", "Ouvrir tous les étages"], ["tools", "Tous les outils"], ["room", "Finir la pièce actuelle"], ["floor", "Finir l'étage actuel"], ["99", "Finir 99 étages"], ["speed", "Vitesse ×10 (on/off)"], ["footprints", "Déclencher des traces"], ["shot", "Capture HD"]]:
		var b := Button.new()
		b.text = item[1]
		b.custom_minimum_size = Vector2(280, 38)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void: debug_action.emit(item[0]))
		v.add_child(b)


func toggle_debug() -> void:
	debug_panel.visible = not debug_panel.visible
	if debug_panel.visible:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Game.ui_blocking = true
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Game.ui_blocking = false


func _build_intro() -> void:
	intro_layer = ColorRect.new()
	(intro_layer as ColorRect).color = Color(0.03, 0.03, 0.04, 1.0)
	intro_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(intro_layer)
	intro_lbl = UiTheme.label("", 54, UiTheme.CREAM, true)
	intro_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_layer.add_child(intro_lbl)
	var skip := UiTheme.label("Clic ou Espace pour passer", 16, UiTheme.MUTED)
	skip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip.position = Vector2(-150, -60)
	skip.size = Vector2(300, 30)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_layer.add_child(skip)


func play_intro(lines: Array, done: Callable) -> void:
	_hide_all()
	intro_layer.visible = true
	intro_layer.modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_lines = lines.duplicate()
	_intro_cb = done
	_next_intro()


func _next_intro() -> void:
	if _intro_lines.is_empty():
		var tw := create_tween()
		tw.tween_property(intro_layer, "modulate:a", 0.0, 1.2)
		tw.tween_callback(func() -> void:
			intro_layer.visible = false
			mouse_filter = Control.MOUSE_FILTER_IGNORE)
		if _intro_cb.is_valid():
			var cb := _intro_cb
			_intro_cb = Callable()
			cb.call()
		return
	var line: String = _intro_lines.pop_front()
	intro_lbl.text = line
	intro_lbl.modulate.a = 0.0
	Sfx.play("thud", 1.0, -6.0)
	var tw := create_tween()
	tw.tween_property(intro_lbl, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.6)
	tw.tween_property(intro_lbl, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_next_intro)
	intro_lbl.set_meta("tween", tw)


func _gui_input(event: InputEvent) -> void:
	if intro_layer.visible and _intro_cb.is_valid():
		if (event is InputEventMouseButton and event.pressed) or event.is_action_pressed("jump"):
			_skip_intro()


func _unhandled_input(event: InputEvent) -> void:
	if intro_layer.visible and _intro_cb.is_valid() and (event.is_action_pressed("jump") or (event is InputEventMouseButton and event.pressed)):
		_skip_intro()


func _skip_intro() -> void:
	var tw: Tween = intro_lbl.get_meta("tween") if intro_lbl.has_meta("tween") else null
	if tw:
		tw.kill()
	_intro_lines.clear()
	_next_intro()


func _hide_all() -> void:
	for p in [main_panel, pause_panel, options_panel, confirm_panel, end_panel, intro_layer]:
		p.visible = false
	debug_panel.visible = false


func hide_menus() -> void:
	_hide_all()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
