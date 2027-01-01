extends PanelContainer
## Squad, formation, bag and crafting between fights.

signal closed

const Ui = preload("res://scripts/ui.gd")
const Known = preload("res://scripts/known.gd")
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
## Scroll positions of the sheet and the bag, so that a click does not jump to the top.
var scrolls: Dictionary = {}


func setup(r: Run, start: Unit, first_tab: String) -> void:
	run = r
	who = run.party[0] if start == null else start
	tab = first_tab
	add_theme_stylebox_override("panel", Ui.box(Color(Ui.INK, 1.0), 18, Color.TRANSPARENT, 0))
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
	for k: String in scrolls:
		scrolls[k] = [scrolls[k][0], scrolls[k][0].scroll_vertical, scrolls[k][2]]
	Ui.clear(cols)
	draw_squad()
	draw_sheet()
	draw_bag()


## A scrolling column that stays where it was while it shows the same thing.
func scroller(key: String, what: String) -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var back: int = scrolls[key][1] if scrolls.has(key) and scrolls[key][2] == what else 0
	scrolls[key] = [sc, back, what]
	if back > 0:
		get_tree().process_frame.connect(func() -> void:
			if is_instance_valid(sc):
				sc.scroll_vertical = back, CONNECT_ONE_SHOT)
	return sc


func draw_squad() -> void:
	var v: VBoxContainer = Ui.column(6)
	v.custom_minimum_size.x = 290
	cols.add_child(v)
	v.add_child(Ui.title("Squad %d/%d" % [run.party.size(), Run.MAX_PARTY], Ui.HEAD))
	for u: Unit in run.party:
		var b: Button = Ui.button("", redo.bind(func() -> void: who = u), Ui.BODY, Ui.CARD)
		if u == who:
			Ui.paint(b, Ui.RAISED, Ui.GOLD)
		b.custom_minimum_size.y = 46
		var h: HBoxContainer = Ui.line(9)
		h.add_child(Ui.portrait(u.archetype, u.color, 30))
		var t: VBoxContainer = Ui.column(1)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(t)
		var top: HBoxContainer = Ui.line(6)
		t.add_child(top)
		top.add_child(Ui.short_line(u.name))
		top.add_child(Ui.label("%d/%d" % [u.hp, u.max_hp], Ui.SMALL, Ui.health_color(u.hp, u.max_hp)))
		t.add_child(Ui.meter(u.hp, u.max_hp, 7, Ui.health_color(u.hp, u.max_hp)))
		Ui.fill(b, h, 6)
		v.add_child(b)
	v.add_child(Ui.gap())
	v.add_child(Ui.title("Formation", Ui.LEAD))
	v.add_child(Ui.label("Click a slot to place %s." % Ui.short_name(who.name), Ui.SMALL, Ui.ASH))
	var h: HBoxContainer = Ui.line(6)
	v.add_child(h)
	for group: Array in [["Back line", 2, 3, 4], ["Front line", 0, 1]]:
		var c: VBoxContainer = Ui.column(4)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
		c.add_child(Ui.label(group[0], Ui.SMALL, Ui.ASH))
		for cell: int in group.slice(1):
			var u: Unit = Battle.unit_at(run.party, cell)
			var b: Button = Ui.button("Empty" if u == null else Ui.short_name(u.name), redo.bind(func() -> void: Battle.place(run.party, who, cell)), Ui.BODY, Ui.CARD if u == null else Ui.RAISED)
			if u == null:
				b.add_theme_color_override("font_color", Ui.DIM)
			elif u == who:
				Ui.paint(b, Ui.RAISED, Ui.GOLD)
			b.custom_minimum_size.y = 38
			b.clip_text = true
			c.add_child(b)
	var deployed: int = run.party.filter(func(u: Unit) -> bool: return u.slot >= 0).size()
	var bench: Button = Ui.button("Send to bench", redo.bind(func() -> void: who.slot = -1))
	bench.disabled = who.slot < 0 or deployed < 2
	bench.tooltip_text = "Keeps them out of the next fight."
	v.add_child(bench)


## One slot of the character: what is in it, and buttons that change it.
func gear_line(v: VBoxContainer, title: String, kind: String, it: Dictionary, empty: String) -> void:
	var p: PanelContainer = Ui.panel(Ui.CARD, 9)
	v.add_child(p)
	var h: HBoxContainer = Ui.line(10)
	p.add_child(h)
	h.add_child(Ui.icon(Ui.KIND_ICON[kind], 20, Ui.DIM if it.is_empty() else Ui.KIND_COLOR[kind]))
	var t: VBoxContainer = Ui.column(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Ui.label(title, Ui.SMALL, Ui.ASH))
	t.add_child(Ui.label(empty if it.is_empty() else it["name"], 17, Ui.DIM if it.is_empty() else Db.RARITY_COLOR[it["rarity"]]))
	if not it.is_empty():
		t.add_child(Ui.label(it["desc"], Ui.SMALL, Ui.ASH, 190))
	var c: VBoxContainer = Ui.column(4)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	c.add_child(Ui.button("Choose" if it.is_empty() else "Change", redo.bind(func() -> void: tab = kind), 15))
	if not it.is_empty():
		c.add_child(Ui.button("Take off", redo.bind(func() -> void: run.unequip(who, kind)), 15, Ui.CARD))


