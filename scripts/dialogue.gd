extends RefCounted
const Decisions = preload("choices.gd")
var lines = []
var jump = {}
var state = {}
var options = []
var cue = ""
var event = ""

const ROUTES = ["Подо льдом","Одиннадцать свидетелей","Снаружи","Обратная связь"]
const KEYS = ["ice","air","zero","truth"]
var ids = []
var locations = {}
var chapter = 0

func _init():
	load_book(1)

func load_book(number):
	if chapter == number: return
	chapter = int(number)
	lines.clear()
	ids.clear()
	locations.clear()
	jump.clear()
	var path = "res://story/%02d.story" % chapter
	for raw in FileAccess.get_file_as_string(path).split("\n",false):
		var line = raw.strip_edges()
		if line.begins_with(":"):
			jump[line.substr(1)] = lines.size()
		elif line:
			var parts = line.split("\t",true,1)
			assert(parts.size()==2 and not locations.has(parts[0]),line)
			locations[parts[0]] = lines.size()
			ids.append(parts[0])
			lines.append(parts[1])
	var end = "%02d.end" % chapter
	locations[end] = lines.size()
	ids.append(end)

func snapshot():
	var data = state.duplicate()
	data.erase("pc")
	data.at = ids[int(state.pc)]
	data.version = 2
	return data

func normalize_ids():
	for k in ["objects","seen","digits"]:
		if state.has(k): state[k] = state[k].map(func(id): return int(id))
	for k in ["scene","face","item"]:
		if state.has(k): state[k] = int(state[k])

func follow(first, repeat=false):
	if not first.get("ending","") in ROUTES: return false
	var origin = first.ending
	if first.has("flags"):
		state = first.duplicate(true)
		normalize_ids()
	else:
		# A 1.0 profile may remember an ending after its last slot was replaced.
		start(false)
		state.notes = ["Из старого профиля известен только исход «"+origin+"». Подробности решений не сохранились."]
		state.log.clear()
		state.flags.fragment = true
	load_book(2)
	state.erase("at")
	state.chapter = 2
	state.origin = origin
	state.flags[KEYS[ROUTES.find(origin)]] = true
	if repeat: state.flags.again = true
	state.ending = ""
	state.pc = 0
	state.mute = false
	state.log.append("II    /    Знакомые незнакомцы    ·    "+origin)
	advance()
	return true

func start(replay):
	load_book(1)
	state = {"chapter":1,"pc":0,"scene":0,"time":"","face":-1,"item":-1,"flags":{},"notes":[],"sms":[],"log":[],"seen":[],"objects":[],"vera":0,"lev":0,"truth":0,"mute":false,"ending":"","line":"","speaker":"","question":false,"date":""}
	if replay: state.flags.replay = true
	advance()

func parse(line):
	if line.begins_with("~"):
		var t = line.split(" ",false,1)
		return t[1] if Decisions.test(state,t[0].substr(1)) else ""
	return line

func restore(data):
	var ch = int(data.get("chapter",1))
	if not ch in [1,2]: return false
	var previous = chapter
	load_book(ch)
	if data.has("at"):
		if not data.at in locations:
			load_book(previous)
			return false
		data.pc = locations[data.at]
	if not data.has("pc") or data.pc<0 or data.pc>=ids.size():
		load_book(previous)
		return false
	state = data
	normalize_ids()
	state.chapter = ch
	cue = ""
	event = ""
	options.clear()
	if state.question: build_options()
	return true

func build_options():
	options.clear()
	var i = int(state.pc)
	while i < lines.size() and lines[i].begins_with("?"):
		var opt = lines[i].substr(1).split("|")
		if opt.size() < 4 or Decisions.test(state,opt[3]):
			options.append(opt)
		i += 1

func choose(i):
	var opt = options[i]
	Decisions.apply(state,opt[1])
	state.log.append("›  " + opt[0])
	state.pc = jump[opt[2]]
	advance()

func advance():
	var s = state
	event = ""
	cue = ""
	options.clear()
	s.question = false
	while s.pc < lines.size():
		var line = parse(lines[int(s.pc)])
		s.pc += 1
		if not line: continue
		var arg = line.substr(1)
		match line[0]:
			"@":
				var loc = arg.split(" ")
				s.scene = int(loc[0])
				s.time = loc[1]
				s.face = -1
				s.item = -1
				if s.scene not in s.seen: s.seen.append(s.scene)
			"%": s.face = int(arg)
			"^":
				s.item = int(arg)
				if s.item >= 0 and s.item not in s.objects: s.objects.append(s.item)
			">": s.pc = jump[arg]
			"+": Decisions.apply(s,arg)
			"#":
				s.notes.append(arg)
				event = "Запись в дневнике"
			"$":
				s.sms.append(s.time+"   /   "+arg)
				event = "Новое сообщение"
				cue = "buzz"
			"!":
				if arg in ["silent","sound"]: s.mute = arg == "silent"
				else: cue = arg
			"?":
				s.pc -= 1
				s.question = true
				build_options()
				return
			"*":
				s.ending = arg
				return
			_:
				var p = line.split("|",true,1)
				s.speaker = p[0] if p.size()>1 else ""
				s.line = p[p.size()-1]
				s.log.append(line.replace("|","   ·   "))
				return
	push_error("Сценарий оборван")
