class_name ShopUi
extends Control

signal closed

var shop := "peinture"
var title_lbl: Label
var quote_lbl: Label
var money_lbl: Label
var list: VBoxContainer
var scroll: ScrollContainer
var _dirty := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.1, 0.12, 0.97), 22, Color(1, 1, 1, 0.08), 1, 26))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(980, 760)
	panel.position = Vector2(-490, -380)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	title_lbl = UiTheme.label("", 40, UiTheme.CREAM, true)
	hv.add_child(title_lbl)
	quote_lbl = UiTheme.label("", 18, UiTheme.MUTED)
	quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_lbl.custom_minimum_size = Vector2(640, 0)
	hv.add_child(quote_lbl)
	var rv := VBoxContainer.new()
	head.add_child(rv)
	money_lbl = UiTheme.label("", 34, UiTheme.GOLD, true)
	money_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rv.add_child(money_lbl)
	var close := Button.new()
	close.text = "Fermer  [Échap]"
	close.pressed.connect(close_shop)
	rv.add_child(close)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	Game.money_changed.connect(_mark)
	Game.stats_changed.connect(_mark)
	Game.paint_changed.connect(_mark)
	Game.tool_changed.connect(_mark)


func _mark() -> void:
	_dirty = true


func open(which: String, quote := "") -> void:
	shop = which
	title_lbl.text = "La droguerie" if shop == "peinture" else "La loge du concierge"
	quote_lbl.text = quote
	visible = true
	Game.ui_blocking = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rebuild()
	scroll.scroll_vertical = 0
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func close_shop() -> void:
	if not visible:
		return
	visible = false
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play("click")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close_shop()


func _process(_delta: float) -> void:
	if visible:
		money_lbl.text = Game.fmt_money(Game.money)
		if _dirty:
			_dirty = false
			_rebuild()


func _section(text: String) -> void:
	var l := UiTheme.label(text.to_upper(), 15, UiTheme.ACCENT)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 12)
	m.add_child(l)
	list.add_child(m)


