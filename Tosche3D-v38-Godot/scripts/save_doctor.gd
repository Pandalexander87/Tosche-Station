# Save doctor (from Codex's js/save-doctor.js): inspects the save file without
# changing it, before loading can quietly fix bad values. Returns a list of
# {level: "error"|"warning"|"info", path: "section.key", message}.
# "$" means the whole file. A clean save has only the size finding.
extends RefCounted

const KNOWN := {
	"progress": ["cleared", "mode", "wins"],
	"mode_cleared": [], "hero_xp": [], "trials": [], "palettes": [], "history": ["rows"], "inbox": ["items"], "camp": ["last_collect"], "season": ["progress"], "guild": ["state"],
}


static func _count(findings: Array, path: String, value) -> void:
	if not value is int or value < 0:
		findings.append({"level": "error", "path": path, "message": "This count must be zero or a positive whole number."})


static func check_file(path: String, game: Node) -> Array:
	if not FileAccess.file_exists(path):
		return [{"level": "info", "path": "$", "message": "There's no save file yet."}]
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return [{"level": "error", "path": "$", "message": "The save file can't be read."}]
	var findings := check(cfg, game)
	var size := FileAccess.get_file_as_bytes(path).size()
	findings.append({"level": "info", "path": "$", "message": "The save file is %d bytes." % size})
	return findings


static func check(cfg: ConfigFile, game: Node) -> Array:
	var findings: Array = []
	var heroes: Array = game.hero_ids()
	for section in cfg.get_sections():
		if not KNOWN.has(section):
			findings.append({"level": "info", "path": section, "message": "Unknown section \"%s\"." % section})
			continue
		for key in cfg.get_section_keys(section):
			var path := "%s.%s" % [section, key]
			var value = cfg.get_value(section, key)
			match section:
				"progress":
					if key == "mode":
						if not game.modes.any(func(m): return m.id == str(value)):
							findings.append({"level": "error", "path": path, "message": "Unknown difficulty mode \"%s\"." % str(value)})
					elif key in ["cleared", "wins"]:
						_count(findings, path, value)
						if key == "cleared" and value is int and value > game.stages.size():
							findings.append({"level": "error", "path": path, "message": "More stages cleared than there are stages."})
					else:
						findings.append({"level": "info", "path": path, "message": "Unknown field \"%s\"." % key})
				"mode_cleared":
					_count(findings, path, value)
					if not game.modes.any(func(m): return m.id == key):
						findings.append({"level": "info", "path": path, "message": "Unknown difficulty mode \"%s\"." % key})
				"hero_xp", "palettes":
					if not key in heroes:
						findings.append({"level": "info", "path": path, "message": "Unknown hero \"%s\"." % key})
					elif section == "hero_xp":
						_count(findings, path, value)
					elif not game.palettes.any(func(p): return p.hero == key and p.id == str(value)):
						findings.append({"level": "error", "path": path, "message": "Palette \"%s\" isn't one of this hero's." % str(value)})
				"trials":
					var bits: PackedStringArray = key.rsplit("_", true, 1)
					if bits.size() != 2 or not bits[1].is_valid_int() or game.trial(bits[0], int(bits[1])).is_empty():
						findings.append({"level": "info", "path": path, "message": "Unknown hero trial \"%s\"." % key})
					elif not str(value) in ["won", "claimed"]:
						findings.append({"level": "error", "path": path, "message": "A trial must be \"won\" or \"claimed\"."})
				"inbox":
					if key != "items" or not value is Array:
						findings.append({"level": "error", "path": path, "message": "The inbox must be a list of items."})
					else:
						var Inbox = load("res://scripts/inbox.gd")
						for i in value.size():
							if not Inbox.valid(value[i]):
								findings.append({"level": "error", "path": "%s[%d]" % [path, i], "message": "This inbox item is incomplete."})
				"camp":
					if key != "last_collect":
						findings.append({"level": "info", "path": path, "message": "Unknown field \"%s\"." % key})
					else:
						_count(findings, path, value)
				"season":
					if key != "progress" or not value is Dictionary:
						findings.append({"level": "error", "path": path, "message": "Season progress must be a record."})
					elif not value.is_empty():
						for f in ["season", "xp"]:
							_count(findings, "%s.%s" % [path, f], value.get(f))
						if not value.get("claimed") is Array:
							findings.append({"level": "error", "path": path + ".claimed", "message": "Claimed tiers must be a list."})
				"guild":
					if key != "state" or not value is Dictionary:
						findings.append({"level": "error", "path": path, "message": "Guild progress must be a record."})
					elif not value.is_empty():
						for f in ["day", "total"]:
							_count(findings, "%s.%s" % [path, f], value.get(f))
				"history":
					if key != "rows":
						findings.append({"level": "info", "path": path, "message": "Unknown field \"%s\"." % key})
					elif not value is Array:
						findings.append({"level": "error", "path": path, "message": "History must be a list of days."})
					else:
						for i in value.size():
							if not value[i] is Dictionary or not value[i].get("day") is String:
								findings.append({"level": "error", "path": "%s[%d]" % [path, i], "message": "Each history row needs a day."})
	return findings
