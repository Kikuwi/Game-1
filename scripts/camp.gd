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
## What the right side lists: all, weapon, armor, ability, use or craft.
var tab: String = "all"
var sure: String = ""
var cols: HBoxContainer


func setup(r: Run, start: Unit, first_tab: String) -> void:
	run = r
	who = run.party[0] if start == null else start
	tab = first_tab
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


## One slot of the character: what is in it, and buttons that change it.
func gear_line(v: VBoxContainer, title: String, kind: String, it: Dictionary, empty: String) -> void:
	var p: PanelContainer = Ui.panel(Color(0.19, 0.2, 0.25), 7)
	v.add_child(p)
	var h: HBoxContainer = Ui.line(6)
	p.add_child(h)
	var t: VBoxContainer = Ui.column(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Ui.label(title, 15, Color(0.65, 0.68, 0.75)))
	t.add_child(Ui.label(empty if it.is_empty() else it["name"], 20, Color(0.55, 0.57, 0.62) if it.is_empty() else Db.RARITY_COLOR[it["rarity"]]))
	if not it.is_empty():
		t.add_child(Ui.label(it["desc"], 16, Color(0.8, 0.82, 0.86), 200))
	if kind == "ability" and not it.is_empty():
		return
	var c: VBoxContainer = Ui.column(4)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	c.add_child(Ui.button("Choose" if it.is_empty() else "Change", redo.bind(func() -> void: tab = kind), 16, Color(0.3, 0.4, 0.55)))
	if not it.is_empty():
		c.add_child(Ui.button("Take off", redo.bind(func() -> void: run.unequip(who, kind)), 16))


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
	gear_line(v, "Weapon", "weapon", who.weapon, "Bare fists")
	gear_line(v, "Armor", "armor", who.armor, "None")
	for i: int in range(who.ability_slots):
		gear_line(v, "Ability %d (stays for good)" % (i + 1), "ability", who.abilities[i] if i < who.abilities.size() else {}, "Empty slot")
	if run.party.size() > 1:
		var key: String = "dismiss" + who.id
		v.add_child(Ui.button("Click again to leave them" if sure == key else "Leave behind", confirm.bind(key, func() -> void: run.dismiss(who)), 18, Color(0.42, 0.22, 0.22)))


func draw_bag() -> void:
	var v: VBoxContainer = Ui.column(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v)
	var h: HBoxContainer = Ui.line(8)
	v.add_child(h)
	var l: Label = Ui.label("Scrap %d   Keys %d" % [run.scrap, run.keys], 22, Color(1.0, 0.9, 0.5))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(Ui.button("Done", closed.emit, 22, Color(0.65, 0.3, 0.2)))
	var tabs: HBoxContainer = Ui.line(5)
	v.add_child(tabs)
	for t: Array in [["all", "All"], ["weapon", "Weapons"], ["armor", "Armor"], ["ability", "Abilities"], ["use", "Items"], ["craft", "Craft"]]:
		var id: String = t[0]
		tabs.add_child(Ui.button(t[1], redo.bind(func() -> void: tab = id), 17, Color(0.3, 0.45, 0.55) if tab == id else Color(0.24, 0.27, 0.34)))
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list: VBoxContainer = Ui.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	if tab == "craft":
		for r: Array in Db.RECIPES:
			var b: Button = Ui.button("%d scrap" % r[2], redo.bind(run.craft.bind(r)), 18, Color(0.25, 0.45, 0.35))
			b.disabled = run.scrap < r[2]
			item_line(list, Db.item(r[1], r[0]), 1, [b])
		return
	# What this character can use comes first. Equal things share a line.
	var can: Array = []
	var cannot: Array = []
	for it: Dictionary in run.bag:
		if (tab != "all" and it["kind"] != tab) or can.has(it) or cannot.has(it):
			continue
		if it["kind"] == "use" or run.can_equip(who, it):
			can.append(it)
		else:
			cannot.append(it)
	if can.is_empty() and cannot.is_empty():
		list.add_child(Ui.label("Nothing here. Win fights, open caches or craft.", 20, Color(0.8, 0.82, 0.86), 380))
	for it: Dictionary in can + cannot:
		item_line(list, it, run.bag.count(it), item_buttons(it))


func item_buttons(it: Dictionary) -> Array:
	var buttons: Array = []
	if it["kind"] == "use":
		if int(it["spec"]["heal"]) > 0:
			var b: Button = Ui.button("Heal", redo.bind(run.heal_with.bind(who, it)), 18, Color(0.25, 0.45, 0.35))
			b.disabled = who.hp >= who.max_hp
			buttons.append(b)
	elif it["kind"] == "ability":
		var key: String = "bind" + str(it["id"])
		var b: Button = Ui.button("Sure?" if sure == key else "Bind", confirm.bind(key, run.equip.bind(who, it)), 18, Color(0.4, 0.3, 0.58))
		b.disabled = not run.can_equip(who, it)
		buttons.append(b)
	else:
		var b: Button = Ui.button("Equip", redo.bind(run.equip.bind(who, it)), 18, Color(0.3, 0.4, 0.55))
		b.disabled = not run.can_equip(who, it)
		buttons.append(b)
	buttons.append(Ui.button("+%d scrap" % Db.SALVAGE[it["rarity"]], redo.bind(run.salvage.bind(it)), 18))
	return buttons


## How a weapon or armor compares with what the character has on.
func compare(it: Dictionary) -> String:
	var now: Dictionary = who.weapon if it["kind"] == "weapon" else who.armor
	var stat: String = "dmg" if it["kind"] == "weapon" else "armor"
	var had: int = 0
	var speed: int = 0
	if not now.is_empty():
		had = now[stat]
		speed = now["spd"]
	elif stat == "dmg":
		had = who.weapon_spec()["dmg"]
	return "Against current: %+d %s, %+d speed" % [int(it[stat]) - had, "damage" if stat == "dmg" else "armor", int(it["spd"]) - speed]


func item_line(list: VBoxContainer, it: Dictionary, count: int, buttons: Array) -> void:
	var p: PanelContainer = Ui.panel(Color(0.19, 0.2, 0.25), 8)
	list.add_child(p)
	var h: HBoxContainer = Ui.line(6)
	p.add_child(h)
	var t: VBoxContainer = Ui.column(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Ui.label("%s%s" % [it["name"], " x%d" % count if count > 1 else ""], 20, Db.RARITY_COLOR[it["rarity"]]))
	t.add_child(Ui.label(it["desc"], 17, Color(0.8, 0.82, 0.86), 220))
	if it["kind"] == "weapon" or it["kind"] == "armor":
		if run.can_equip(who, it):
			t.add_child(Ui.label(compare(it), 16, Color(0.6, 1.0, 0.65), 220))
		else:
			t.add_child(Ui.label("A %s can't use this" % Db.ARCHETYPES[who.archetype]["name"], 16, Color(1.0, 0.5, 0.45), 220))
	for b: Button in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
