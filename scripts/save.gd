extends RefCounted

var folder = "user://"

func write(slot, data):
	var path = folder + slot + ".json"
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK

func read(slot):
	var path = folder + slot + ".json"
	if FileAccess.file_exists(path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			return data
	return {}

func migrate():
	var old_ids = FileAccess.get_file_as_string("res://story/legacy.story").split("\n",false)
	for slot in ["auto","save0","save1","save2"]:
		var data = read(slot)
		if data.has("at") or not data.has("pc"): continue
		var idx = int(data.pc)
		if idx<0 or idx>=old_ids.size(): continue
		if not read(slot+".v1") and not write(slot+".v1",data): continue
		data.at = old_ids[idx]
		data.chapter = 1
		data.version = 2
		data.erase("pc")
		write(slot,data)