func draw_sheet() -> void:
	var sc: ScrollContainer = scroller("sheet", who.id)
	sc.custom_minimum_size.x = 390
	cols.add_child(sc)
	var v: VBoxContainer = Ui.column(6)
	v.custom_minimum_size.x = 372
	sc.add_child(v)
	var kind: Dictionary = Db.ARCHETYPES[who.archetype]
	var top: HBoxContainer = Ui.line(12)
	v.add_child(top)
	top.add_child(Ui.portrait(who.archetype, who.color, 56))
	var names: VBoxContainer = Ui.column(0)
	top.add_child(names)
	names.add_child(Ui.title(who.name, 26))
	names.add_child(Ui.label(kind["name"] + ", " + who.subclass + (", takes 2 slots" if who.size == 2 else ""), Ui.BODY, Ui.GOLD))
	var stats: HBoxContainer = Ui.line(20)
	v.add_child(stats)
	stats.add_child(Ui.stat("health", "%d/%d" % [who.hp, who.max_hp], Ui.MOSS, "Health", Ui.LEAD))
	stats.add_child(Ui.stat("speed", str(who.speed()), Ui.GOLD, "Speed. Faster characters act first.", Ui.LEAD))
	stats.add_child(Ui.stat("armor", str(who.armor_value()), Ui.STEEL, "Armor. Taken off every hit.", Ui.LEAD))
	if who.maps_survived > 0:
		stats.add_child(Ui.stat("boss", str(who.maps_survived), Ui.VIOLET, "Bosses survived", Ui.LEAD))
	v.add_child(Ui.label(who.desc, Ui.SMALL, Ui.ASH, 372))
	v.add_child(Ui.label(kind["trait"], Ui.BODY, Ui.BONE, 372))
	v.add_child(Ui.label("Can use: " + str(kind["gear"]).to_lower() + ".", Ui.SMALL, Ui.ASH, 372))
	gear_line(v, "Weapon", "weapon", who.weapon, "Bare fists")
	gear_line(v, "Armor", "armor", who.armor, "None")
	for a: Dictionary in who.abilities:
		Ui.fact(v, "ability", a["name"], a["desc"], Ui.VIOLET, 372)
	for id: String in who.passives:
		Ui.fact(v, "survivor", Db.PASSIVES[id]["name"] + " (passive)", Db.PASSIVES[id]["desc"], Ui.MOSS, 372)
	if who.passives.size() < Db.MAX_PASSIVES:
		v.add_child(Ui.label("Room for %d more passives. Trials teach them." % (Db.MAX_PASSIVES - who.passives.size()), Ui.SMALL, Ui.DIM))
	if Db.CRAFTERS.has(who.id):
		Ui.fact(v, "scrap", "Crafter", Db.CRAFTERS[who.id]["trade"] + ". Also repairs them.", Ui.GOLD, 372)
	if run.party.size() > 1:
		var key: String = "dismiss" + who.id
		v.add_child(Ui.button("Click again to leave them for good" if sure == key else "Leave behind (saves 1 ration per room)", confirm.bind(key, func() -> void: run.dismiss(who)), 15, Ui.EMBER if sure == key else Color(0.2, 0.11, 0.11)))


func draw_bag() -> void:
	var v: VBoxContainer = Ui.column(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v)
	var h: HBoxContainer = Ui.line(18)
	v.add_child(h)
	h.add_child(Ui.title("Craft" if tab == "craft" else "Bag", Ui.HEAD))
	h.add_child(Ui.stat("scrap", str(run.scrap), Ui.GOLD, "Scrap. Pays for crafting and trades.", Ui.LEAD))
	h.add_child(Ui.stat("key", str(run.keys), Ui.GOLD, "Keys. Open locked chests.", Ui.LEAD))
	h.add_child(Ui.stat("token", str(run.tokens), Ui.VIOLET, "Ability tokens. Every ability in a fight costs one.", Ui.LEAD))
	h.add_child(Ui.gap())
	var done: Button = Ui.primary("Done", closed.emit)
	done.tooltip_text = "Esc"
	h.add_child(done)
	var tabs: HBoxContainer = Ui.line(4)
	v.add_child(tabs)
	for t: Array in [["all", "All"], ["weapon", "Weapons"], ["armor", "Armor"], ["use", "Items"], ["craft", "Craft"]]:
		var id: String = t[0]
		var b: Button = Ui.button(t[1], redo.bind(func() -> void: tab = id), 15, Ui.CARD)
		if tab == id:
			Ui.paint(b, Ui.RAISED, Ui.GOLD)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for s: String in ["normal", "hover", "pressed"]:
			var style: StyleBox = b.get_theme_stylebox(s)
			style.content_margin_left = 6
			style.content_margin_right = 6
		tabs.add_child(b)
	var sc: ScrollContainer = scroller("bag", tab)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list: VBoxContainer = Ui.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	if tab == "craft":
		draw_craft(list)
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
		list.add_child(Ui.label("Nothing here. Win fights, open caches or craft.", Ui.BODY, Ui.ASH, 380))
	for it: Dictionary in can + cannot:
		item_line(list, it, run.bag.count(it), item_buttons(it))


