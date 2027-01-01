extends RefCounted
## What the player has found out about items. It is kept on this computer, from run to run.

const PATH: String = "user://known.json"
const START: Array = ["heal", "grenade", "key"]

static var ids: Dictionary = {}
static var loaded: bool = false
## Tests switch this on, so that they do not touch the player's discoveries.
static var muted: bool = false


static func read() -> void:
	if loaded:
		return
	loaded = true
	for id: String in START:
		ids[id] = true
	if not muted and FileAccess.file_exists(PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if saved is Array:
			for id: Variant in saved:
				ids[str(id)] = true


static func has(it: Dictionary) -> bool:
	read()
	return it["kind"] in ["trial", "blueprint"] or ids.has(it["id"])


static func learn(it: Dictionary) -> void:
	read()
	if it.is_empty() or ids.has(it["id"]):
		return
	ids[it["id"]] = true
	save()


static func save() -> void:
	if muted:
		return
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(ids.keys()))


static func found() -> int:
	read()
	return ids.size() - START.size()


static func forget() -> void:
	ids = {}
	for id: String in START:
		ids[id] = true
	loaded = true
	save()
