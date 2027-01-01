extends PanelContainer
## Squad, formation, bag and crafting between fights.

signal closed

const Ui = preload("res://scripts/ui.gd")
const Db = preload("res://scripts/db.gd")
const Unit = preload("res://scripts/unit.gd")
const Run = preload("res://scripts/run.gd")
const Battle = preload("res://scripts/battle.gd")

var run: Run
var who: Unit
var crafting: bool = false
var sure: String = ""
var cols: HBoxContainer


func setup(r: Run) -> void:
	run = r
	who = run.party[0]
	add_theme_stylebox_override("panel", Ui.box(Color(0.13, 0.14, 0.18), 18))
	cols = Ui.line(18)
	add_child(cols)
	draw()


func redo(action: Callable) -> void:
	sure = ""
	action.call()
	if not run.party.has(who):
		who = run.party[0]
	draw()


## Things that can't be undone ask for a second click.
func confirm(key: String, action: Callable) -> void:
	if sure == key:
		redo(action)
	else:
		sure = key
		draw()


func draw() -> void:
	Ui.clear(cols)
	draw_squad()
	draw_sheet()
	draw_bag()


func draw_squad() -> void:
	var v: VBoxContainer = Ui.column(6)
	v.custom_minimum_size.x = 300
	cols.add_child(v)
	v.add_child(Ui.label("Squad %d/%d" % [run.party.size(), Run.MAX_PARTY], 26))
	for u: Unit in run.party:
		var b: Button = Ui.button("%s  %d/%d" % [u.name, u.hp, u.max_hp], redo.bind(func() -> void: who = u), 20, Color(0.3, 0.45, 0.55) if u == who else Color(0.22, 0.25, 0.32))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
	v.add_child(Ui.label("Formation: click a slot to place %s" % who.name.split(" ")[0], 18, Color(1.0, 0.9, 0.5), 300))
	var h: HBoxContainer = Ui.line(6)
	v.add_child(h)
	for group: Array in [["Back", 2, 3, 4], ["Front", 0, 1]]:
		var c: VBoxContainer = Ui.column(4)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(c)
		c.add_child(Ui.label(group[0], 18))
		for cell: int in group.slice(1):
			var u: Unit = Battle.unit_at(run.party, cell)
			var b: Button = Ui.button("-" if u == null else u.name.split(" ")[0], redo.bind(func() -> void: Battle.place(run.party, who, cell)), 18, Color(0.24, 0.27, 0.34) if u == null else Color(0.3, 0.4, 0.48))
			b.custom_minimum_size = Vector2(146, 42)
			b.clip_text = true
			c.add_child(b)
	var deployed: int = run.party.filter(func(u: Unit) -> bool: return u.slot >= 0).size()
	var bench: Button = Ui.button("Send to bench", redo.bind(func() -> void: who.slot = -1), 18)
	bench.disabled = who.slot < 0 or deployed < 2
	v.add_child(bench)


func gear_line(v: VBoxContainer, title: String, it: Dictionary, empty: String) -> void:
	v.add_child(Ui.label(title, 18, Color(0.65, 0.68, 0.75)))
	if it.is_empty():
		v.add_child(Ui.label(empty, 20, Color(0.55, 0.57, 0.62)))
	else:
		v.add_child(Ui.label(it["name"], 22, Db.RARITY_COLOR[it["rarity"]]))
		v.add_child(Ui.label(it["desc"], 18, Color(0.8, 0.82, 0.86), 380))