## What the crafters in the squad can make, one after the other.
func draw_craft(list: VBoxContainer) -> void:
	if run.crafters().is_empty():
		list.add_child(Ui.label("Nobody in the squad can craft. Edmund Crane, Silas Groom and Mara Voss know how.", Ui.BODY, Ui.ASH, 380))
	for u: Unit in run.crafters():
		list.add_child(Ui.label("%s, %s: %s" % [u.name, u.subclass, str(Db.CRAFTERS[u.id]["trade"]).to_lower()], Ui.BODY, Ui.GOLD, 380))
		for it: Dictionary in run.recipes_of(u):
			var b: Button = Ui.button("%d scrap" % Db.cost(it), redo.bind(run.craft.bind(it)))
			b.disabled = run.scrap < Db.cost(it)
			b.tooltip_text = "You have %d of %d scrap" % [run.scrap, Db.cost(it)] if b.disabled else "Make this"
			item_line(list, it, 1, [b])
	for id: String in run.recipes:
		if run.crafter_for(id) == null:
			var b: Button = Ui.button("Needs a " + Db.maker(id), func() -> void: pass, 15)
			b.disabled = true
			item_line(list, Db.item(Db.kind_of(id), id), 1, [b])
	list.add_child(Ui.label("Blueprints from caches teach more. So does breaking down something a crafter could make.", Ui.SMALL, Ui.ASH, 380))


func item_buttons(it: Dictionary) -> Array:
	var buttons: Array = []
	if it["kind"] == "use":
		if int(it["spec"]["heal"]) > 0:
			var b: Button = Ui.button("Heal", redo.bind(run.heal_with.bind(who, it)), 15, Ui.MOSS.darkened(0.62))
			b.disabled = who.hp >= who.max_hp
			b.tooltip_text = "%s is at full health" % who.name if b.disabled else "Use on " + who.name
			buttons.append(b)
	elif it.get("broken", false):
		var cost: int = Run.repair_cost(it)
		var b: Button = Ui.button("Repair (%d)" % cost, redo.bind(run.repair.bind(it)), 15, Ui.GOLD.darkened(0.65))
		b.disabled = run.crafter_for(it["id"]) == null or run.scrap < cost
		b.tooltip_text = "Needs a %s in the squad" % Db.maker(it["id"]) if run.crafter_for(it["id"]) == null else "Costs %d scrap" % cost
		buttons.append(b)
	else:
		var b: Button = Ui.button("Equip", redo.bind(run.equip.bind(who, it)), 15, Ui.STEEL.darkened(0.6))
		b.disabled = not run.can_equip(who, it)
		buttons.append(b)
	# Salvaging can't be undone, so anything better than common asks first.
	var gain: int = Db.SALVAGE[it["rarity"]]
	var salvage_key: String = "salvage" + str(it["name"])
	var asks: bool = int(it["rarity"]) > 0
	var s: Button = Ui.button("Sure?" if sure == salvage_key else "+%d scrap" % gain, confirm.bind(salvage_key, run.salvage.bind(it)) if asks else redo.bind(run.salvage.bind(it)), 15, Ui.EMBER if sure == salvage_key else Ui.CARD)
	s.tooltip_text = "Break it down for %d scrap%s" % [gain, " and learn how to make it" if run.teaches(it) else ""]
	buttons.append(s)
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
	var p: PanelContainer = Ui.panel(Ui.CARD, 10)
	list.add_child(p)
	var h: HBoxContainer = Ui.line(10)
	p.add_child(h)
	h.add_child(Ui.icon(Ui.KIND_ICON[it["kind"]], 22, Ui.KIND_COLOR[it["kind"]]))
	var t: VBoxContainer = Ui.column(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Ui.label("%s%s" % [it["name"], "  x%d" % count if count > 1 else ""], 17, Db.RARITY_COLOR[it["rarity"]]))
	var broken: bool = it.get("broken", false)
	var known: bool = Known.has(it) or (run.bag.has(it) and not broken)
	t.add_child(Ui.tag_chips(Db.tags(it)))
	t.add_child(Ui.label(it["desc"] if known else "Undiscovered. %s it to find out what it does." % ("Repair" if broken else "Make"), Ui.SMALL, Ui.ASH, 200))
	if it["kind"] == "weapon" or it["kind"] == "armor":
		if run.fits(who, it):
			t.add_child(Ui.label(compare(it) if known else "%s can use this" % Ui.short_name(who.name), Ui.SMALL, Ui.MOSS, 200))
		else:
			t.add_child(Ui.label("A %s can't use this" % Db.ARCHETYPES[who.archetype]["name"], Ui.SMALL, Ui.BLOOD, 200))
	for b: Button in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