func _row(title: String, desc: String, effect: String, btn_text: String, cost: float, action: Callable, enabled := true, swatch := Color(0, 0, 0, 0)) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(1, 1, 1, 0.045), 12, Color(1, 1, 1, 0.04), 1, 14))
	list.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	if swatch.a > 0.0:
		var sw := ColorRect.new()
		sw.color = swatch
		sw.custom_minimum_size = Vector2(44, 44)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sw)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(UiTheme.label(title, 21, UiTheme.CREAM, true))
	if desc != "":
		var d := UiTheme.label(desc, 16, UiTheme.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	if effect != "":
		v.add_child(UiTheme.label(effect, 17, UiTheme.GOOD))
	var b := Button.new()
	b.custom_minimum_size = Vector2(210, 52)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.text = btn_text
	var affordable := cost <= 0.0 or Game.can_afford(cost)
	b.disabled = not enabled or not affordable
	if enabled and not affordable:
		b.add_theme_color_override("font_disabled_color", UiTheme.BAD.lerp(UiTheme.MUTED, 0.3))
	b.pressed.connect(_on_button.bind(action))
	h.add_child(b)


func _on_button(action: Callable) -> void:
	action.call()
	_dirty = true


func _price(c: float) -> String:
	return Game.fmt_money(c)


func _rebuild() -> void:
	for c in list.get_children():
		c.queue_free()
	if shop == "peinture":
		_build_paint_shop()
	else:
		_build_concierge()


func _upgrade_row(id: String, effect: String) -> void:
	var u: Dictionary = Balance.UPGRADES[id]
	var lv := Game.level(id)
	var mx := int(u.max)
	if u.has("requires") and Game.level(u.requires) <= 0:
		return
	if lv >= mx:
		_row(u.name, u.desc, effect, "Au maximum", 0.0, func() -> void: pass, false)
	else:
		var c := Balance.upgrade_cost(id, lv)
		_row("%s  ·  niv. %d/%d" % [u.name, lv, mx], u.desc, effect, _price(c), c, func() -> void: Game.buy_upgrade(id))


func _build_paint_shop() -> void:
	_section("Peinture")
	var room_left := Game.capacity() - Game.paint
	var fill_cost := room_left * Game.paint_price()
	_row("Remplir ton stock", "Tu portes %s / %s L. Un litre couvre %s cm²." % [Game.fmt_num(Game.paint, 1), Game.fmt_num(Game.capacity(), 0), Game.fmt_int(Balance.CM2_PER_LITER * Game.rendement())], "%s le litre" % _price(Game.paint_price()), "Remplir · %s" % _price(fill_cost) if room_left > 0.05 else "Stock plein", minf(fill_cost, maxf(Game.money, 0.01)), func() -> void: Game.buy_paint(room_left), room_left > 0.05)
	_row("Un litre de plus", "Pour finir un mur sans tout acheter.", "", "+1 L · %s" % _price(Game.paint_price()), Game.paint_price(), func() -> void: Game.buy_paint(1.0), room_left > 0.05)

	_section("Outils")
	var next_shown := false
	for i in Balance.TOOLS.size():
		var t: Dictionary = Balance.TOOLS[i]
		if Game.tools_owned[i]:
			var lv: int = Game.tool_levels[i]
			var mx := int(t.levels)
			var w0 := Balance.tool_width(i, lv)
			if lv >= mx:
				_row("%s · %s cm" % [t.name, Game.fmt_num(w0, 1)], "Largeur au maximum.", "", "Au maximum", 0.0, func() -> void: pass, false)
			else:
				var c := Balance.tool_level_cost(i, lv)
				_row("%s plus large  ·  niv. %d/%d" % [t.name, lv, mx], t.desc, "%s cm → %s cm" % [Game.fmt_num(w0, 1), Game.fmt_num(Balance.tool_width(i, lv + 1), 1)], _price(c), c, func() -> void: Game.buy_tool_level(i))
		elif not next_shown:
			next_shown = true
			var extra := ""
			if float(t.reach) > 0.0:
				extra = "  Atteint %s m de plus en hauteur." % Game.fmt_num(t.reach, 2)
			_row(t.name, t.desc + extra, "%s cm de large, portée %s m" % [Game.fmt_num(t.w0, 0), Game.fmt_num(t.range, 1)], _price(t.price), t.price, func() -> void: Game.buy_tool(i))
	_upgrade_row("vitesse", "%d cm/s → %d cm/s" % [int(140.0 * (1.0 + 0.28 * Game.level("vitesse"))), int(140.0 * (1.0 + 0.28 * (Game.level("vitesse") + 1)))])
	if Game.height_level + 1 < Balance.HEIGHTS.size():
		var hn: Dictionary = Balance.HEIGHTS[Game.height_level + 1]
		_row(hn.name, "Pour atteindre le haut des murs. Les étages du haut ont des plafonds plus hauts.", "%s m → %s m" % [Game.fmt_num(Balance.HEIGHTS[Game.height_level].h, 2), Game.fmt_num(hn.h, 2)], _price(hn.price), hn.price, Game.buy_height)

	_section("Transport et rendement")
	if Game.transport_level + 1 < Balance.TRANSPORTS.size():
		var tn: Dictionary = Balance.TRANSPORTS[Game.transport_level + 1]
		_row(tn.name, "Porter plus de peinture, faire moins d'allers-retours.", "%s L → %s L" % [Game.fmt_num(Game.capacity(), 0), Game.fmt_num(tn.cap, 0)], _price(tn.price), tn.price, Game.buy_transport)
	_upgrade_row("rendement", "%s cm²/L → %s cm²/L" % [Game.fmt_int(Balance.CM2_PER_LITER * Game.rendement()), Game.fmt_int(Balance.CM2_PER_LITER * (1.0 + 0.35 * (Game.level("rendement") + 1)))])
	_upgrade_row("remise", "%s/L → %s/L" % [_price(Game.paint_price()), _price(Balance.PAINT_PRICE_PER_LITER * (1.0 - 0.07 * (Game.level("remise") + 1)))])

	_section("Couleurs")
	for i in Balance.COLORS.size():
		var c: Dictionary = Balance.COLORS[i]
		if Game.colors_owned[i]:
			var cur := i == Game.current_color
			_row(c.name, "Chaque mur garde la couleur de ton premier coup de rouleau.", "", "En main" if cur else "Choisir", 0.0, func() -> void: Game.buy_color(i), not cur, c.color)
		else:
			_row(c.name, "Nouvelle teinte.", "", _price(c.price), c.price, func() -> void: Game.buy_color(i), true, c.color)

	if Game.tools_owned[3]:
		_section("Spécial")
		var bp := Balance.bomb_price(Game.bombs_bought)
		_row("Bombe de peinture", "Pose-la dans une pièce ouverte avec [B], sors, et boum : la pièce entière est peinte. Peinture comprise.", "Tu en as %d" % Game.bombs, _price(bp), bp, Game.buy_bomb)


func _build_concierge() -> void:
	_section("Clés")
	var kp := Balance.key_price(Game.rooms_opened + Game.keys)
	_row("Une clé", "Une clé ouvre une pièce. Tu en as %d." % Game.keys, "", _price(kp), kp, Game.buy_key)

	_section("Étages")
	if Game.floors_unlocked < Balance.FLOORS:
		var nf := Game.floors_unlocked + 1
		var fp := Balance.floor_price(nf)
		_row("Ouvrir l'étage %d" % nf, "Le concierge débloque l'ascenseur pour l'étage suivant.", "Étages ouverts : %d / %d" % [Game.floors_unlocked, Balance.FLOORS], _price(fp), fp, Game.buy_floor)
	else:
		_row("Tous les étages sont ouverts", "Il n'y a pas de 101e étage. Vraiment pas.", "", "—", 0.0, func() -> void: pass, false)

	_section("Équipe")
	_upgrade_row("apprentis", "%d apprenti(s) → %d" % [Game.level("apprentis"), Game.level("apprentis") + 1])
	_upgrade_row("formation", "+30 % de vitesse par niveau")
	_upgrade_row("porteur", "Commande automatique sous 15 % de stock")

	_section("Immeuble")
	_upgrade_row("tarif", "×%s → ×%s par pan de mur" % [Game.fmt_num(pow(1.12, Game.level("tarif")), 2), Game.fmt_num(pow(1.12, Game.level("tarif") + 1), 2)])
	_upgrade_row("ascenseur", "Trajet plus court")
	_upgrade_row("monte_charge","Livraison en %d s" % int(Game.order_delay()) if Game.level("monte_charge") > 0 else "Un terminal de commande à chaque étage")

	if Game.paintings > 0:
		_section("Tableaux")
		var val := Game.paintings_value()
		_row("Vendre tes tableaux (%d)" % Game.paintings, "Le concierge collectionne les croûtes des anciens locataires.", "", "Vendre · %s" % _price(val), 0.0, Game.sell_paintings)
