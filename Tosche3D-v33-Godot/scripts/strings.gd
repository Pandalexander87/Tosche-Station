# UI text table (from Codex's js/strings.js and data/strings.en.json, now
# data/strings.csv). t("battle.turn", {"name": "Scout"}) fills {name}.
# A missing or blank key shows the key itself, so gaps are easy to spot.
extends RefCounted

static var table := {}


# Read without trimming, because some entries start or end with a space.
static func load_table(path := "res://data/strings.csv") -> Dictionary:
	var out := {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	file.get_csv_line()   # header: key,text
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() >= 2 and line[0].strip_edges() != "":
			out[line[0].strip_edges()] = line[1].replace("\\n", "\n")
	return out


static func use(new_table: Dictionary) -> void:
	table = new_table


static func _value(tbl: Dictionary, key: String) -> String:
	var v = tbl.get(key)
	return v if v is String and v.strip_edges() != "" else ""


static func t(key: String, vars := {}) -> String:
	if table.is_empty():
		table = load_table()
	var text := _value(table, key)
	if text == "":
		return key
	# Unknown {placeholders} stay visible.
	for name in vars:
		text = text.replace("{%s}" % name, str(vars[name]))
	return text


# Keys that are missing or blank, in the order asked.
static func missing_keys(tbl: Dictionary, keys: Array) -> Array:
	return keys.filter(func(k): return _value(tbl, k) == "")
