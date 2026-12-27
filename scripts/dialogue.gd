extends RefCounted
const Decisions = preload("choices.gd")
var lines = []
var jump = {}
var state = {}
var options = []
var cue = ""
var event = ""

func _init(path="res://story/01.story"):
	for raw in FileAccess.get_file_as_string(path).split("\n",false):
		var line = raw.strip_edges()
		if line.begins_with(":"):
			jump[line.substr(1)] = lines.size()
		elif line:
			lines.append(line)

func start(replay):
	state = {"pc":0,"scene":0,"time":"","face":-1,"item":-1,"flags":{},"notes":[],"sms":[],"log":[],"seen":[],"objects":[],"vera":0,"lev":0,"truth":0,"mute":false,"ending":"","line":"","speaker":"","question":false,"date":""}
	if replay: state.flags.replay = true
	advance()

func parse(line):
	if line.begins_with("~"):
		var t = line.split(" ",false,1)
		return t[1] if Decisions.test(state,t[0].substr(1)) else ""
	return line

func restore(data):
	state = data
	cue = ""
	event = ""
	options.clear()
	if state.question: build_options()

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
