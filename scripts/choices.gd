extends RefCounted

static func test(s, key):
	if key.begins_with("!"):
		return not test(s,key.substr(1))
	match key:
		"clear": return s.truth >= 3
		"ally": return s.vera >= 2
		"friend": return s.lev >= 2
		"proof": return s.truth >= 3 and s.flags.has("cut") and (s.vera >= 2 or s.lev >= 2)
	return key in s.flags

static func apply(s, effects):
	for tag in effects.split(",",false):
		match tag:
			"V": s.vera += 1
			"L": s.lev += 1
			"T": s.truth += 1
			"-": s.truth -= 1
			_: s.flags[tag] = true