func draw_sheet() -> void:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size.x = 396
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(sc)
	var v: VBoxContainer = Ui.column(4)
	v.custom_minimum_size.x = 380
	sc.add_child(v)
	var kind: Dictionary = Db.ARCHETYPES[who.archetype]
	v.add_child(Ui.label(who.name, 28, who.color))
	v.add_child(Ui.label(who.desc, 18, Color(0.8, 0.82, 0.86), 380))
	v.add_child(Ui.label("Health %d/%d   Speed %d   Armor %d" % [who.hp, who.max_hp, who.speed(), who.armor_value()], 20))
	v.add_child(Ui.label(kind["name"] + (", 2 slots" if who.size == 2 else ""), 22, Color(1.0, 0.9, 0.5)))
	v.add_child(Ui.label(kind["gear"] + ".", 18, Color(0.8, 0.82, 0.86), 380))
	v.add_child(Ui.label(kind["trait"], 18, Color(0.6, 1.0, 0.65), 380))
	if who.maps_survived > 0:
		v.add_child(Ui.label("Bosses survived: %d" % who.maps_survived, 18, Color(0.8, 0.7, 1.0)))
	gear_line(v, "Weapon", who.weapon, "Bare fists")
	gear_line(v, "Armor", who.armor, "None")
	for i: int in range(who.ability_slots):
		gear_line(v, "Ability %d (bound for good)" % (i + 1), who.abilities[i] if i < who.abilities.size() else {}, "Empty slot")
	if run.party.size() > 1:
		var key: String = "dismiss" + who.id
		v.add_child(Ui.button("Click again to leave them" if sure == key else "Leave behind", confirm.bind(key, func() -> void: run.dismiss(who)), 18, Color(0.42, 0.22, 0.22)))


func draw_bag() -> void:
	var v: VBoxContainer = Ui.column(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v)
	var h: HBoxContainer = Ui.line(8)
	v.add_child(h)
	h.add_child(Ui.button("Bag", redo.bind(func() -> void: crafting = false), 20, Color(0.27, 0.3, 0.38) if crafting else Color(0.3, 0.45, 0.55)))
	h.add_child(Ui.button("Craft", redo.bind(func() -> void: crafting = true), 20, Color(0.3, 0.45, 0.55) if crafting else Color(0.27, 0.3, 0.38)))
	var l: Label = Ui.label("Scrap %d   Keys %d" % [run.scrap, run.keys], 20, Color(1.0, 0.9, 0.5))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(Ui.button("Done", closed.emit, 22, Color(0.65, 0.3, 0.2)))
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list: VBoxContainer = Ui.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	if crafting:
		for r: Array in Db.RECIPES:
			var b: Button = Ui.button("%d scrap" % r[2], redo.bind(run.craft.bind(r)), 18)
			b.disabled = run.scrap < r[2]
			item_line(list, Db.item(r[1], r[0]), [b])
		return
	if run.bag.is_empty():
		list.add_child(Ui.label("The bag is empty.", 20))
	for i: int in range(run.bag.size()):
		var it: Dictionary = run.bag[i]
		var buttons: Array = []
		if it["kind"] == "use":
			if int(it["spec"]["heal"]) > 0:
				var b: Button = Ui.button("Use", redo.bind(run.heal_with.bind(who, it)), 18, Color(0.25, 0.45, 0.35))
				b.disabled = who.hp >= who.max_hp
				buttons.append(b)
		elif it["kind"] == "ability":
			var key: String = "bind%d" % i
			var b: Button = Ui.button("Sure?" if sure == key else "Bind", confirm.bind(key, run.equip.bind(who, it)), 18, Color(0.4, 0.3, 0.58))
			b.disabled = not run.can_equip(who, it)
			buttons.append(b)
		else:
			var b: Button = Ui.button("Equip", redo.bind(run.equip.bind(who, it)), 18, Color(0.3, 0.4, 0.55))
			b.disabled = not run.can_equip(who, it)
			buttons.append(b)
		buttons.append(Ui.button("+%d scrap" % Db.SALVAGE[it["rarity"]], redo.bind(run.salvage.bind(it)), 18))
		item_line(list, it, buttons)


func item_line(list: VBoxContainer, it: Dictionary, buttons: Array) -> void:
	var p: PanelContainer = Ui.panel(Color(0.19, 0.2, 0.25), 8)
	list.add_child(p)
	var h: HBoxContainer = Ui.line(6)
	p.add_child(h)
	var t: VBoxContainer = Ui.column(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Ui.label("%s (%s)" % [it["name"], it["kind"] if it["kind"] != "use" else "item"], 20, Db.RARITY_COLOR[it["rarity"]]))
	t.add_child(Ui.label(it["desc"], 17, Color(0.8, 0.82, 0.86), 220))
	for b: Button in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
